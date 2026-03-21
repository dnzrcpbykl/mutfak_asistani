# MUTFAK ASISTANI — TEST SÜRECİ GÖREV LİSTESİ

Bu dosyayı baştan sona oku. Görevleri sırayla uygula.
Her görevi tamamladıktan sonra [ ] → [x] yap.
Çalışan hiçbir mantığı bozma. Sadece belirtilen değişiklikleri yap.

---

## GRUP 1 — KARARLILILIK & HATA İZLEME

### [x] 1.1 — Firebase Crashlytics entegrasyonu
**Dosyalar:** `pubspec.yaml`, `lib/main.dart`

Yapılacak:
1. `pubspec.yaml`'a ekle:
   ```yaml
   firebase_crashlytics: ^3.4.8
   ```
2. `lib/main.dart`'ta `main()` fonksiyonunu güncelle:
   ```dart
   void main() async {
     WidgetsFlutterBinding.ensureInitialized();
     await Firebase.initializeApp(...);

     FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
     PlatformDispatcher.instance.onError = (error, stack) {
       FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
       return true;
     };

     runApp(const MyApp());
   }
   ```
3. Import ekle: `import 'package:firebase_crashlytics/firebase_crashlytics.dart';`
4. `flutter pub get` çalıştır

---

### [x] 1.2 — Global internet bağlantısı kontrolü
**Dosyalar:** `pubspec.yaml`, `lib/features/home/main_layout.dart`

Yapılacak:
1. `pubspec.yaml`'a ekle:
   ```yaml
   connectivity_plus: ^6.0.3
   ```
2. `_MainLayoutState`'e ekle:
   ```dart
   late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;
   bool _isOffline = false;

   @override
   void initState() {
     super.initState();
     _connectivitySubscription = Connectivity().onConnectivityChanged.listen((results) {
       final offline = results.every((r) => r == ConnectivityResult.none);
       if (mounted) setState(() => _isOffline = offline);
     });
   }

   @override
   void dispose() {
     _connectivitySubscription.cancel();
     super.dispose();
   }
   ```
3. `build()` içinde Scaffold body'ye offline banner ekle:
   ```dart
   body: Column(
     children: [
       if (_isOffline)
         Container(
           width: double.infinity,
           color: Colors.red.shade700,
           padding: const EdgeInsets.symmetric(vertical: 6),
           child: const Row(
             mainAxisAlignment: MainAxisAlignment.center,
             children: [
               Icon(Icons.wifi_off, color: Colors.white, size: 16),
               SizedBox(width: 8),
               Text("İnternet bağlantısı yok",
                 style: TextStyle(color: Colors.white, fontSize: 13)),
             ],
           ),
         ),
       Expanded(child: _pages[_currentIndex]),
     ],
   )
   ```
4. Import: `import 'package:connectivity_plus/connectivity_plus.dart';`

---

### [x] 1.3 — Firestore offline persistence açıkça yapılandır
**Dosya:** `lib/main.dart`

Firebase başlatıldıktan hemen sonra ekle:
```dart
FirebaseFirestore.instance.settings = const Settings(
  persistenceEnabled: true,
  cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
);
```

---

### [x] 1.4 — Gemini model adını sabit versiyona al
**Dosyalar:** `lib/features/ocr/ocr_service.dart`,
`lib/features/recipes/recipe_importer_service.dart`

`gemini-flash-latest` production'da tehlikeli — model güncellenince prompt davranışı değişir.

Yapılacak:
Her iki dosyada da URL veya model adını bul, şununla değiştir:
```
gemini-flash-latest  →  gemini-1.5-flash
```

---

### [x] 1.5 — Gemini API hata kodlarına göre kullanıcı mesajı
**Dosyalar:** `lib/features/ocr/ocr_service.dart`,
`lib/features/recipes/recipe_importer_service.dart`

Yapılacak:
HTTP response'tan önce status koduna göre ayrım yap:
```dart
if (response.statusCode == 429) {
  return {'error': 'quota', 'message': 'Günlük AI limitin doldu. Yarın tekrar dene.'};
}
if (response.statusCode == 400) {
  return {'error': 'invalid', 'message': 'Fotoğraf okunamadı. Daha net bir görüntü dene.'};
}
if (response.statusCode == 503) {
  return {'error': 'busy', 'message': 'AI servisi şu an meşgul. Birkaç dakika sonra tekrar dene.'};
}
```
Bu mesajları çağıran ekranlarda snackbar içeriğini dinamik olarak kullan.

