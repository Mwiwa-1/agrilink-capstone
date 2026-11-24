
import 'package:flutter/material.dart';
import 'screens/login_screen.dart';
import 'screens/farmer_home_screen.dart';
import 'screens/buyer_home_screen.dart';
import 'screens/admin_home_screen.dart';
import 'screens/splash_screen.dart';
import 'services/token_storage.dart';
import 'services/api_service.dart';

void main() {
  runApp(const AgriLinkApp());
}

class AgriLinkApp extends StatelessWidget {
  const AgriLinkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AgriLink',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: const Color(0xFF2E7D32), // Deep Green
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D32)),
        useMaterial3: true,
      ),
      home: const AuthGate(),
    );
  }
}




class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final Future<Widget> _startScreen;

  @override
  void initState() {
    super.initState();
    _startScreen = _decide();
  }

 Future<Widget> _decide() async {
  final token = await TokenStorage.getToken();
  final role = await TokenStorage.getRole();

  if (token == null || token.isEmpty || role == null) {
    return const SplashScreen();
  }

  // Quick check: Ask the server if this token is still valid
  final me = await ApiService.getMe();
  if (me.containsKey('error')) {
    // The token is dead or server rejected it. Clear it and go to Splash.
    await TokenStorage.clear();
    return const SplashScreen();
  }

  if (role == 'farmer') return const FarmerHomeScreen();
  if (role == 'admin') return const AdminHomeScreen();
  return const BuyerHomeScreen();
}


  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Widget>(
      future: _startScreen,
      builder: (context, snapshot) {
        if (snapshot.hasData) return snapshot.data!;
        return const Scaffold(
          backgroundColor: Colors.white,
          body: Center(
            child: CircularProgressIndicator(color: Color(0xFF2E7D32)),
          ),
        );
      },
    );
  }
}
