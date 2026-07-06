import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:ppkd_b6/api3/penyedia/penyedia_tema.dart';
import 'package:ppkd_b6/api3/tema/tema_aplikasi.dart';
import 'package:ppkd_b6/api3/layar/layar_pembuka.dart' as ppkd_api3_splash;
import 'package:ppkd_b6/local/database/preference_handler.dart';
import 'package:provider/provider.dart';

import 'api3/layanan/layanan_api.dart';
import 'api3/layanan/layanan_penyimpanan_lokal.dart';
import 'api3/layanan/layanan_notifikasi.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  await initializeDateFormatting('en_US');
  await Preference.init();

  // Initialize notifications
  final notificationService = NotificationService();
  await notificationService.init();

  // Re-schedule notifications if they were enabled
  final notificationsEnabled = await LocalStorageService.getNotificationEnabled();
  if (notificationsEnabled) {
    await notificationService.scheduleDailyReminders();
  }

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  /// Dipanggil dari mana saja untuk mengubah locale secara global
  static void setLocale(BuildContext context, Locale newLocale) {
    final state = context.findAncestorStateOfType<_MyAppState>();
    state?.setLocale(newLocale);
  }

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  Locale _locale = const Locale('id');

  @override
  void initState() {
    super.initState();
    _loadSavedLocale();
  }

  Future<void> _loadSavedLocale() async {
    final lang = await LocalStorageService.getLanguage();
    if (mounted) {
      setState(() => _locale = Locale(lang));
    }
  }

  void setLocale(Locale locale) {
    setState(() => _locale = locale);
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            title: 'Absensi PPKD',
            debugShowCheckedModeBanner: false,
            navigatorKey: appNavigatorKey, // untuk auto-logout dari interceptor
            themeMode: themeProvider.themeMode,
            theme: AppTheme.light,
            darkTheme: ThemeData(
              colorScheme: ColorScheme.fromSeed(
                seedColor: const Color(0xFF60A5FA),
                brightness: Brightness.dark,
              ),
              useMaterial3: true,
              cardTheme: const CardThemeData(margin: EdgeInsets.zero),
            ),
            // ─── Localization ──────────────────────────────────────────────
            locale: _locale,
            supportedLocales: const [
              Locale('id'), // Bahasa Indonesia
              Locale('en'), // English
            ],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            // ───────────────────────────────────────────────────────────────
            home: const ppkd_api3_splash.Api3SplashScreen(),
          );
        },
      ),
    );
  }
}

