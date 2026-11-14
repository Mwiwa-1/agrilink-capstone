import 'package:flutter/material.dart';
import '../services/api_service.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  late Future<List<dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = ApiService.getAllUsers();
  }

  void _reload() {
    setState(() {
      _future = ApiService.getAllUsers();
    });
  }

  Future<void> _toggle(Map<String, dynamic> user, bool active) async {
    final error = await ApiService.setUserActive(user['id'] as int, active);
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Users')),
      body: FutureBuilder<List<dynamic>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      ApiService.friendlyError(snapshot.error!),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _reload,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }
          final users = snapshot.data!;
          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              await _future;
            },
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(8),
              itemCount: users.length,
              itemBuilder: (context, i) {
                final u = users[i] as Map<String, dynamic>;
                final isAdmin = u['role'] == 'admin';
                final active = u['is_active'] != false;
                return Card(
                  child: ListTile(
                    leading: Icon(
                      isAdmin ? Icons.admin_panel_settings : Icons.person,
                      color: const Color(0xFF2E7D32),
                    ),
                    title: Text(u['full_name'].toString()),
                    subtitle: Text(
                      '${u['role']}  |  ${u['phone']}\n${u['email']}',
                    ),
                    isThreeLine: true,
                    trailing: isAdmin
                        ? null
                        : Switch(
                            value: active,
                            activeColor: const Color(0xFF2E7D32),
                            onChanged: (v) => _toggle(u, v),
                          ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
