import 'package:flutter/material.dart';
import '../services/api_service.dart';

class ListingsView extends StatefulWidget {
  final bool mine;
  const ListingsView({super.key, this.mine = false});

  @override
  State<ListingsView> createState() => _ListingsViewState();
}

class _ListingsViewState extends State<ListingsView> {
  late Future<List<List<dynamic>>> _future;

  Future<List<List<dynamic>>> _load() => Future.wait([
        widget.mine ? ApiService.getMyListings() : ApiService.getListings(),
        ApiService.getProducts(),
      ]);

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

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<List<dynamic>>>(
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
                const Text("Can't reach the server."),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _reload,
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }
        final listings = snapshot.data![0];
        final products = {
          for (final p in snapshot.data![1]) p['id']: p,
        };
        if (listings.isEmpty) {
          return const Center(child: Text('No listings yet.'));
        }
        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: ListView.builder(
            itemCount: listings.length,
            itemBuilder: (context, i) {
              final item = listings[i];
              final product = products[item['product_id']];
              final name = product?['name'] ?? 'Product';
              final unit = product?['unit'] ?? '';
              return Card(
                margin: const EdgeInsets.all(8),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (item['image_url'] != null)
                      Image.network(
                        ApiService.imageUrl(item['image_url']),
                        height: 160,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox(
                          height: 60,
                          child: Center(child: Icon(Icons.broken_image)),
                        ),
                      ),
                    ListTile(
                      title: Text('$name'),
                      subtitle: Text(
                        '${item['location']}\n'
                        'Qty: ${item['quantity']} $unit  |  '
                        'Price: ${item['price_per_unit']} per $unit',
                      ),
                      isThreeLine: true,
                      trailing: item['is_urgent'] == true
                          ? const Icon(Icons.warning, color: Colors.orange)
                          : null,
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}
