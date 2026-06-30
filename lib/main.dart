import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/horoscope_provider.dart';
import 'screens/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      create: (_) => HoroscopeProvider(),
      child: const AstroChartApp(),
    ),
  );
}

class AstroChartApp extends StatelessWidget {
  const AstroChartApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Astro Chart',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.light(
          primary: const Color(0xFF7B5EA7),
          secondary: const Color(0xFF9B59B6),
          surface: const Color(0xFFF8F4EF),
          onPrimary: Colors.white,
          onSecondary: Colors.white,
          onSurface: const Color(0xFF2D1B4E),
        ),
        scaffoldBackgroundColor: const Color(0xFFF8F4EF),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF0EAE2),
          foregroundColor: Color(0xFF2D1B4E),
          elevation: 0,
        ),
        textTheme: const TextTheme(
          bodyLarge: TextStyle(color: Color(0xFF2D1B4E)),
          bodyMedium: TextStyle(color: Color(0xFF2D1B4E)),
          bodySmall: TextStyle(color: Color(0xFF5A4A6A)),
        ),
        dropdownMenuTheme: const DropdownMenuThemeData(
          textStyle: TextStyle(color: Color(0xFF2D1B4E)),
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFFFFFFFF),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 1,
        ),
        inputDecorationTheme: InputDecorationTheme(
          labelStyle: const TextStyle(color: Color(0xFF5A4A6A)),
          hintStyle: TextStyle(color: const Color(0xFF5A4A6A).withValues(alpha: 0.6)),
        ),
        dividerTheme: DividerThemeData(color: const Color(0xFF2D1B4E).withValues(alpha: 0.1)),
        tabBarTheme: const TabBarThemeData(
          labelColor: Color(0xFF7B5EA7),
          unselectedLabelColor: Color(0xFF9E8CB0),
          indicatorColor: Color(0xFF7B5EA7),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
