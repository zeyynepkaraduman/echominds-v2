import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'ui/home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Load .env from project root when running via IDE; in release, prefer dart-define
  try {
    await dotenv.load(fileName: 'assets/.env');
  } catch (_) {}
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ElevenLabs Demo',
      theme: ThemeData(
        colorScheme: ColorScheme(
          brightness: Brightness.light,
          primary: const Color(0xFF1565C0),      // Mavi
          onPrimary: Colors.white,               // Beyaz
          secondary: const Color(0xFF90A4AE),    // Gri
          onSecondary: Colors.white,
          background: Colors.white,              // Beyaz arka plan
          onBackground: const Color(0xFF263238), // Koyu gri yazı
          surface: const Color(0xFFF3F7FA),      // Açık gri yüzeyler
          onSurface: const Color(0xFF263238),
          error: Colors.red,
          onError: Colors.white,
        ),
        scaffoldBackgroundColor: Colors.white,
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

// Removed template counter page; using HomePage instead
