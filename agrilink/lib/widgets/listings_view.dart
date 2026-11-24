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
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<List<dynamic>>> _load() => Future.wait([
        widget.mine ? ApiService.getMyListings() : ApiService.getListings(),
        ApiService.getProducts(),
      ]);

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

        final allListings = snapshot.data![0];
        final products = {
          for (final p in snapshot.data![1]) p['id']: p,
        };

        // Filter based on search
        final listings = allListings.where((l) {
          if (_searchQuery.isEmpty) return true;
          final item = l as Map<String, dynamic>;
          final product = products[item['product_id']];
          final name = (product?['name'] ?? '').toString().toLowerCase();
          final location = (item['location'] ?? '').toString().toLowerCase();
          return name.contains(_searchQuery) || location.contains(_searchQuery);
        }).toList();

        return Column(
          children: [
            // THE SEARCH BAR
            if (!widget.mine) // Only show search on the buyer side
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) {
                    setState(() {
                      _searchQuery = val.trim().toLowerCase();
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Search by crop or location...',
                    prefixIcon: const Icon(Icons.search, color: Color(0xFF2E7D32)),
                    filled: true,
                    fillColor: Colors.grey[100],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  ),
                ),
              ),
            
            Expanded(
              child: listings.isEmpty
                  ? const Center(child: Text('No listings found.'))
                  : RefreshIndicator(
                      onRefresh: () async => _reload(),
                      child: ListView.builder(
                        itemCount: listings.length,
                        itemBuilder: (context, i) {
                          final item = listings[i] as Map<String, dynamic>;
                          final product = products[item['product_id']];
                          final name = product?['name'] ?? 'Product';
                          final unit = product?['unit'] ?? '';
                          final urgent = item['is_urgent'] == true;

                          return Container(
                            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: widget.mine
                                  ? () => _edit(item)
                                  : () => _openDetail(
                                      item, name.toString(), unit.toString()),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (item['image_url'] != null)
                                    Image.network(
                                      ApiService.imageUrl(item['image_url']),
                                      height: 180,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(
                                        height: 180,
                                        color: Colors.grey[200],
                                        child: const Center(
                                            child: Icon(Icons.broken_image, size: 40, color: Colors.grey)),
                                      ),
                                    ),
                                  Padding(
                                    padding: const EdgeInsets.all(16.0),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                '$name',
                                                style: const TextStyle(
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.bold,
                                                  color: Color(0xFF2E7D32),
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            if (urgent)
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                    horizontal: 8, vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: Colors.orange.shade100,
                                                  borderRadius: BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  'URGENT',
                                                  style: TextStyle(
                                                    color: Colors.orange.shade900,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            const Icon(Icons.location_on,
                                                size: 16, color: Colors.grey),
                                            const SizedBox(width: 4),
                                            Text(
                                              '${item['location']}',
                                              style: const TextStyle(
                                                  color: Colors.grey, fontSize: 14),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                  horizontal: 12, vertical: 6),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFE8F5E9),
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                '${item['price_per_unit']} per $unit',
                                                style: const TextStyle(
                                                  color: Color(0xFF2E7D32),
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              'Qty: ${item['quantity']} $unit',
                                              style: const TextStyle(
                                                color: Colors.black87,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (widget.mine)
                                    Padding(
                                      padding: const EdgeInsets.only(right: 8.0, bottom: 8.0),
                                      child: Align(
                                        alignment: Alignment.centerRight,
                                        child: IconButton(
                                          icon: const Icon(Icons.delete, color: Colors.red),
                                          tooltip: 'Delete Listing',
                                          onPressed: () => _delete(item, name.toString()),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}
