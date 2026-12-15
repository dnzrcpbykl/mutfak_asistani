# Nevale

**Yapay zeka destekli mutfak asistanı**
Buzdolabında ne olduğunu söyle ya da market fişini okut; Nevale sana tarif önersin, eksikleri alışveriş listene eklesin ve hangi markette daha ucuz olduğunu göstersin.

*An AI-powered kitchen assistant for iOS and Android, built with Flutter and Firebase. — English summary below.*

<img src="assets/icon.png" width="120" alt="Nevale ikonu" />

## Ekran görüntüleri

<p>
  <img src="assets/onboarding1.png" width="30%" />
  <img src="assets/onboarding2.png" width="30%" />
  <img src="assets/onboarding3.png" width="30%" />
</p>

## Özellikler

| Özellik | Açıklama |
|---|---|
| **Fiş ve barkod okuma** | Market fişini kamerayla tara ya da barkodu okut, ürünler kilere otomatik eklensin. Okunan ürün adlarını eklemeden önce düzeltebilirsin. |
| **Kiler takibi** | Evdeki malzemeleri ve son kullanma tarihlerini takip et. Tarihi yaklaşan ürünler için günlük bildirim al. |
| **Yapay zeka tarif önerisi** | Elindeki malzemelere ve hava durumuna göre Gemini ile tarif önerisi. |
| **Pişirme modu** | Tarifi adım adım, ekran kapanmadan ve sesli okumayla takip et. |
| **Market fiyat karşılaştırması** | Migros, A101, ŞOK, BİM, CarrefourSA ve Tarım Kredi fiyatlarını karşılaştır. |
| **Akıllı alışveriş listesi** | Eksik malzemeler listeye eklenir. |
| **Hane paylaşımı** | Aynı evdekiler davet koduyla katılır; kiler ve liste herkes için anlık güncellenir. |
| **Tarif PDF ve yazdırma** | Beğendiğin tarifi PDF olarak kaydet ya da yazdır. |
| **İstatistikler** | Mutfak kullanımını grafiklerle gör. |
| **Premium** | Temel özellikler ücretsiz ve reklam destekli; Premium ile reklamsız kullanım. |
| **Karanlık mod** | Açık ve koyu tema desteği. |

## Teknolojiler

- **Flutter** (Dart SDK `^3.10.0`) ve **Provider**
- **Firebase:** Authentication (e-posta, Google, Apple, Facebook), Firestore, Storage, Cloud Functions, Cloud Messaging, Crashlytics
- **Google Gemini API:** fiş okuma ve tarif önerisi
- **Google ML Kit / mobile_scanner:** barkod okuma
- **Google Mobile Ads**, **Microsoft Clarity**
- `pdf` ve `printing`, `flutter_tts`, `geolocator`, `fl_chart`

## Proje yapısı

```
lib/
├── core/            # Modeller, tema, yardımcı servisler, ortak widget'lar
└── features/
    ├── auth/        # Giriş ve gizlilik
    ├── home/        # Ana ekran, hava durumu
    ├── market/      # Market fiyatları
    ├── ocr/         # Fiş okuma (Gemini)
    ├── onboarding/
    ├── pantry/      # Kiler ve barkod
    ├── profile/     # Profil, hane, premium, ayarlar, istatistikler
    ├── recipes/     # Tarif önerisi ve pişirme modu
    └── shopping_list/
functions/           # Firebase Cloud Functions (market fiyatı güncelleme, SKT bildirimi)
```

## Kurulum

```bash
git clone https://github.com/dnzrcpbykl/mutfak_asistani.git
cd mutfak_asistani
flutter pub get
```

Uygulamanın çalışması için kendi anahtarlarını eklemen gerekir. Bu dosyalar `.gitignore` içindedir ve repoya **eklenmemelidir**:

1. **Gemini anahtarı:** `lib/secrets.example.dart` dosyasını `lib/secrets.dart` olarak kopyala ve kendi anahtarını yaz.
2. **Hava durumu anahtarı:** Proje kök dizininde bir `.env` dosyası oluştur ve [WeatherAPI](https://www.weatherapi.com/) anahtarını ekle: `WEATHER_API_KEY=anahtarin`
3. **Firebase:** Kendi Firebase projenle `flutterfire configure` çalıştır. Bu komut `lib/firebase_options.dart`, `android/app/google-services.json` ve `ios/Runner/GoogleService-Info.plist` dosyalarını oluşturur.
4. **Cloud Functions için Gemini anahtarı:** `firebase functions:secrets:set GEMINI_API_KEY`

Ardından:

```bash
flutter run
```

### Cloud Functions

```bash
cd functions
npm install
firebase deploy --only functions
```

| Fonksiyon | Görevi |
|---|---|
| `marketFiyatGuncelleyiciV2` | Market fiyatlarını zamanlanmış olarak günceller |
| `urunSayisiGetir` | Ürün sayısını döndüren HTTP ucu |
| `dailyExpiryCheck` | Her sabah son kullanma tarihi yaklaşan ürünler için bildirim gönderir |

---

## English

**Nevale** is an AI-powered kitchen assistant for iOS and Android. Scan a grocery receipt or a barcode to fill your pantry, track expiry dates, get Gemini-powered recipe suggestions based on what you have, follow recipes in a hands-free cooking mode, compare prices across Turkish supermarkets and share a pantry and shopping list with your household.

To run it, copy `lib/secrets.example.dart` to `lib/secrets.dart` with your own Gemini key, add a `.env` file with `WEATHER_API_KEY`, run `flutterfire configure` with your own Firebase project, then `flutter pub get` and `flutter run`.

## Geliştirici

[Namo Yazılım](https://github.com/dnzrcpbykl) · recep.baykal@yahoo.com
