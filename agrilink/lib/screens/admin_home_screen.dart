import 'package:flutter/material.dart';
import '../services/token_storage.dart';
import 'add_advisory_screen.dart';
import 'admin_users_screen.dart';
import 'admin_products_screen.dart';
import 'advisory_screen.dart';
import 'inbox_screen.dart';
import 'login_screen.dart';

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    await TokenStorage.clear();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Widget _tile(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    Widget screen,
  ) {
    return Card(
      child: ListTile(
        leading: Icon(icon, size: 32, color: const Color(0xFF2E7D32)),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => screen),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () => _logout(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _tile(context, Icons.people, 'Users',
              'View users, suspend or activate', const AdminUsersScreen()),
              _tile(context, Icons.category, 'Products',
                  'Add, edit or delete product types',const AdminProductsScreen()),
              
          _tile(context, Icons.edit_note, 'Post advice',
              'Write a new advisory article', const AddAdvisoryScreen()),
          _tile(context, Icons.menu_book, 'Advisory articles',
              'Read the published advice', const AdvisoryScreen()),
          _tile(context, Icons.chat, 'Messages',
              'Questions from farmers and buyers', const InboxScreen()),
        ],
      ),
    );
  }
}
