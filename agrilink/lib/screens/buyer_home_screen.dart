import 'package:flutter/material.dart';
import '../services/token_storage.dart';
import '../services/api_service.dart';
import 'login_screen.dart';
import 'my_orders_screen.dart';
import 'advisory_screen.dart';
import 'main_shell.dart';
import 'home_tab.dart';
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

  Future<void> _showNotifications(BuildContext context) async {
    // Show a loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    // Fetch orders from backend
    final orders = await ApiService.getMyOrders();
    
    // Close the loading dialog
    if (!context.mounted) return;
    Navigator.pop(context);

    // Filter for orders that have been accepted or rejected
    final updates = orders.where((o) => 
      o['status'] == 'accepted' || o['status'] == 'rejected'
    ).toList();

    // Show the bottom sheet with notifications
    if (!context.mounted) return;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        if (updates.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(32.0),
            child: Center(
              child: Text(
                'No new notifications.',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: updates.length,
          itemBuilder: (context, i) {
            final order = updates[i];
            final isAccepted = order['status'] == 'accepted';
            return ListTile(
              leading: Icon(
                isAccepted ? Icons.check_circle : Icons.cancel,
                color: isAccepted ? Colors.green : Colors.red,
                size: 32,
              ),
              title: Text(
                isAccepted ? 'Order Accepted!' : 'Order Rejected',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                'Your order #${order['id']} for Qty ${order['quantity']} was ${order['status']}.',
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return MainShell(
      pages: [
        HomeTab(role: 'buyer', onLogout: () => _logout(context)),
        Scaffold(
          appBar: AppBar(
            title: const Text('On Sale'),
            actions: [
              IconButton(
                icon: const Icon(Icons.notifications),
                tooltip: 'Notifications',
                onPressed: () => _showNotifications(context),
              ),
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
        NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
        NavigationDestination(icon: Icon(Icons.storefront), label: 'On Sale'),
        NavigationDestination(icon: Icon(Icons.receipt_long), label: 'Orders'),
        NavigationDestination(icon: Icon(Icons.menu_book), label: 'Advice'),
        NavigationDestination(icon: Icon(Icons.chat), label: 'Messages'),
      ],
    );
  }
}
