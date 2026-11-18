import 'package:flutter/material.dart';
import '../services/token_storage.dart';
import 'login_screen.dart';
import 'my_orders_screen.dart';
import 'advisory_screen.dart';
import 'main_shell.dart';
import 'inbox_screen.dart';
import '../widgets/listings_view.dart';

class BuyerHomeScreen extends StatelessWidget {
  const BuyerHomeScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    await TokenStorage.clear();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

 @override
  Widget build(BuildContext context) {
    return MainShell(
      pages: [
        Scaffold(
          appBar: AppBar(
            title: const Text('On Sale'),
            actions: [
              IconButton(
                icon: const Icon(Icons.logout),
                tooltip: 'Logout',
                onPressed: () => _logout(context),
              ),
            ],
          ),
          body: const ListingsView(),
        ),
        const MyOrdersScreen(),
        const AdvisoryScreen(),
        const InboxScreen(),
      ],
      destinations: const [
        NavigationDestination(icon: Icon(Icons.storefront), label: 'On Sale'),
        NavigationDestination(icon: Icon(Icons.receipt_long), label: 'Orders'),
        NavigationDestination(icon: Icon(Icons.menu_book), label: 'Advice'),
        NavigationDestination(icon: Icon(Icons.chat), label: 'Messages'),
      ]
    );
  }
}


          