---

## GRUP 2 — İZİN YÖNETİMİ

### [x] 2.1 — Kamera/galeri izni öncesi açıklama diyalogu
**Dosyalar:** `pubspec.yaml`, `lib/features/pantry/add_pantry_item_screen.dart`,
`lib/features/profile/edit_profile_screen.dart`

Yapılacak:
1. `pubspec.yaml`'a ekle (zaten yoksa):
   ```yaml
   permission_handler: ^11.3.1
   ```
2. Her iki dosyada kamera/galeri açılmadan önce şu kontrolü ekle:
   ```dart
   Future<bool> _requestCameraPermission(BuildContext context) async {
     final status = await Permission.camera.status;
     if (status.isGranted) return true;

     if (status.isDenied) {
       final shouldRequest = await showDialog<bool>(
         context: context,
         builder: (ctx) => AlertDialog(
           title: const Text("Kamera İzni"),
           content: const Text(
             "Fişleri tarayabilmek için kamera iznine ihtiyacımız var. "
             "Bu izin sadece fotoğraf çekmek için kullanılır."
           ),
           actions: [
             TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Vazgeç")),
             ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("İzin Ver")),
           ],
         ),
       );
       if (shouldRequest != true) return false;
       final result = await Permission.camera.request();
       return result.isGranted;
     }

     if (status.isPermanentlyDenied && context.mounted) {
       ScaffoldMessenger.of(context).showSnackBar(
         SnackBar(
           content: const Text("Kamera iznini Ayarlar'dan açabilirsiniz."),
           action: SnackBarAction(label: "Ayarlar", onPressed: openAppSettings),
         ),
       );
     }
     return false;
   }
   ```
3. Kamera açılmadan önce `_requestCameraPermission(context)` çağır,
   false dönerse işlemi durdur.

---

### [x] 2.2 — Konum izni reddedilince kullanıcıyı yönlendir
**Dosyalar:** `lib/features/home/weather_service.dart`,
`lib/features/home/dashboard_screen.dart`

Yapılacak:
`weather_service.dart`'ta `deniedForever` durumu için:
```dart
if (permission == LocationPermission.deniedForever) {
  return Future.error('location_permanently_denied');
}
```

`dashboard_screen.dart`'ta hata tipine göre yönlendirici widget göster:
```dart
// Hava durumu bölümünde veri yoksa
GestureDetector(
  onTap: () => openAppSettings(),
  child: Row(
    children: const [
      Icon(Icons.location_off, color: Colors.grey, size: 16),
      SizedBox(width: 6),
      Text("Konum izni gerekli — Ayarlar",
        style: TextStyle(color: Colors.grey, fontSize: 12)),
    ],
  ),
)
```

---

### [x] 2.3 — iOS Info.plist izin açıklamalarını kontrol et ve ekle
**Dosya:** `ios/Runner/Info.plist`

App Store review zorunluluğu. Eksikse red alınır.

Yapılacak:
Aşağıdaki key'lerin Info.plist'te olup olmadığını kontrol et, yoksa ekle:
```xml
<key>NSCameraUsageDescription</key>
<string>Market fişlerini taramak ve profil fotoğrafı eklemek için kamera kullanılır.</string>

<key>NSPhotoLibraryUsageDescription</key>
<string>Galerinizden fiş fotoğrafı seçmek için izin gereklidir.</string>

<key>NSLocationWhenInUseUsageDescription</key>
<string>Bulunduğunuz bölgeye göre hava durumu ve tarif önerileri sunmak için konum kullanılır.</string>

<key>NSMicrophoneUsageDescription</key>
<string>Sesli tarif takibi özelliği için mikrofon kullanılır.</string>
```

---

## GRUP 3 — OCR İYİLEŞTİRME

### [x] 3.1 — OCR başarısızsa yönlendirici ipucu diyalogu
**Dosya:** `lib/features/pantry/add_pantry_item_screen.dart`

