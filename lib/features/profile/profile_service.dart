import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  // FCM token'ı arka planda kaydeder — iOS'ta APNS hazır olmayabilir, retry eklenmiştir
  Future<void> saveFcmToken() async {
    try {
      String? token;
      for (int i = 0; i < 3; i++) {
        try {
          token = await FirebaseMessaging.instance.getToken();
          break;
        } catch (e) {
          debugPrint('FCM token denemesi $i: $e');
          await Future.delayed(const Duration(seconds: 2));
        }
      }

      if (token == null || currentUser == null) return;

      await _firestore
          .collection('users')
          .doc(currentUser!.uid)
          .update({'fcmToken': token});

      debugPrint('FCM token kaydedildi.');
    } catch (e) {
      debugPrint('FCM token hatası (kritik değil): $e');
    }
  }

  // Kullanıcı Bilgilerini Getir
  Future<Map<String, dynamic>?> getUserData() async {
    if (currentUser == null) return null;
    final doc = await _firestore.collection('users').doc(currentUser!.uid).get();
    return doc.data();
  }

  // Yeni kullanıcı profili oluştur (Kayıt sırasında)
  Future<void> createUserProfile({required String uid, required Map<String, dynamic> data}) async {
    await _firestore.collection('users').doc(uid).set(data);
  }

  // Eksik profil bilgilerini tamamla (Sosyal giriş sonrası)
  Future<void> updateMissingInfo({required String userId, required Map<String, dynamic> data}) async {
    await _firestore.collection('users').doc(userId).set(data, SetOptions(merge: true));
  }

  // Kullanıcının Firestore kaydı var mı ve tüm alanları dolu mu kontrol et
  Future<bool> needsMissingInfo(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (!doc.exists) return true;
    final data = doc.data() as Map<String, dynamic>;
    return !data.containsKey('city') || !data.containsKey('birthDate');
  }

  // GÜNCELLENEN: Profil Bilgilerini ve Fotoğrafı Güncelle
  Future<void> updateProfileInfo({
    required String name, 
    required String surname, 
    File? imageFile
  }) async {
    if (currentUser == null) return;

    Map<String, dynamic> data = {
      'name': name,
      'surname': surname,
    };

    // Eğer yeni bir resim seçildiyse Firebase Storage'a yükle, URL'yi kaydet
    if (imageFile != null) {
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('profile_photos/${currentUser!.uid}.jpg');
      await storageRef.putFile(imageFile);
      final downloadUrl = await storageRef.getDownloadURL();
      data['profileImageUrl'] = downloadUrl;
      data['profileImage'] = null; // Eski base64 alanını temizle
    }

    await _firestore.collection('users').doc(currentUser!.uid).update(data);
  }

  Future<void> updateEmail(String newEmail, String password) async {
    if (currentUser == null) return;
    AuthCredential credential = EmailAuthProvider.credential(
      email: currentUser!.email!, 
      password: password
    );
    await currentUser!.reauthenticateWithCredential(credential);
    await currentUser!.verifyBeforeUpdateEmail(newEmail);
    // Firestore'daki email alanı doğrulama e-postası tıklandıktan sonra güncellenebilir.
    // Şimdilik sadece doğrulama emaili gönderiliyor; Firestore burada güncellenmez.
  }

  Future<void> updatePassword(String currentPassword, String newPassword) async {
    if (currentUser == null) return;
    AuthCredential credential = EmailAuthProvider.credential(
      email: currentUser!.email!, 
      password: currentPassword
    );
    await currentUser!.reauthenticateWithCredential(credential);
    await currentUser!.updatePassword(newPassword);
  }

  Future<void> deleteAccount(String password) async {
    if (currentUser == null) return;

    try {
      // 1. Güvenlik: İşlem öncesi tekrar şifre iste (Re-authenticate)
      AuthCredential credential = EmailAuthProvider.credential(
        email: currentUser!.email!,
        password: password
      );
      await currentUser!.reauthenticateWithCredential(credential);

      final String uid = currentUser!.uid;

      // 2. Alt Koleksiyonları Temizle (Manuel olarak silinmeli)
      // Firestore'da ana dokümanı silince altındakiler otomatik silinmez, o yüzden tek tek siliyoruz.
      final subCollections = [
        'pantry', 
        'shopping_list', 
        'saved_recipes', 
        'suggestions', 
        'consumption_history'
      ];

      for (var collection in subCollections) {
        final snapshot = await _firestore.collection('users').doc(uid).collection(collection).get();
        for (var doc in snapshot.docs) {
          await doc.reference.delete();
        }
      }

      // 3. Hanede üyeyse çıkar (zombie kayıt kalmasın)
      final userDoc = await _firestore.collection('users').doc(uid).get();
      if (userDoc.exists && userDoc.data()!.containsKey('currentHouseholdId')) {
        final householdId = userDoc.data()!['currentHouseholdId'];
        await _firestore.collection('households').doc(householdId).update({
          'members': FieldValue.arrayRemove([uid])
        });
      }

      // 4. Kullanıcı Ana Dokümanını Sil
      await _firestore.collection('users').doc(uid).delete();

      // 5. Auth Kaydını Sil (Geri dönüşü yok)
      await currentUser!.delete();

    } catch (e) {
      throw Exception("Hesap silinirken hata: $e");
    }
  }

  // --- KOTA VE PREMİUM YÖNETİMİ ---

  static const _keyIsPremium   = 'usage_is_premium';
  static const _keyDailyCount  = 'usage_daily_count';
  static const _keyLastDate    = 'usage_last_date';   // 'yyyy-MM-dd'
  static const _keyCacheTime   = 'usage_cache_time';  // millisecondsSinceEpoch

  // Önbelleği temizle (premium satın alımı / iptal sonrası çağrılır)
  Future<void> clearUsageCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyIsPremium);
    await prefs.remove(_keyDailyCount);
    await prefs.remove(_keyLastDate);
    await prefs.remove(_keyCacheTime);
  }

  // Kullanıcının Premium olup olmadığını ve bugünkü hakkını kontrol et
  Future<Map<String, dynamic>> checkUsageRights() async {
    if (currentUser == null) return {'canGenerate': false, 'needsAd': false, 'isPremium': false};

    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final todayStr = '${now.year}-${now.month.toString().padLeft(2,'0')}-${now.day.toString().padLeft(2,'0')}';
    final cacheTime = prefs.getInt(_keyCacheTime);
    final cachedDate = prefs.getString(_keyLastDate);
    final cachedIsPremium = prefs.getBool(_keyIsPremium);

    // Önbellek geçerlilik kontrolü
    if (cacheTime != null && cachedDate != null && cachedIsPremium != null) {
      final cacheAge = now.millisecondsSinceEpoch - cacheTime;
      final maxAge = cachedIsPremium
          ? const Duration(hours: 24).inMilliseconds   // Premium: 24 saat
          : const Duration(minutes: 30).inMilliseconds; // Ücretsiz: 30 dakika
      final sameDayAsCached = cachedDate == todayStr;

      if (cacheAge < maxAge && sameDayAsCached) {
        // Önbellek geçerli — Firestore'a gitme
        if (cachedIsPremium) {
          return {'canGenerate': true, 'needsAd': false, 'isPremium': true};
        }
        final dailyCount = prefs.getInt(_keyDailyCount) ?? 0;
        return dailyCount == 0
            ? {'canGenerate': true,  'needsAd': false, 'isPremium': false}
            : {'canGenerate': false, 'needsAd': true,  'isPremium': false};
      }
    }

    // Önbellek yok veya süresi dolmuş — Firestore'dan oku
    final doc = await _firestore.collection('users').doc(currentUser!.uid).get();
    final data = doc.data() ?? {};

    bool isPremium = data['isPremium'] ?? false;

    Timestamp? lastDateTs = data['lastRecipeDate'];
    int dailyCount = data['dailyRecipeCount'] ?? 0;

    DateTime lastDate = lastDateTs?.toDate() ?? DateTime(2000);

    // Gün değiştiyse sayacı sıfırla
    if (lastDate.year != now.year || lastDate.month != now.month || lastDate.day != now.day) {
      dailyCount = 0;
      _firestore.collection('users').doc(currentUser!.uid).update({'dailyRecipeCount': 0});
    }

    // Sonucu önbelleğe yaz
    await prefs.setBool(_keyIsPremium,  isPremium);
    await prefs.setInt(_keyDailyCount,  dailyCount);
    await prefs.setString(_keyLastDate, todayStr);
    await prefs.setInt(_keyCacheTime,   now.millisecondsSinceEpoch);

    if (isPremium) {
      return {'canGenerate': true, 'needsAd': false, 'isPremium': true};
    }
    return dailyCount == 0
        ? {'canGenerate': true,  'needsAd': false, 'isPremium': false}
        : {'canGenerate': false, 'needsAd': true,  'isPremium': false};
  }

  // Tarif üretildikten sonra sayacı artır
  Future<void> incrementUsage({required bool isPremium}) async {
    if (currentUser == null) return;

    // Sadece Premium DEĞİLSE artır (Premium'a sayaç tutmaya gerek yok)
    if (isPremium) return;

    await _firestore.collection('users').doc(currentUser!.uid).update({
      'dailyRecipeCount': FieldValue.increment(1),
      'lastRecipeDate': FieldValue.serverTimestamp(),
    });

    // Önbellekteki sayacı da artır (Firestore ile senkron)
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getInt(_keyDailyCount) ?? 0;
    await prefs.setInt(_keyDailyCount, current + 1);
  }

  // Test için kullanıcıyı Premium yapma fonksiyonu (İleride Satın Alma ekranına bağlanacak)
  Future<void> setPremiumStatus(bool status) async {
    if (currentUser == null) return;
    await _firestore.collection('users').doc(currentUser!.uid).update({'isPremium': status});
  }

  // --- ABONELİK YÖNETİMİ ---

  // Premium Satın Al (Simülasyon)
  //
  // GÜVENLİK UYARISI: Bu metot şu an istemci tarafından (client-side) doğrudan
  // Firestore'a yazıyor. Üretim ortamında (production) bu kesinlikle yapılmamalıdır!
  // Bir kullanıcı, ödeme yapmadan bu metodu çağırarak `isPremium: true` yazabilir.
  //
  // DOĞRU YÖNTEM: Ödeme doğrulaması ve Firestore güncellemesi yalnızca sunucu
  // tarafında (Firebase Cloud Function veya kendi backend'iniz) yapılmalı;
  // istemci yalnızca ödeme isteğini başlatmalıdır.
  Future<void> upgradeToPremium(String planType) async {
    if (currentUser == null) return;

    await _firestore.collection('users').doc(currentUser!.uid).update({
      'isPremium': true,
      'subscriptionType': planType, // 'monthly' veya 'yearly'
      'subscriptionDate': FieldValue.serverTimestamp(),
      'dailyRecipeCount': 0, // Kısıtlamaları kaldır
    });
    await clearUsageCache();
  }

  // Aboneliği İptal Et
  Future<void> cancelSubscription() async {
    if (currentUser == null) return;

    await _firestore.collection('users').doc(currentUser!.uid).update({
      'isPremium': false,
      'subscriptionType': FieldValue.delete(),
      'subscriptionDate': FieldValue.delete(),
    });
    await clearUsageCache();
  }
}