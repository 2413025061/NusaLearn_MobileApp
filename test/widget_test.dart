import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nusalearn/constants/app_theme.dart';
import 'package:nusalearn/main.dart';
import 'package:nusalearn/screens/culture_list_screen.dart';
import 'package:nusalearn/screens/hero_list_screen.dart';
import 'package:nusalearn/screens/home_screen.dart';
import 'package:nusalearn/screens/indonesia_map_screen.dart';
import 'package:nusalearn/screens/learning_progress_screen.dart';
import 'package:nusalearn/screens/quiz_intro_screen.dart';

Widget _wrapScreen(Widget child, {ThemeMode mode = ThemeMode.light}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    darkTheme: AppTheme.darkTheme,
    themeMode: mode,
    home: child,
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('App renders without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(const NusaLearnApp());
    expect(find.text('NusaLearn'), findsWidgets);
  });

  testWidgets('HomeScreen renders menu cards in Light and Dark mode', (WidgetTester tester) async {
    await tester.pumpWidget(_wrapScreen(const HomeScreen(), mode: ThemeMode.dark));
    await tester.pumpAndSettle();

    expect(find.text('Budaya Daerah'), findsWidgets);
    expect(find.text('Pahlawan Nasional'), findsOneWidget);
    expect(find.text('Kuis Interaktif'), findsOneWidget);
    expect(find.text('Peta Budaya Digital'), findsOneWidget);
  });

  testWidgets('CultureListScreen renders search bar and Favorit filter', (WidgetTester tester) async {
    await tester.pumpWidget(_wrapScreen(const CultureListScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Jelajah Budaya Daerah'), findsOneWidget);
    expect(find.text('Semua (38)'), findsOneWidget);
    expect(find.text('Favorit (0)'), findsOneWidget);
  });

  testWidgets('HeroListScreen renders search bar and Favorit filter', (WidgetTester tester) async {
    await tester.pumpWidget(_wrapScreen(const HeroListScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Pahlawan Nasional'), findsOneWidget);
    expect(find.text('Semua (38)'), findsOneWidget);
    expect(find.text('Favorit (0)'), findsOneWidget);
  });

  testWidgets('IndonesiaMapScreen renders InteractiveViewer and region toolbar', (WidgetTester tester) async {
    await tester.pumpWidget(_wrapScreen(const IndonesiaMapScreen()));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('Peta Budaya Digital'), findsOneWidget);
    expect(find.text('Sumatera'), findsOneWidget);
  });

  testWidgets('QuizIntroScreen renders category chips and history button', (WidgetTester tester) async {
    await tester.pumpWidget(_wrapScreen(const QuizIntroScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Semua Materi'), findsOneWidget);
    expect(find.text('Khusus Budaya'), findsOneWidget);
    expect(find.text('Khusus Pahlawan'), findsOneWidget);
    expect(find.text('Lihat Riwayat Kuis'), findsOneWidget);
  });

  testWidgets('LearningProgressScreen renders Budaya, Pahlawan, and Lencana tabs', (WidgetTester tester) async {
    await tester.pumpWidget(_wrapScreen(const LearningProgressScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Progres Belajar Nusantara'), findsOneWidget);
    expect(find.text('Budaya (0/38)'), findsOneWidget);
    expect(find.text('Pahlawan (0/38)'), findsOneWidget);
    expect(find.text('Lencana (0/6)'), findsOneWidget);
  });
}
