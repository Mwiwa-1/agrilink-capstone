import 'package:flutter/material.dart';
import '../services/token_storage.dart';
import '../widgets/listings_view.dart';
import 'add_listing_screen.dart';
import 'login_screen.dart';
import 'received_orders_screen.dart';
import 'advisory_screen.dart';
import 'inbox_screen.dart';
import 'main_shell.dart';
import 'home_tab.dart';

class FarmerHomeScreen extends StatefulWidget {
  const FarmerHomeScreen({super.key});

  @override
  State<FarmerHomeScreen> createState() => _FarmerHomeScreenState();
}

class _FarmerHomeScreenState extends State<FarmerHomeScreen> {
  int _refresh = 0;

  Future<void> _logout() async {
    await TokenStorage.clear();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<void> _addListing() async {
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AddListingScreen()),
    );
    if (added == true) {
      setState(() => _refresh++);
    }
  }


  @override
  Widget build(BuildContext context) {
    return MainShell(
      pages: [
        HomeTab(role: 'farmer', onLogout: _logout),
        Scaffold(
          appBar: AppBar(
            title: const Text('My Listings'),
            actions: [
              IconButton(
                icon: const Icon(Icons.logout),
                tooltip: 'Logout',
                onPressed: _logout,
              ),
            ],
          ),
          body: ListingsView(key: ValueKey(_refresh), mine: true),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _addListing,
            icon: const Icon(Icons.add),
            label: const Text('Add Listing'),
          ),
        ),
        const ReceivedOrdersScreen(),
        const AdvisoryScreen(),
        const InboxScreen(),
      ],
      destinations: const [
        NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
        NavigationDestination(
            icon: Icon(Icons.inventory_2), label: 'My Listings'),
        NavigationDestination(icon: Icon(Icons.receipt_long), label: 'Orders'),
        NavigationDestination(icon: Icon(Icons.menu_book), label: 'Advice'),
        NavigationDestination(icon: Icon(Icons.chat), label: 'Messages'),
      ],
    );
  }
}
