import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart'; // EKLENDİ
import 'package:connectivity_plus/connectivity_plus.dart';
import '../../core/utils/ad_service.dart'; // EKLENDİ
import '../profile/profile_service.dart';
import 'home_screen.dart';
import '../recipes/recipe_recommendation_screen.dart';
import '../shopping_list/shopping_list_view.dart';
import '../profile/profile_screen.dart';
import 'dashboard_screen.dart';

class MainLayout extends StatefulWidget {
  const MainLayout({super.key});
  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  int _currentIndex = 0;

  // --- BAĞLANTI DEĞİŞKENLERİ ---
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;
  bool _isOffline = false;

  // --- REKLAM DEĞİŞKENLERİ ---
  BannerAd? _bottomBannerAd;
  bool _isBannerAdReady = false;
  final AdService _adService = AdService();

  late List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      DashboardScreen(onTabChange: _changeTab),
      const HomeScreen(),
      const RecipeRecommendationScreen(),
      const ShoppingListView(),
      const ProfileScreen(),
    ];

    // FCM token'ı arka planda kaydet — await yok, uygulama beklemez
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProfileService>().saveFcmToken();
    });

    // Bağlantı dinleyicisi
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((results) {
      final offline = results.every((r) => r == ConnectivityResult.none);
      if (mounted) setState(() => _isOffline = offline);
    });

    // Reklamı yükle
    _bottomBannerAd = _adService.createBannerAd(
      onAdLoaded: () {
        if (mounted) setState(() => _isBannerAdReady = true);
      }
    )..load();
  }

  @override
  void dispose() {
    _connectivitySubscription.cancel();
    _bottomBannerAd?.dispose(); // Hafıza sızıntısını önle
    super.dispose();
  }

  void _changeTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Body'i Column içine aldık ki reklamı en alta sıkıştıralım
      body: Column(
        children: [
          // İnternet Bağlantısı Yok Banneri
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
          // Sayfa İçeriği (Geri kalan alanı kaplar)
          Expanded(
            child: IndexedStack(
              index: _currentIndex,
              children: _pages,
            ),
          ),
          
          // SABİT REKLAM ALANI
          if (_isBannerAdReady && _bottomBannerAd != null)
            SizedBox(
              width: _bottomBannerAd!.size.width.toDouble(),
              height: _bottomBannerAd!.size.height.toDouble(),
              child: AdWidget(ad: _bottomBannerAd!),
            ),
        ],
      ),
      
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _changeTab,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Ana'),
          NavigationDestination(icon: Icon(Icons.kitchen_outlined), selectedIcon: Icon(Icons.kitchen), label: 'Kiler'),
          NavigationDestination(icon: Icon(Icons.restaurant_menu_outlined), selectedIcon: Icon(Icons.restaurant_menu), label: 'Şef'),
          NavigationDestination(icon: Icon(Icons.shopping_cart_outlined), selectedIcon: Icon(Icons.shopping_cart), label: 'Liste'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }
}