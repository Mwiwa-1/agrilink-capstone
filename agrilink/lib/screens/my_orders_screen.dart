import 'package:flutter/material.dart';
import '../services/api_service.dart';

class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  late Future<List<List<dynamic>>> _future;

  Future<List<List<dynamic>>> _load() async {
    final results = await Future.wait([
      ApiService.getMyOrders(),
      ApiService.getListings(),
      ApiService.getProducts(),
    ]);
    final listings = List<dynamic>.from(results[1]);
    final known = {for (final l in listings) l['id']};
    // Sold-out or removed listings are not in the list above,
    // so fetch each missing one by its id.
    final missing = <int>{
      for (final o in results[0])
        if (!known.contains(o['listing_id'])) o['listing_id'] as int,
    };
    final extra = await Future.wait(missing.map(ApiService.getListing));
    for (final l in extra) {
      if (l['id'] != null) listings.add(l);
    }
    return [results[0], listings, results[2]];
  }

      

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  void _say(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _cancel(int orderId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel order?'),
        content: const Text('Do you want to cancel this order?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Yes, cancel',
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final error = await ApiService.cancelOrder(orderId);
    if (!mounted) return;
    if (error != null) {
      _say(error);
      return;
    }
    _say('Order cancelled');
    _reload();
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'accepted':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'cancelled':
        return Colors.grey;
      default:
        return Colors.orange; // pending
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Orders')),
      body: FutureBuilder<List<List<dynamic>>>(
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

          final orders = List<dynamic>.from(snapshot.data![0]);
          orders.sort((a, b) => (b['id'] as int).compareTo(a['id'] as int));
          final listings = {
            for (final l in snapshot.data![1]) l['id']: l,
          };
          final products = {
            for (final p in snapshot.data![2]) p['id']: p,
          };

          if (orders.isEmpty) {
            return const Center(child: Text('You have not ordered yet.'));
          }

          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.builder(
              itemCount: orders.length,
              itemBuilder: (context, i) {
                final order = orders[i] as Map<String, dynamic>;
                final listing = listings[order['listing_id']];
                final product = listing == null
                    ? null
                    : products[listing['product_id']];
                final name =
                    product?['name'] ?? 'Listing #${order['listing_id']}';
                final unit = product?['unit'] ?? '';
                final status = '${order['status']}';
                final color = _statusColor(status);
                final date = '${order['created_at'] ?? ''}';
                final shortDate =
                    date.length >= 10 ? date.substring(0, 10) : date;
                final total =
                    double.tryParse('${order['total_price']}') ?? 0;

                return Card(
                  margin: const EdgeInsets.all(8),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '$name',
                                style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                            Chip(
                              label: Text(
                                status.toUpperCase(),
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 12),
                              ),
                              backgroundColor: color,
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text('Quantity: ${order['quantity']} $unit'),
                        Text('Total: ${total.toStringAsFixed(2)}'),
                        Text('Ordered: $shortDate',
                            style: const TextStyle(color: Colors.grey)),
                        if (status == 'pending')
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () => _cancel(order['id'] as int),
                              child: const Text('Cancel order',
                                  style: TextStyle(color: Colors.red)),
                            ),
                          ),
                      ],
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
