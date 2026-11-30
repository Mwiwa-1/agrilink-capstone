import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import 'chat_screen.dart';

class ReceivedOrdersScreen extends StatefulWidget {
  const ReceivedOrdersScreen({super.key});

  @override
  State<ReceivedOrdersScreen> createState() => _ReceivedOrdersScreenState();
}

class _ReceivedOrdersScreenState extends State<ReceivedOrdersScreen> {
  late Future<List<List<dynamic>>> _future;
  bool _busy = false;

  /// Loads orders, listings and products, then the contact of
  /// each buyer who ordered (one call per buyer, no repeats).
  Future<List<List<dynamic>>> _load() async {
    final results = await Future.wait([
      ApiService.getReceivedOrders(),
      ApiService.getMyListings(),
      ApiService.getProducts(),
    ]);
    final listings = List<dynamic>.from(results[1]);
    final known = {for (final l in listings) l['id']};
    // Listings the farmer deleted are hidden from My Listings,
    // so fetch each missing one by its id.
    final missing = <int>{
      for (final o in results[0])
        if (!known.contains(o['listing_id'])) o['listing_id'] as int,
    };
    final extra = await Future.wait(missing.map(ApiService.getListing));
    for (final l in extra) {
      if (l['id'] != null) listings.add(l);
    }
    final buyerIds = <int>{
      for (final o in results[0]) o['buyer_id'] as int,
    };
    final buyers = await Future.wait(buyerIds.map(ApiService.getBuyer));
    return [results[0], listings, results[2], buyers];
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

    Future<void> _call(String phone) async {
    bool opened = false;
    try {
      opened = await launchUrl(Uri(scheme: 'tel', path: phone));
    } catch (_) {}
    if (!opened && mounted) _say("Can't open the phone app.");
  }
  Future<void> _answer(int orderId, bool accept) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(accept ? 'Accept order?' : 'Reject order?'),
        content: Text(accept
            ? 'The quantity will be taken off your listing.'
            : 'The buyer will see this order as rejected.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              accept ? 'Yes, accept' : 'Yes, reject',
              style: TextStyle(color: accept ? Colors.green : Colors.red),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _busy = true);
    final error = accept
        ? await ApiService.acceptOrder(orderId)
        : await ApiService.rejectOrder(orderId);
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      _say(error);
      return;
    }
    _say(accept ? 'Order accepted' : 'Order rejected');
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
      appBar: AppBar(title: const Text('Received Orders')),
      body: FutureBuilder<List<List<dynamic>>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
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
          // Only buyers that loaded fine have an 'id' (failures have 'error').
          final buyers = {
            for (final b in snapshot.data![3])
              if (b['id'] != null) b['id']: b,
          };

          if (orders.isEmpty) {
            return const Center(child: Text('No orders yet.'));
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
                final date = '${order['created_at'] ?? ''}';
                final shortDate =
                    date.length >= 10 ? date.substring(0, 10) : date;
                final total =
                    double.tryParse('${order['total_price']}') ?? 0;

                final buyer = buyers[order['buyer_id']];
                final buyerName = buyer?['full_name'];
                final buyerPhone = buyer?['phone'];
                final buyerDistrict = buyer?['district'];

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
                              backgroundColor: _statusColor(status),
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text('Quantity: ${order['quantity']} $unit'),
                        Text('Total: ${total.toStringAsFixed(2)}'),
                        Text('Ordered: $shortDate',
                            style: const TextStyle(color: Colors.grey)),
                        const Divider(height: 20),

                        // Buyer contact
                        if (buyer == null)
                          const Text('Buyer contact unavailable.',
                              style: TextStyle(color: Colors.grey))
                        else
                          Row(
                            children: [
                              const Icon(Icons.person,
                                  color: Color(0xFF2E7D32)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text('$buyerName',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold)),
                                    if (buyerDistrict != null)
                                      Text('$buyerDistrict'),
                                    Text('$buyerPhone'),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () => _call('$buyerPhone'),
                                icon: const Icon(Icons.call),
                                color: const Color(0xFF2E7D32),
                                tooltip: 'Call buyer',
                                
                              ),
                              IconButton(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ChatScreen(
                                        otherUserId: order['buyer_id'] as int,
                                        otherName: '$buyerName',
                                        listingId: order['listing_id'] as int,
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.chat),
                                color: const Color(0xFF2E7D32),
                                tooltip: 'Message buyer',
                              ),

                            ],
                          ),


                        if (status == 'pending')
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                OutlinedButton(
                                  onPressed: _busy
                                      ? null
                                      : () =>
                                          _answer(order['id'] as int, false),
                                  child: const Text('Reject',
                                      style: TextStyle(color: Colors.red)),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton(
                                  onPressed: _busy
                                      ? null
                                      : () =>
                                          _answer(order['id'] as int, true),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                        const Color(0xFF2E7D32),
                                    foregroundColor: Colors.white,
                                  ),
                                  child: const Text('Accept'),
                                ),
                              ],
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
