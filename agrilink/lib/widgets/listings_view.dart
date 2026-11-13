import 'package:flutter/material.dart';
import '../screens/add_listing_screen.dart';
import '../screens/listing_detail_screen.dart';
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

  void _say(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _edit(Map<String, dynamic> item) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddListingScreen(listing: item),
      ),
    );
    if (saved == true) _reload();
  }

  Future<void> _openDetail(
      Map<String, dynamic> item, String name, String unit) async {
    final ordered = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ListingDetailScreen(
          listing: item,
          productName: name,
          unit: unit,
        ),
      ),
    );
    if (ordered == true) _reload();
  }

  Future<void> _delete(Map<String, dynamic> item, String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete listing?'),
        content: Text('Delete your $name listing? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final error = await ApiService.deleteListing(item['id'] as int);
    if (!mounted) return;
    if (error != null) {
      _say(error);
      return;
    }
    _say('Listing deleted');
    _reload();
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
              final item = listings[i] as Map<String, dynamic>;
              final product = products[item['product_id']];
              final name = product?['name'] ?? 'Product';
              final unit = product?['unit'] ?? '';
              final urgent = item['is_urgent'] == true;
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
                      onTap: widget.mine
                          ? () => _edit(item)
                          : () => _openDetail(
                              item, name.toString(), unit.toString()),
                      trailing: widget.mine
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (urgent)
                                  const Icon(Icons.warning,
                                      color: Colors.orange),
                                IconButton(
                                  icon: const Icon(Icons.delete,
                                      color: Colors.red),
                                  onPressed: () =>
                                      _delete(item, name.toString()),
                                ),
                              ],
                            )
                          : (urgent
                              ? const Icon(Icons.warning,
                                  color: Colors.orange)
                              : null),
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
