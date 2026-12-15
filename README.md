# Nevale

<img src="docs/gorseller/kapak.png" alt="Nevale. Aşçı şapkalı gülen robot ikonu, fiş tarama ve kiler çizimleriyle yapay zeka destekli mutfak asistanının kapağı." width="100%">

Buzdolabında ne olduğunu söyle ya da market fişini okut; Nevale sana tarif önersin, eksikleri alışveriş listene eklesin ve hangi markette daha ucuz olduğunu göstersin.

**Android ve iOS · Flutter ve Firebase · Yayın öncesi test aşamasında**

## Öne çıkan özellikler

| Bölüm | İçerik |
| --- | --- |
| **Fiş ve barkod** | Market fişini kamerayla tara ya da barkodu okut; ürünler kilere eklenir, okunan adları eklemeden önce düzeltebilirsin |
| **Kiler takibi** | Evdeki malzemeler ve son kullanma tarihleri; tarihi yaklaşanlar için her sabah bildirim |
| **Yapay zeka tarifleri** | Elindeki malzemelere ve hava durumuna göre Gemini ile tarif önerisi |
| **Pişirme modu** | Tarifi adım adım, ekran kapanmadan ve sesli okumayla takip etme |
| **Market fiyatları** | Migros, A101, ŞOK, BİM, CarrefourSA ve Tarım Kredi fiyat karşılaştırması |
| **Alışveriş listesi** | Eksik malzemeler listeye kendiliğinden eklenir |
| **Hane paylaşımı** | Aynı evdekiler davet koduyla katılır; kiler ve liste herkes için anlık güncellenir |
| **Tarif PDF'i ve istatistikler** | Tarifi PDF yapma ya da yazdırma, mutfak kullanımını grafiklerle görme |
| **Premium** | Temel özellikler ücretsiz ve reklam destekli; Premium ile reklamsız kullanım |

Açık ve koyu tema desteklenir. Giriş e-posta, Google, Apple ve Facebook hesaplarıyla yapılabilir.

## Nasıl çalışır

```mermaid
flowchart LR
    APP[Flutter uygulaması] -- fiş fotoğrafı, malzemeler --> GEM[Gemini API]
    APP <--> FS[(Firestore<br/>kiler · liste · hane)]
    CF[Cloud Functions] -- haftalık fiyat güncellemesi --> FS
    CF -- her sabah SKT bildirimi --> FCM[Cloud Messaging]
    FCM --> APP
```

<details>
<summary><b>Geliştirme</b></summary>

<br>

**Teknolojiler:** Flutter (Dart SDK `^3.10.0`), Provider, Firebase (Auth, Firestore, Storage, Cloud Functions, Cloud Messaging, Crashlytics), Google Gemini API, mobile_scanner, Google Mobile Ads, Microsoft Clarity

```bash
git clone https://github.com/dnzrcpbykl/mutfak_asistani.git
cd mutfak_asistani
flutter pub get
```

Çalıştırmadan önce kendi anahtarlarını ekle. Bu dosyalar `.gitignore` içindedir ve repoya **eklenmemelidir**:

1. `lib/secrets.example.dart` dosyasını `lib/secrets.dart` olarak kopyala ve Gemini anahtarını yaz.
2. Kök dizinde `.env` dosyası oluştur: `WEATHER_API_KEY=anahtarin` ([WeatherAPI](https://www.weatherapi.com/))
3. Kendi Firebase projenle `flutterfire configure` çalıştır.
4. Cloud Functions için: `firebase functions:secrets:set GEMINI_API_KEY`

```bash
flutter run

# Cloud Functions
cd functions && npm install && firebase deploy --only functions
```

| Fonksiyon | Görevi |
| --- | --- |
| `marketFiyatGuncelleyiciV2` | Market fiyatlarını zamanlanmış olarak günceller |
| `urunSayisiGetir` | Ürün sayısını döndüren HTTP ucu |
| `dailyExpiryCheck` | Her sabah son kullanma tarihi yaklaşan ürünler için bildirim gönderir |

</details>

---

<sub>**English** · Nevale is an AI-powered kitchen assistant for iOS and Android. Scan a grocery receipt or barcode to fill your pantry, track expiry dates, get Gemini-powered recipe ideas from what you have, cook hands-free, compare prices across Turkish supermarkets and share your pantry with your household.</sub>

<sub>Geliştirici: [Namo Yazılım](https://github.com/dnzrcpbykl) · recep.baykal@yahoo.com</sub>
