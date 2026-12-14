import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'providers/sleep_provider.dart';
import 'screens/dashboard_screen.dart';

void main() {
  // Ensure Flutter binding is initialized
  WidgetsFlutterBinding.ensureInitialized();
  
  // Set preferred orientations (portrait only for premium feel and layout consistency)
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Make status bar and system navigation bar immersive and dark
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Color(0xFF03050F), // Matches starry night top color
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SleepProvider(),
      child: MaterialApp(
        title: 'SleepSheep',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF03050F),
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFF8B5CF6),      // Purple
            secondary: Color(0xFF67E8F9),    // Cyan
            surface: Color(0xFF0C1033),      // Dark navy container
            error: Colors.redAccent,
          ),
          textTheme: const TextTheme(
            titleLarge: TextStyle(
              fontFamily: 'Outfit',
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
            bodyLarge: TextStyle(
              fontFamily: 'Outfit',
              letterSpacing: 0.25,
            ),
          ),
          bottomSheetTheme: const BottomSheetThemeData(
            backgroundColor: Colors.transparent,
            elevation: 0,
          ),
        ),
        home: const DashboardScreen(),
      ),
    );
  }
}
