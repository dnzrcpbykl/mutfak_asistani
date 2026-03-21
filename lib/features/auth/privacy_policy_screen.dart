// lib/features/auth/privacy_policy_screen.dart

import 'package:flutter/material.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Gizlilik Politikası", style: TextStyle(fontSize: 18)),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        elevation: 1,
      ),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          padding: const EdgeInsets.all(24.0),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Nevale - Gizlilik Politikası",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 20),
              Text(
                """
Son Güncelleme: 8 Aralık 2025

1. Giriş
Nevale ("Uygulama") olarak, gizliliğinize önem veriyoruz. Bu Gizlilik Politikası, uygulamamızı kullandığınızda verilerinizin nasıl toplandığını, kullanıldığını ve paylaşıldığını açıklar.

2. Toplanan Veriler ve İzinler
Uygulamamızın tam fonksiyonlu çalışabilmesi için aşağıdaki izinlere ve verilere ihtiyaç duyulmaktadır:

• Kamera İzni: Market fişlerini tarayarak (OCR teknolojisi ile) ürünleri kilerinize otomatik eklemek ve dilerseniz profil fotoğrafı yüklemek için kullanılır. Görüntüler sadece anlık işlem için kullanılır.
• Konum İzni: Size en yakın market fiyatlarını karşılaştırmak ve bulunduğunuz bölgenin hava durumuna göre (Örn: Soğuk havada çorba) yemek tarifi önermek için kullanılır.
• Galeri/Depolama İzni: Cihazınızdaki kayıtlı fiş fotoğraflarını yükleyebilmeniz için istenir.
• E-posta ve Kimlik Bilgileri: Firebase Authentication sistemi üzerinden güvenli oturum açmanız ve verilerinizi (kiler, favori tarifler) bulutta saklayabilmeniz için kullanılır.

3. Üçüncü Taraf Hizmetler
Uygulama altyapısında aşağıdaki güvenilir servis sağlayıcılar kullanılmaktadır:
• Google Firebase: Veri tabanı ve kimlik doğrulama işlemleri için.
• Google AdMob: Size ücretsiz hizmet sunabilmemiz için uygulama içinde reklamlar gösterilir. AdMob, size uygun reklamlar sunmak için cihaz kimliği (Advertising ID) verisini kullanabilir.
• Google Gemini AI: Kilerinizdeki malzemelere göre tarif üretmek için Yapay Zeka servisi kullanılır. Tarif üretimi sırasında kişisel verileriniz değil, sadece malzeme listesi gönderilir.

4. Veri Güvenliği ve Silme Hakkı
Verileriniz şifreli sunucularda saklanır. Hesabınızı ve tüm verilerinizi dilediğiniz zaman uygulama içerisindeki Ayarlar > Hesabımı Sil seçeneği ile kalıcı olarak silebilirsiniz.

5. Sorumluluk Reddi (Disclaimer)
• Uygulamadaki market fiyatları ve stok durumları tahmini verilerdir, marketteki raf fiyatıyla farklılık gösterebilir.
• Yapay zeka tarafından üretilen tarifler öneri niteliğindedir. Alerjen uyarısı ve sağlık konularında son karar kullanıcıya aittir.

6. İletişim
Gizlilik politikamızla ilgili sorularınız için: recep.baykal@yahoo.com
""",
                style: TextStyle(fontSize: 14, height: 1.6, color: Colors.black87),
              ),
            ],
          ),
        ),
      ),
    );
  }
}