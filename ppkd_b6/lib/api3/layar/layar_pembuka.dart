import 'package:flutter/material.dart';

import '../layanan/layanan_api.dart';
import '../layanan/layanan_penyimpanan_lokal.dart';
import 'layar_masuk.dart';
import 'layar_pilih_bahasa.dart';
import 'layar_utama.dart';

class Api3SplashScreen extends StatefulWidget {
  const Api3SplashScreen({super.key});

  @override
  State<Api3SplashScreen> createState() => _Api3SplashScreenState();
}

class _Api3SplashScreenState extends State<Api3SplashScreen> {
  String _lang = 'id'; // default sebelum storage dibaca

  @override
  void initState() {
    super.initState();
    _checkToken();
  }

  Future<void> _checkToken() async {
    final token = await LocalStorageService.getToken();
    final hasLanguage = await LocalStorageService.hasLanguage();

    // Baca bahasa tersimpan untuk tampilkan teks yang benar
    final savedLang = await LocalStorageService.getLanguage();
    if (mounted) setState(() => _lang = savedLang);

    // Memberikan jeda sedikit untuk efek splash screen
    await Future.delayed(Duration(seconds: 2));

    if (!mounted) return;

    if (token != null && token.isNotEmpty) {
      ApiService.token = token;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => HomeScreen()),
      );
    } else if (hasLanguage) {
      final lang = await LocalStorageService.getLanguage();
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => LoginScreen(languageCode: lang)),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => LanguageSelectionScreen()),
      );
    }
  }

  /// Teks subtitle sesuai bahasa
  String get _subtitle => _lang == 'en'
      ? 'Your accurate attendance companion'
      : 'Teman absenmu yang akurat';

  /// Teks loading sesuai bahasa
  String get _loadingText => _lang == 'en' ? 'Loading...' : 'Memuat...';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final txtColor = isDark ? Colors.white : Color(0xFF0F172A);
    final subColor = isDark ? Colors.white70 : Color(0xFF475569);
    final containerColor = isDark
        ? Colors.white.withValues(alpha: 0.18)
        : Colors.black.withValues(alpha: 0.05);
    final shadowColor = isDark
        ? Colors.black.withValues(alpha: 0.3)
        : Colors.black.withValues(alpha: 0.1);

    final bgColors = isDark
        ? [Color(0xFF1E3A8A), Color(0xFF020617)]
        : [Color(0xFFEFF6FF), Color(0xFFBFDBFE)];

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topLeft,
            radius: 1.5,
            colors: bgColors,
          ),
        ),
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    padding: EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: containerColor,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: shadowColor,
                          blurRadius: 20,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: Image.asset(
                          'assets/images/logo-absensi.jpg',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 32),
                  Text(
                    'HI Probsen',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: txtColor,
                      letterSpacing: 1.5,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    _subtitle,
                    style: TextStyle(
                      fontSize: 16,
                      color: subColor,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              bottom: 60,
              left: 0,
              right: 0,
              child: Column(
                children: [
                  SizedBox(
                    width: 32,
                    height: 32,
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(txtColor),
                      strokeWidth: 3,
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    _loadingText,
                    style: TextStyle(
                      fontSize: 11,
                      color: subColor.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
