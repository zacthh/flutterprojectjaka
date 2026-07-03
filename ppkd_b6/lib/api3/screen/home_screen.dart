import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/local_storage_service.dart';
import '../theme/app_theme.dart';
import 'attendance_history_screen.dart';
import 'dashboard_screen.dart';
import 'leave_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  String _currentLanguage = 'id';

  @override
  void initState() {
    super.initState();
    _loadLanguage();
  }

  Future<void> _loadLanguage() async {
    final lang = await LocalStorageService.getLanguage();
    setState(() {
      _currentLanguage = lang;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Set system navigation bar to be fully transparent for a premium look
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

    final lang = _currentLanguage;
    final titles = [
      'Home',
      lang == 'id' ? 'Izin' : 'Leave',
      lang == 'id' ? 'Statistik' : 'Statistics',
      lang == 'id' ? 'Profil' : 'Profile',
    ];
    final themeKey = isDark ? 'dark' : 'light';
    final screens = [
      DashboardScreen(
        key: ValueKey('dashboard_$themeKey'),
        languageCode: lang,
        onProfileTap: () => setState(() => _currentIndex = 3),
      ),
      LeaveScreen(key: ValueKey('leave_$themeKey'), languageCode: lang),
      AttendanceHistoryScreen(
        key: ValueKey('history_$themeKey'),
        languageCode: lang,
      ),
      ProfileScreen(
        key: ValueKey('profile_$themeKey'),
        languageCode: lang,
        onLanguageChanged: _loadLanguage,
      ),
    ];

    return Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: null,
      body: GlassBackground(
        child: SafeArea(
          bottom: false,
          child: IndexedStack(index: _currentIndex, children: screens),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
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
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: BottomNavigationBar(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  type: BottomNavigationBarType.fixed,
                  selectedItemColor: isDark
                      ? Colors.white
                      : const Color(0xFF6366F1),
                  unselectedItemColor: isDark
                      ? Colors.white.withValues(alpha: 0.4)
                      : const Color(0xFF0F172A).withValues(alpha: 0.4),
                  currentIndex: _currentIndex,
                  onTap: (index) {
                    setState(() => _currentIndex = index);
                  },
                  items: [
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.dashboard_outlined),
                      activeIcon: const Icon(Icons.dashboard),
                      label: titles[0],
                    ),
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.description_outlined),
                      activeIcon: const Icon(Icons.description),
                      label: titles[1],
                    ),
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.history_outlined),
                      activeIcon: const Icon(Icons.history),
                      label: titles[2],
                    ),
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.person_outline),
                      activeIcon: const Icon(Icons.person),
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