Yapılacak:
`_processImage()` içinde boş sonuç geldiğinde snackbar yerine dialog:
```dart
showDialog(
  context: context,
  builder: (ctx) => AlertDialog(
    title: const Text("Fiş Okunamadı"),
    content: const Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Daha iyi sonuç için:", style: TextStyle(fontWeight: FontWeight.bold)),
        SizedBox(height: 8),
        Text("• Fişi düz ve aydınlık bir yüzeye koy"),
        Text("• Tüm satırlar görüntüde olsun"),
        Text("• Buruşuk veya solmuş fişlerde sorun yaşanabilir"),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(ctx),
        child: const Text("Tekrar Dene"),
      ),
      ElevatedButton(
        onPressed: () => Navigator.pop(ctx),
        child: const Text("Elle Ekle"),
      ),
    ],
  ),
);
```

---

### [x] 3.2 — Fiş sonuçlarında ürün ismi düzenlenebilir olsun
**Dosya:** `lib/features/ocr/scanned_products_screen.dart`

Yapılacak:
`ListTile`'ın `title` alanını tap ile düzenlenebilir hale getir:
```dart
title: GestureDetector(
  onTap: _selectedItems[index] ? () async {
    final controller = TextEditingController(text: item['product_name']);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Ürün Adını Düzelt"),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("İptal")),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text("Kaydet"),
          ),
        ],
      ),
    );
    if (result != null && result.isNotEmpty) {
      setState(() => _items[index]['product_name'] = result);
    }
  } : null,
  child: Text(
    item['product_name'],
    style: TextStyle(
      fontWeight: FontWeight.bold,
      decoration: _selectedItems[index] ? null : TextDecoration.lineThrough,
      color: _selectedItems[index] ? colorScheme.onSurface : Colors.grey,
    ),
  ),
),
```

---

### [x] 3.3 — Fiş çekim rehberliği ipucu ekle
**Dosya:** `lib/features/pantry/add_pantry_item_screen.dart`

Yapılacak:
`_showImageSourceSheet()` içinde seçeneklerin üstüne kısa ipucu container ekle:
```dart
Container(
  margin: const EdgeInsets.only(bottom: 12),
  padding: const EdgeInsets.all(10),
  decoration: BoxDecoration(
    color: colorScheme.primary.withAlpha(25),
    borderRadius: BorderRadius.circular(8),
  ),
  child: const Row(
    children: [
      Icon(Icons.lightbulb_outline, size: 16),
      SizedBox(width: 8),
      Expanded(
        child: Text(
          "İpucu: Fişi düz tut, tüm satırlar görünsün, iyi aydınlatılmış olsun.",
          style: TextStyle(fontSize: 12),
        ),
      ),
    ],
  ),
),
```

---

## GRUP 4 — KULLANICI DENEYİMİ

### [x] 4.1 — Uygulama adını "Nevale" olarak standartlaştır
**Dosyalar:** Proje geneli

Yapılacak:
1. `pdf_export_service.dart`'ta "Nevale" kontrol et, "Mutfak Asistanı" varsa değiştir
2. `android/app/src/main/AndroidManifest.xml`'de `android:label` kontrol et:
   ```xml
   android:label="Nevale"
   ```
3. Tüm AppBar title'larında "Mutfak Asistanı" geçiyor mu grep ile kontrol et, varsa "Nevale" yap
4. `pubspec.yaml` description güncelle:
   ```yaml
   description: "Nevale - Yapay zeka destekli mutfak asistanı"
   ```

---

### [x] 4.2 — Hane davet kodu paylaşım butonu
**Dosyalar:** `pubspec.yaml`, `lib/features/profile/household_screen.dart`

Yapılacak:
1. `pubspec.yaml`'a ekle:
   ```yaml
   share_plus: ^10.0.0
   ```
2. Davet kodu gösterilen yere ikon butonu ekle:
   ```dart
   IconButton(
     icon: const Icon(Icons.share),
     tooltip: "Davet Kodunu Paylaş",
     onPressed: () {
       Share.share(
         'Nevale uygulamasında aile grubuma katıl!\n'
         'Davet kodun: $inviteCode',
       );
     },
   )
   ```
3. Import: `import 'package:share_plus/share_plus.dart';`

---

### [x] 4.3 — Push bildirim altyapısı (FCM token kaydı)
**Dosyalar:** `pubspec.yaml`, `lib/main.dart`

