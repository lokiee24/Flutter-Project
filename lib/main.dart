import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'services/database_service.dart';
import 'services/auth_service.dart';
import 'screens/auth/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/volunteer/volunteer_dashboard.dart';
import 'screens/admin/admin_panel.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<DatabaseService>(create: (_) => DatabaseService()),
        Provider<AuthService>(create: (_) => AuthService()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Smart Parking',
        theme: ThemeData(
          colorScheme: ColorScheme.dark(
            primary: const Color(0xFF00D4FF),
            surface: const Color(0xFF141824),
            background: const Color(0xFF0A0E1A),
          ),
          scaffoldBackgroundColor: const Color(0xFF0A0E1A),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFF0A0E1A),
            elevation: 0,
          ),
        ),
        // Start at splash — it handles routing to login or dashboard
        home: const SplashScreen(),
        routes: {
          '/splash':    (context) => const SplashScreen(),
          '/login':     (context) => const LoginScreen(),
          '/dashboard': (context) => const VolunteerDashboard(),
          '/admin':     (context) => const AdminPanel(),
        },
      ),
    );
  }
}