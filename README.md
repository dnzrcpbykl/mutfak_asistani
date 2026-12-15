# Mutfak Asistanı  

<p>
  <img src="https://img.shields.io/badge/Uygulama-Nevale-00E5FF?style=flat-square" alt="Uygulama adı: Nevale" />
  <img src="https://img.shields.io/badge/Flutter-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Firebase-FFCA28?style=flat-square&logo=firebase&logoColor=black" alt="Firebase" />
  <img src="https://img.shields.io/badge/Gemini_API-8E75B2?style=flat-square&logo=googlegemini&logoColor=white" alt="Gemini API" />
  <img src="https://img.shields.io/badge/iOS_%7C_Android-1A1A2E?style=flat-square" alt="iOS ve Android" />
</p>

**Türkiye’nin ilk gerçek yapay zeka destekli mutfak asistanı**  
Buzdolabındaki malzemeleri söyle ya da market fişini okut, gerisini bize bırak. Akıllı tarif önerileri, fiyat karşılaştırması, alışveriş listesi ve aileyle paylaşım — hepsi tek uygulamada.

<a href="https://github.com/dnzrcpbykl/mutfak_asistani">
  <img src="assets/icon.png" width="100%" alt="Mutfak Asistanı Logo" />
</a>

## Özellikler

| Özellik                              | Açıklama                                                                                 |
|--------------------------------------|------------------------------------------------------------------------------------------|
| **Fiş & Barkod Okuma**               | Market fişini kamerayla tarat → malzemeler otomatik eklensin! Okunan ürün adlarını eklemeden önce düzeltebilirsin. |
| **Buzdolabı Envanteri**              | Evde hangi malzemeler var? Hangi tarihte bitiyor? Hepsini takip et.                     |
| **AI Tarif Önerisi (Gemini)**        | Elindeki malzemelere + hava durumuna göre en uygun tarifleri anında öneriyoruz.          |
| **Market Fiyat Karşılaştırması**     | Migros, A101, Şok, Bim, CarrefourSA, Tarım Kredi… En ucuz nereden alınır? Gösteriyoruz. |
| **Akıllı Alışveriş Listesi**         | Eksik malzemeler otomatik listeye eklenir, markete göre sıralanır.                      |
| **Aile / Ev Paylaşımı**              | Aynı evdeki herkes davet koduyla katılır; buzdolabı ve liste gerçek zamanlı güncellenir. |
| **Pişirme Modu**                     | Tarifi adım adım takip et; ekran kapanmaz, adımlar sesli okunur.                         |
| **SKT Bildirimleri**                 | Son kullanma tarihi yaklaşan ürünler için her sabah bildirim.                            |
| **Mutfak İstatistikleri**            | Mutfak kullanımını grafiklerle gör.                                                      |
| **Tarif PDF & Yazdır**               | Beğendiğin tarifi PDF yap ya da direkt yazdır.                                           |
| **Premium & Reklam Destekli**        | Temel özellikler ücretsiz, reklamsız deneyim ve gelişmiş özellikler için Premium.       |
| **Karanlık Mod & Modern UI**         | Flutter ile hazırlanmış, akıcı animasyonlar ve göz yormayan tasarım.                    |

## Ekran Görüntüleri

<p>
  <img src="assets/onboarding1.png" width="32%" alt="Fiş tarama çizimi" />
  <img src="assets/onboarding2.png" width="32%" alt="Aşçı robot ile tarif önerisi çizimi" />
  <img src="assets/onboarding3.png" width="32%" alt="Kiler ve son kullanma takibi çizimi" />
</p>

*(Daha fazla ekran görüntüsü yakında eklenecek)*

## Teknolojiler

- **Flutter** – Tek kodla iOS, Android, Web, Windows, macOS, Linux  
- **Firebase** – Auth (e-posta, Google, Apple, Facebook), Firestore, Storage, Cloud Functions, Cloud Messaging, Crashlytics  
- **Google Gemini API** – Fiş okuma ve yapay zeka tarif önerileri  
- **Google ML Kit** – Barkod okuma  
- **Google Mobile Ads** – Monetizasyon  
- **Provider** – State management  

## Nasıl Çalışır

```mermaid
flowchart LR
    APP[Flutter uygulaması] -- fiş fotoğrafı, malzemeler --> GEM[Gemini API]
    APP <--> FS[(Firestore<br/>kiler · liste · hane)]
    CF[Cloud Functions] -- haftalık fiyat güncellemesi --> FS
    CF -- her sabah SKT bildirimi --> FCM[Cloud Messaging]
    FCM --> APP
```

## Kurulum & Geliştirme

```bash
# Repo'yu klonla
git clone https://github.com/dnzrcpbykl/mutfak_asistani.git
cd mutfak_asistani

# Bağımlılıkları yükle
flutter pub get

# Anahtarları ekle (bu dosyalar .gitignore içinde, repoya eklenmez)
cp lib/secrets.example.dart lib/secrets.dart   # Gemini anahtarını yaz
echo "WEATHER_API_KEY=anahtarin" > .env          # WeatherAPI anahtarı
flutterfire configure                          # Firebase yapılandırması

# Çalıştır
flutter run
```

### Cloud Functions

```bash
cd functions
npm install
firebase functions:secrets:set GEMINI_API_KEY
firebase deploy --only functions
```

| Fonksiyon                   | Görevi                                                            |
|-----------------------------|-------------------------------------------------------------------|
| `marketFiyatGuncelleyiciV2` | Market fiyatlarını zamanlanmış olarak günceller                   |
| `urunSayisiGetir`           | Ürün sayısını döndüren HTTP ucu                                   |
| `dailyExpiryCheck`          | Her sabah son kullanma tarihi yaklaşan ürünler için bildirim gönderir |

---

<sub>Geliştirici: [Namo Yazılım](https://github.com/dnzrcpbykl) · recep.baykal@yahoo.com</sub>
