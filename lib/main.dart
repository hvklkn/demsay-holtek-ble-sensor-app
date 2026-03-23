import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'services/ble_service.dart';
import 'screens/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  runApp(
    ChangeNotifierProvider(
      create: (_) => BleService(),
      child: const DemsayTempSensorApp(),
    ),
  );
}

class DemsayTempSensorApp extends StatelessWidget {
  const DemsayTempSensorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Demsay Temp Sensor',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1A237E),
          brightness: Brightness.light,
        ).copyWith(
          surface: const Color(0xFFF7F9FF),
          surfaceContainerLowest: const Color(0xFFFFFFFF),
          surfaceContainerLow: const Color(0xFFF0F3FF),
          surfaceContainer: const Color(0xFFE8ECFF),
          surfaceContainerHigh: const Color(0xFFDFE4FF),
          surfaceContainerHighest: const Color(0xFFD6DBFF),
        ),
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: const Color(0xFFF0F3FF),

        // Typography — tighter tracking for premium feel
        textTheme: const TextTheme(
          headlineLarge: TextStyle(
              letterSpacing: -0.5, fontWeight: FontWeight.w800),
          headlineMedium: TextStyle(
              letterSpacing: -0.25, fontWeight: FontWeight.w700),
          headlineSmall: TextStyle(
              letterSpacing: -0.25, fontWeight: FontWeight.w700),
          titleLarge: TextStyle(
              letterSpacing: -0.1, fontWeight: FontWeight.w700),
          titleMedium: TextStyle(
              letterSpacing: 0, fontWeight: FontWeight.w600),
          titleSmall: TextStyle(
              letterSpacing: 0, fontWeight: FontWeight.w600),
          bodyLarge: TextStyle(
              letterSpacing: 0.1, fontWeight: FontWeight.w400),
          bodyMedium: TextStyle(
              letterSpacing: 0.15, fontWeight: FontWeight.w400),
          bodySmall: TextStyle(
              letterSpacing: 0.2, fontWeight: FontWeight.w400),
          labelLarge: TextStyle(
              letterSpacing: 0.5, fontWeight: FontWeight.w700),
        ),

        // Cards — flat with subtle tinted border
        cardTheme: CardThemeData(
          elevation: 0,
          color: const Color(0xFFFFFFFF),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFDEE2FF), width: 1),
          ),
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        ),

        // FilledButton — tall, rounded, bold label
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(
                fontWeight: FontWeight.w700, letterSpacing: 0.4),
            elevation: 0,
          ),
        ),

        // TextButton
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(
                fontWeight: FontWeight.w600, letterSpacing: 0.3),
          ),
        ),

        // Input fields
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: Color(0xFFEEF1FF),
          contentPadding:
              EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            borderSide: BorderSide(color: Color(0xFFDEE2FF)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            borderSide: BorderSide(color: Color(0xFFDEE2FF)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            borderSide:
                BorderSide(color: Color(0xFF1A237E), width: 1.5),
          ),
        ),

        // Chips
        chipTheme: const ChipThemeData(
          shape: StadiumBorder(),
          elevation: 0,
        ),

        // Divider
        dividerTheme: const DividerThemeData(
          space: 1,
          thickness: 1,
          color: Color(0xFFDEE2FF),
        ),

        // SnackBar
        snackBarTheme: const SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
          ),
        ),

        // FAB
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          shape: StadiumBorder(),
          elevation: 2,
        ),

        // AppBar
        appBarTheme: const AppBarTheme(
          elevation: 0,
          scrolledUnderElevation: 0,
          systemOverlayStyle: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
          ),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

