import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:ppkd_b6/api/providers/crypto_provider.dart';
import 'package:ppkd_b6/api/views/crypto_navigator.dart'; // Import the new navigator
import 'package:ppkd_b6/api/views/crypto_splash_screen.dart';
import 'package:ppkd_b6/api3/providers/theme_provider.dart';
import 'package:ppkd_b6/api3/theme/app_theme.dart';
import 'package:ppkd_b6/api3/screen/splash_screen.dart' as ppkd_api3_splash;
import 'package:ppkd_b6/flutter8.dart'; // File Navigator8 lu
import 'package:ppkd_b6/local/database/preference_handler.dart';
import 'package:ppkd_b6/loginn.dart';
import 'package:ppkd_b6/splashscreen.dart';
import 'package:provider/provider.dart';

import 'api3/services/local_storage_service.dart';
import 'api3/services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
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

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CryptoProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            title: 'Absensi PPKD',
            debugShowCheckedModeBanner: false,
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
            initialRoute: '/api3',
            routes: {
              '/api3': (context) => const ppkd_api3_splash.Api3SplashScreen(),
              SplashScreen.routeName: (context) => SplashScreen(),
              TampilanLogin.routeName: (context) => TampilanLogin(),
              Navigator8.routeName: (context) => Navigator8(),
              CryptoNavigator.routeName: (context) => CryptoNavigator(),
              CryptoSplashScreen.routeName: (context) =>
                  const CryptoSplashScreen(),
            },
          );
        },
      ),
    );
  }
}