Yapılacak:
1. `pubspec.yaml`'a ekle:
   ```yaml
   firebase_messaging: ^15.1.3
   ```
2. `lib/main.dart`'ta Firebase başlatıldıktan sonra:
   ```dart
   // FCM izni iste (iOS için zorunlu, Android 13+ için gerekli)
   await FirebaseMessaging.instance.requestPermission(
     alert: true, badge: true, sound: true,
   );

   // Token al ve Firestore'a kaydet
   final token = await FirebaseMessaging.instance.getToken();
   final user = FirebaseAuth.instance.currentUser;
   if (token != null && user != null) {
     await FirebaseFirestore.instance
         .collection('users').doc(user.uid)
         .update({'fcmToken': token});
   }

   // Token yenilenince güncelle
   FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
     final u = FirebaseAuth.instance.currentUser;
     if (u != null) {
       FirebaseFirestore.instance
           .collection('users').doc(u.uid)
           .update({'fcmToken': newToken});
     }
   });

   // Foreground mesaj handler
   FirebaseMessaging.onMessage.listen((message) {
     debugPrint('Bildirim: ${message.notification?.title}');
   });
   ```
3. Import: `import 'package:firebase_messaging/firebase_messaging.dart';`
4. `flutter pub get` çalıştır

---

### [x] 4.4 — Cloud Function: Günlük SKT bildirim gönderici
**Dosya:** `functions/index.js`

Yapılacak:
Mevcut `index.js`'e şu fonksiyonu ekle:
```javascript
const { onSchedule } = require("firebase-functions/v2/scheduler");
const { getFirestore } = require("firebase-admin/firestore");
const { getMessaging } = require("firebase-admin/messaging");

exports.dailyExpiryCheck = onSchedule("every day 09:00", async () => {
  const db = getFirestore();
  const messaging = getMessaging();

  const now = new Date();
  const threeDaysLater = new Date(now.getTime() + 3 * 24 * 60 * 60 * 1000);

  const usersSnap = await db.collection("users").get();

  for (const userDoc of usersSnap.docs) {
    const { fcmToken, currentHouseholdId, name } = userDoc.data();
    if (!fcmToken) continue;

    const pantryPath = currentHouseholdId
      ? `households/${currentHouseholdId}/pantry`
      : `users/${userDoc.id}/pantry`;

    const expiringSnap = await db.collection(pantryPath)
      .where("expirationDate", ">=", now)
      .where("expirationDate", "<=", threeDaysLater)
      .get();

    if (expiringSnap.empty) continue;

    await messaging.send({
      token: fcmToken,
      notification: {
        title: "Nevale — SKT Uyarısı",
        body: `${name ?? "Şef"}, ${expiringSnap.size} ürününün son kullanma tarihi yaklaşıyor!`,
      },
      data: { screen: "pantry" },
    });
  }
});
```

`functions/` klasöründe `npm install` çalıştır.

---

### [x] 4.5 — Onboarding sonrası bildirim izni sor
**Dosya:** `lib/features/onboarding/onboarding_screen.dart`

FCM altyapısı kurulduktan sonra bu görevi uygula.

Yapılacak:
Son sayfadaki "Başla" butonunun `onPressed`'ini güncelle:
```dart
onPressed: () async {
  await FirebaseMessaging.instance.requestPermission(
    alert: true, badge: true, sound: true,
  );
  if (context.mounted) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainLayout()),
    );
  }
}
```

---

## YAYINDAN ÖNCE YAPILACAKLAR (şimdi dokunma)

- [ ] AdMob gerçek App ID'leri ve reklam gelir stratejisi
- [ ] In-App Purchase entegrasyonu (RevenueCat veya native IAP)
- [ ] App Store / Play Store ikon seti ve meta veriler
- [ ] Kullanım Şartları (Terms of Service) metni
- [ ] Rate App akışı — in_app_review paketi
- [ ] Firebase şifre sıfırlama email şablonunu Türkçe'ye çevir
- [ ] Firebase Analytics event'leri
- [ ] Zorunlu güncelleme mekanizması (minimum versiyon kontrolü)
- [ ] Erişilebilirlik kontrolleri (WCAG kontrast, Semantics)
- [ ] App Store / Play Store açıklama metinleri ve ekran görüntüleri
- [ ] build numarası yönetimi ve CI/CD checklist
