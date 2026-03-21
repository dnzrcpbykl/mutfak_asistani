// lib/core/utils/ingredient_normalizer.dart

class IngredientNormalizer {
  // Türkçe karakter normalizer
  static String normalize(String text) {
    return text
        .toLowerCase()
        .replaceAll('İ', 'i')
        .replaceAll('I', 'i')
        .replaceAll('ı', 'i')
        .replaceAll('ğ', 'g')
        .replaceAll('Ğ', 'g')
        .replaceAll('ü', 'u')
        .replaceAll('Ü', 'u')
        .replaceAll('ş', 's')
        .replaceAll('Ş', 's')
        .replaceAll('ö', 'o')
        .replaceAll('Ö', 'o')
        .replaceAll('ç', 'c')
        .replaceAll('Ç', 'c')
        .replaceAll(RegExp(r'[^\w\s]'), '');
  }

  // Ürün ismindeki miktar/birim bilgilerini temizle (Örn: "Ayçiçek Yağı 5L" -> "Ayçiçek Yağı")
  static String cleanName(String raw) {
    String processed = normalize(raw);
    processed = processed.replaceAll(RegExp(r'\(.*?\)', caseSensitive: false), '');
    processed = processed.replaceAll(RegExp(r'%\d+'), '');
    processed = processed.replaceAll(
      RegExp(r'\d+[\.,]?\d*\s*(adet|tane|kg|kilogram|gr|gram|lt|litre|ml|mililitre|bardak|kasik|paket|kutu|demet|dilim)\s*', caseSensitive: false),
      '',
    );
    processed = processed.replaceAll(RegExp(r'^\d+\s+'), '');
    return processed.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  // Baş harfleri büyüt (her kelime için)
  static String toTitleCase(String text) {
    if (text.isEmpty) return text;
    return text.split(' ').map((word) {
      if (word.isEmpty) return '';
      if (word.startsWith('(')) return word.toUpperCase();
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }
}
