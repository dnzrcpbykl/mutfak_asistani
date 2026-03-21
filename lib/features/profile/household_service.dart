// lib/features/profile/household_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class HouseholdService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Firestore doküman ID'sinin ilk 6 karakterinden davet kodu üret (benzersiz garantili)
  String _inviteCodeFromDocId(String docId) {
    return docId.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase().substring(0, 6);
  }

  // Kullanıcının şu anki Hane ID'sini getir
  Future<String?> getCurrentHouseholdId() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    final doc = await _firestore.collection('users').doc(user.uid).get();
    if (doc.exists && doc.data()!.containsKey('currentHouseholdId')) {
      return doc.data()!['currentHouseholdId'];
    }
    return null;
  }

  // --- 1. AİLE OLUŞTUR (Kurucu) ---
  Future<String> createHousehold(String householdName) async {
  final user = _auth.currentUser;
  if (user == null) throw Exception("Kullanıcı oturumu kapalı.");

  // 1. Yeni hane referansı — doc ID'si zaten benzersiz
  final householdRef = _firestore.collection('households').doc();

  // 2. Davet kodunu doc ID'den türet (benzersizlik garantili, Firestore round-trip yok)
  final inviteCode = _inviteCodeFromDocId(householdRef.id);

  // 3. Haneyi oluştur
  await householdRef.set({
    'name': householdName,
    'ownerId': user.uid,
    'inviteCode': inviteCode,
    'members': [user.uid],
    'createdAt': FieldValue.serverTimestamp(),
  });

    // 3. Kullanıcının mevcut verilerini bu yeni eve taşı
    await _migrateUserDataToHousehold(user.uid, householdRef.id);

    // 4. Kullanıcı profilini güncelle (Artık bu eve ait)
    await _firestore.collection('users').doc(user.uid).update({
      'currentHouseholdId': householdRef.id,
    });

    return inviteCode;
  }

  // --- 2. AİLEYE KATIL (Üye) ---
  Future<void> joinHousehold(String inviteCode) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception("Kullanıcı oturumu kapalı.");

    // 1. Kodu arat
    final query = await _firestore
        .collection('households')
        .where('inviteCode', isEqualTo: inviteCode.toUpperCase().trim())
        .get();

    if (query.docs.isEmpty) {
      throw Exception("Geçersiz davet kodu.");
    }

    final householdDoc = query.docs.first;
    final String householdId = householdDoc.id;

    // Zaten üye mi?
    List<dynamic> members = householdDoc.data()['members'] ?? [];
    if (members.contains(user.uid)) {
      throw Exception("Zaten bu ailenin üyesisiniz.");
    }

    // --- KRİTİK DEĞİŞİKLİK BURADA ---
    // ÖNCE ÜYE YAP (Kapıdan içeri girsin)
    await _firestore.collection('households').doc(householdId).update({
      'members': FieldValue.arrayUnion([user.uid])
    });

    // SONRA VERİLERİ TAŞI (Artık içeride olduğu için izin verilecek)
    await _migrateUserDataToHousehold(user.uid, householdId);

    // EN SON PROFİLİ GÜNCELLE
    await _firestore.collection('users').doc(user.uid).update({
      'currentHouseholdId': householdId,
    });
  }

  // --- 3. EVDEN AYRIL (Transaction ile race condition koruması) ---
  Future<void> leaveHousehold() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final String? householdId = await getCurrentHouseholdId();
    if (householdId == null) return;

    final householdRef = _firestore.collection('households').doc(householdId);
    final userRef = _firestore.collection('users').doc(user.uid);

    // Transaction: üyelik kontrolü ve güncellemeyi atomik yap
    bool wasLastMember = false;
    await _firestore.runTransaction((transaction) async {
      final householdDoc = await transaction.get(householdRef);
      if (!householdDoc.exists) return;

      final members = List<dynamic>.from(householdDoc.data()?['members'] ?? []);

      if (members.length <= 1) {
        // SENARYO A: Son üye → evi sil
        wasLastMember = true;
        transaction.delete(householdRef);
      } else {
        // SENARYO B: Başkaları var → sadece beni çıkar
        final updates = <String, dynamic>{
          'members': FieldValue.arrayRemove([user.uid]),
        };
        // Yöneticiyse yetkiyi başkasına devret
        if (householdDoc.data()?['ownerId'] == user.uid) {
          final newOwner = members.firstWhere((id) => id != user.uid, orElse: () => null);
          if (newOwner != null) {
            updates['ownerId'] = newOwner;
            debugPrint("👑 Yönetici ayrıldı, yeni yönetici atandı: $newOwner");
          }
        }
        transaction.update(householdRef, updates);
      }

      // Her iki senaryoda da kendi profili güncelle
      transaction.update(userRef, {'currentHouseholdId': FieldValue.delete()});
    });

    // Transaction sonrası: Alt koleksiyonları temizle (transaction içinde yapılamaz)
    if (wasLastMember) {
      final subCollections = ['pantry', 'shopping_list'];
      WriteBatch batch = _firestore.batch();
      int opCount = 0;

      for (var sub in subCollections) {
        final subSnap = await householdRef.collection(sub).get();
        for (var doc in subSnap.docs) {
          batch.delete(doc.reference);
          opCount++;
          if (opCount >= 400) {
            await batch.commit();
            batch = _firestore.batch();
            opCount = 0;
          }
        }
      }

      if (opCount > 0) await batch.commit();
      debugPrint("🧹 Son üye ayrıldı, hane ($householdId) ve alt verileri silindi.");
    }
  }

  // --- 4. ÜYE ÇIKAR (GÜNCELLENDİ: Veri Temizleme Eklendi) ---
  Future<void> removeMember(String householdId, String memberId) async {
    // 1. Hanenin üye listesinden çıkar
    await _firestore.collection('households').doc(householdId).update({
      'members': FieldValue.arrayRemove([memberId])
    });

    // 2. Çıkarılan kullanıcının profilindeki hane bilgisini sil (Bireysele döner)
    await _firestore.collection('users').doc(memberId).update({
      'currentHouseholdId': FieldValue.delete(),
    });

    // 3. Kullanıcının eski "bireysel" verileri duruyorsa temizle (Opsiyonel ama temizlik için iyi)
    await _clearUserPersonalData(memberId);
  }

  // --- YARDIMCI: Kullanıcının Bireysel Verilerini Silme ---
  Future<void> _clearUserPersonalData(String userId) async {
    // A) Bireysel Kileri Sil
    final pantryRef = _firestore.collection('users').doc(userId).collection('pantry');
    final pantrySnap = await pantryRef.get();

    // B) Bireysel Alışveriş Listesini Sil
    final shoppingRef = _firestore.collection('users').doc(userId).collection('shopping_list');
    final shoppingSnap = await shoppingRef.get();

    WriteBatch batch = _firestore.batch();
    int opCount = 0;

    for (var doc in [...pantrySnap.docs, ...shoppingSnap.docs]) {
      batch.delete(doc.reference);
      opCount++;
      if (opCount >= 400) {
        await batch.commit();
        batch = _firestore.batch();
        opCount = 0;
      }
    }

    if (opCount > 0) await batch.commit();
    debugPrint("🧹 Kullanıcının ($userId) bireysel verileri temizlendi.");
  }

  // --- 5. YÖNETİCİLİĞİ DEVRET ---
  Future<void> transferOwnership(String householdId, String newOwnerId) async {
    await _firestore.collection('households').doc(householdId).update({
      'ownerId': newOwnerId
    });
  }

  // --- YARDIMCI: VERİ MİGRASYONU (TAŞIMA/BİRLEŞTİRME) ---
  Future<void> _migrateUserDataToHousehold(String userId, String householdId) async {
    // A) KİLERİ TAŞI
    final userPantryRef = _firestore.collection('users').doc(userId).collection('pantry');
    final householdPantryRef = _firestore.collection('households').doc(householdId).collection('pantry');

    // B) ALIŞVERİŞ LİSTESİNİ TAŞI
    final userShopRef = _firestore.collection('users').doc(userId).collection('shopping_list');
    final householdShopRef = _firestore.collection('households').doc(householdId).collection('shopping_list');

    final pantrySnapshot = await userPantryRef.get();
    final shopSnapshot   = await userShopRef.get();

    WriteBatch batch = _firestore.batch();
    int opCount = 0;

    // Her belge için 2 op (set + delete) — 400 op eşiğinde commit
    for (var doc in pantrySnapshot.docs) {
      batch.set(householdPantryRef.doc(), doc.data());
      batch.delete(doc.reference);
      opCount += 2;
      if (opCount >= 400) {
        await batch.commit();
        batch = _firestore.batch();
        opCount = 0;
      }
    }

    for (var doc in shopSnapshot.docs) {
      // Kimin eklediğini belli etmek için ek alanlar (isteğe bağlı)
      // doc.data()['addedBy'] = userId;
      batch.set(householdShopRef.doc(), doc.data());
      batch.delete(doc.reference);
      opCount += 2;
      if (opCount >= 400) {
        await batch.commit();
        batch = _firestore.batch();
        opCount = 0;
      }
    }

    if (opCount > 0) await batch.commit();
    debugPrint("✅ Kullanıcı ($userId) verileri Hane ($householdId) havuzuna taşındı.");
  }
  
  // --- Hane Bilgisini Getir ---
  // Hane üyesinin kullanıcı verilerini getir
  Future<Map<String, dynamic>?> getMemberData(String memberId) async {
    final doc = await _firestore.collection('users').doc(memberId).get();
    if (!doc.exists) return null;
    return doc.data();
  }

  Stream<DocumentSnapshot?> getHouseholdStream() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(null);

    // householdId'yi bir kere oku, sadece households/{id} dokümanını dinle
    return Stream.fromFuture(getCurrentHouseholdId()).asyncExpand(
      (householdId) {
        if (householdId == null) return Stream.value(null);
        return _firestore
            .collection('households')
            .doc(householdId)
            .snapshots();
      }
    );
  }
}