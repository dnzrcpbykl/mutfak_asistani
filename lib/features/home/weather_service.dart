import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';

class WeatherService {
  // WeatherAPI.com'dan aldığınız API Key'i buraya yapıştırın.
  String get apiKey => dotenv.env['WEATHER_API_KEY'] ?? '';

  static const _keyWeatherData  = 'weather_data';       // JSON String
  static const _keyCacheTime    = 'weather_cache_time'; // millisecondsSinceEpoch
  static const _keyCity         = 'weather_city';       // Şehir adı
  static const _keyLat          = 'weather_lat';        // Yuvarlık enlem
  static const _keyLon          = 'weather_lon';        // Yuvarlık boylam
  static const _cacheDuration   = Duration(minutes: 60);

  // Koordinatı ~11 km hassasiyetle yuvarla
  double _roundCoord(double v) => (v * 10).round() / 10.0;

  Future<Position> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Servis açık mı kontrol et
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return Future.error('Konum servisi kapalı.');
    }

    // İzinleri kontrol et
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return Future.error('Konum izni reddedildi.');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return Future.error('location_permanently_denied');
    }

    return await Geolocator.getCurrentPosition();
  }

  Future<Map<String, dynamic>> getWeather() async {
    try {
      Position position = await _determinePosition();
      final double currentLat = _roundCoord(position.latitude);
      final double currentLon = _roundCoord(position.longitude);

      // --- ÖNBELLEK KONTROLÜ ---
      final prefs = await SharedPreferences.getInstance();
      final cacheTime   = prefs.getInt(_keyCacheTime);
      final cachedCity  = prefs.getString(_keyCity);
      final cachedLat   = prefs.getDouble(_keyLat);
      final cachedLon   = prefs.getDouble(_keyLon);
      final cachedRaw   = prefs.getString(_keyWeatherData);

      if (cacheTime != null && cachedCity != null && cachedRaw != null &&
          cachedLat != null && cachedLon != null) {
        final age       = DateTime.now().millisecondsSinceEpoch - cacheTime;
        final sameArea  = cachedLat == currentLat && cachedLon == currentLon;

        if (age < _cacheDuration.inMilliseconds && sameArea) {
          // Önbellek geçerli — API'ye gitme
          return jsonDecode(cachedRaw) as Map<String, dynamic>;
        }
      }
      // -------------------------

      // WeatherAPI.com Endpoint (lang=tr ile Türkçe veri çekiyoruz)
      final url = Uri.parse(
          'https://api.weatherapi.com/v1/current.json?key=$apiKey&q=${position.latitude},${position.longitude}&lang=tr');

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        // WeatherAPI'den gelen veriyi parse ediyoruz
        String conditionText = data['current']['condition']['text'];
        double tempC = data['current']['temp_c'];
        String cityName = data['location']['name'];

        // UI tarafındaki ikon mantığının bozulmaması için 'main' parametresini
        // Türkçe metne göre İngilizce anahtar kelimelere çeviriyoruz.
        String mainCondition = "Clear";
        String lowerCondition = conditionText.toLowerCase();

        if (lowerCondition.contains("yağmur") || lowerCondition.contains("sağanak")) {
          mainCondition = "Rain";
        } else if (lowerCondition.contains("kar")) {
          mainCondition = "Snow";
        } else if (lowerCondition.contains("bulut") || lowerCondition.contains("kapalı")) {
          mainCondition = "Clouds";
        }

        final result = {
          'temp': tempC.round(),
          'description': conditionText, // Örn: "Parçalı Bulutlu"
          'main': mainCondition, // UI'daki ikon seçimi için (Rain, Clear vb.)
          'city': cityName,
          'success': true
        };

        // --- ÖNBELLEĞİ GÜNCELLE ---
        await prefs.setString(_keyWeatherData, jsonEncode(result));
        await prefs.setInt(_keyCacheTime, DateTime.now().millisecondsSinceEpoch);
        await prefs.setString(_keyCity, cityName);
        await prefs.setDouble(_keyLat, currentLat);
        await prefs.setDouble(_keyLon, currentLon);
        // ---------------------------

        return result;
      } else {
        return {'success': false, 'error': 'Hava durumu alınamadı (Kod: ${response.statusCode})'};
      }
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // Havaya Göre Şefin Tavsiyesi
    static String getSuggestion(String mainCondition, int temp) {
    // Önce sıcaklığa bak
    if (temp < 5) return "Brrr! Hava buz gibi ❄️ Fırını çalıştırıp evi ısıtacak bir yemek yap.";
    if (temp < 12) return "Serin bir gün 🧣 Sıcak bir çorba veya güveç harika gider.";
    if (temp > 30) return "Çok sıcak! ☀️ Ocağı fazla yakma, salata veya soğuk sandviç yap.";
    
    // Sonra hava durumuna bak (Main parametresi yukarıda ürettiğimiz İngilizce kod)
    if (mainCondition == "Rain") return "Dışarısı yağmurlu 🌧️ Çayını demle, kurabiye yap.";
    if (mainCondition == "Snow") return "Kar yağıyor! ☃️ Sahlep veya sıcak çikolata zamanı.";
    if (mainCondition == "Clouds") return "Hava kapalı ☁️ Mutfağı renklendirecek bir tatlıya ne dersin?";
    
    return "Hava mis gibi! ☀️ Taze sebzelerle harikalar yaratabilirsin.";
  }
}