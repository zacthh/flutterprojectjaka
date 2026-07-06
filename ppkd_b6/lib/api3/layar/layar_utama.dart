import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../layanan/layanan_penyimpanan_lokal.dart';
import '../tema/tema_aplikasi.dart';
import 'layar_beranda.dart';
import 'layar_izin.dart';
import 'layar_profil.dart';
import 'layar_riwayat_kehadiran.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  String _currentLanguage = 'id';
  List<Widget>? _screens;

  @override
  void initState() {
    super.initState();
    _loadLanguage();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateSystemUI();
    // Rebuild screens jika belum ada (first time) atau tema berubah
    _screens ??= _buildScreens();
  }

  void _updateSystemUI() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      ),
    );
  }

  List<Widget> _buildScreens() {
    return [
      DashboardScreen(
        languageCode: _currentLanguage,
        onProfileTap: () => setState(() => _currentIndex = 3),
      ),
      LeaveScreen(languageCode: _currentLanguage),
      AttendanceHistoryScreen(languageCode: _currentLanguage),
      ProfileScreen(
        languageCode: _currentLanguage,
        onLanguageChanged: _loadLanguage,
      ),
    ];
  }

  Future<void> _loadLanguage() async {
    final lang = await LocalStorageService.getLanguage();
    if (mounted) {
      setState(() {
        _currentLanguage = lang;
        _screens = _buildScreens(); // Rebuild screens dengan bahasa baru
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final lang = _currentLanguage;
    final titles = [
      'Home',
      lang == 'id' ? 'Izin' : 'Leave',
      lang == 'id' ? 'Statistik' : 'Statistics',
      lang == 'id' ? 'Profil' : 'Profile',
    ];

    return Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: null,
      body: GlassBackground(
        child: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _currentIndex,
            children: _screens ?? _buildScreens(),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Container(
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.black.withValues(alpha: 0.4)
                      : Colors.white.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.15)
                        : Colors.black.withValues(alpha: 0.08),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: isDark ? 0.3 : 0.08,
                      ),
                      blurRadius: 20,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: BottomNavigationBar(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  type: BottomNavigationBarType.fixed,
                  selectedItemColor: isDark ? Colors.white : Color(0xFF6366F1),
                  unselectedItemColor: isDark
                      ? Colors.white.withValues(alpha: 0.4)
                      : Color(0xFF0F172A).withValues(alpha: 0.4),
                  currentIndex: _currentIndex,
                  onTap: (index) {
                    setState(() => _currentIndex = index);
                  },
                  items: [
                    BottomNavigationBarItem(
                      icon: Icon(Icons.dashboard_outlined),
                      activeIcon: Icon(Icons.dashboard),
                      label: titles[0],
                    ),
                    BottomNavigationBarItem(
                      icon: Icon(Icons.description_outlined),
                      activeIcon: Icon(Icons.description),
                      label: titles[1],
                    ),
                    BottomNavigationBarItem(
                      icon: Icon(Icons.history_outlined),
                      activeIcon: Icon(Icons.history),
                      label: titles[2],
                    ),
                    BottomNavigationBarItem(
                      icon: Icon(Icons.person_outline),
                      activeIcon: Icon(Icons.person),
                      label: titles[3],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
