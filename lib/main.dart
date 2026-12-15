import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'constants/app_colors.dart';
import 'constants/app_theme.dart';
import 'services/theme_service.dart';
import 'services/sound_service.dart';
import 'services/database_service.dart';
import 'services/tts_service.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Inisialisasi tema tersimpan, audio, basis data lokal SQLite, dan TTS
  await ThemeService.init();
  await SoundService.init();
  await DatabaseService.init();
  // Inisialisasi TTS tanpa memblokir startup UI apabila engine TTS lambat merespons.
  TtsService.init();

  runApp(const NusaLearnApp());
}

class NusaLearnApp extends StatelessWidget {
  const NusaLearnApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeService.themeModeNotifier,
      builder: (context, currentThemeMode, child) {
        final isDark = currentThemeMode == ThemeMode.dark;

        SystemChrome.setSystemUIOverlayStyle(
          SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
            systemNavigationBarColor: isDark ? AppColors.backgroundDark : AppColors.background,
            systemNavigationBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          ),
        );

        return MaterialApp(
          title: 'NusaLearn',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: currentThemeMode,
          home: const SplashScreen(),
        );
      },
    );
  }
}
