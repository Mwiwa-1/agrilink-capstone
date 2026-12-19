import 'package:flutter/material.dart';
import '../services/api_service.dart';

/// The Home tab: a greeting and a few numbers.
/// role is 'buyer' or 'farmer'.
class HomeTab extends StatefulWidget {
  final String role;
  final VoidCallback onLogout;
  const HomeTab({super.key, required this.role, required this.onLogout});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<Map<String, dynamic>> _load() async {
    final me = await ApiService.getMe();
    if (me.containsKey('error')) throw ApiError(me['error'].toString());
    final isFarmer = widget.role == 'farmer';
    final orders = isFarmer
        ? await ApiService.getReceivedOrders()
        : await ApiService.getMyOrders();
    final listings =
        isFarmer ? await ApiService.getMyListings() : <dynamic>[];
    int count(String s) => orders.where((o) => o['status'] == s).length;
    return {
      'name': me['full_name'],
      'pending': count('pending'),
      'accepted': count('accepted'),
      'listings': listings.where((l) => l['status'] == 'available').length,
    };
  }

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  Widget _stat(IconData icon, String label, int value) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          child: Column(
            children: [
              Icon(icon, color: const Color(0xFF2E7D32)),
              const SizedBox(height: 8),
              Text(
                '$value',
                style: const TextStyle(
                    fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isFarmer = widget.role == 'farmer';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: widget.onLogout,
          ),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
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
          final d = snapshot.data!;
          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              await _future;
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  color: const Color(0xFFC8E6C9),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hello, ${d['name']}',
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        Text(isFarmer
                            ? 'Manage your produce and orders.'
                            : 'Find fresh produce from farmers.'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (isFarmer)
                      _stat(Icons.inventory_2, 'Active listings',
                          d['listings'] as int),
                    _stat(Icons.hourglass_top, 'Pending orders',
                        d['pending'] as int),
                    _stat(Icons.check_circle, 'Accepted orders',
                        d['accepted'] as int),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
