import 'package:flutter/material.dart';
import '../services/api_service.dart';

class AdminProductsScreen extends StatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  State<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

class _AdminProductsScreenState extends State<AdminProductsScreen> {
  static const _categories = [
    'cereal',
    'legume',
    'vegetable',
    'fruit',
    'livestock',
    'apiculture',
    'rabbits',
    'fisheries',
    'farm_inputs',
  ];
  static const _units = ['kg', 'bunch', 'litre', 'tray', 'bag', 'piece', 'jar'];

  late Future<List<dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = ApiService.getProducts();
  }

  void _reload() {
    setState(() {
      _future = ApiService.getProducts();
    });
  }

  void _say(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  /// One form for Add (product is null) and Edit.
  Future<void> _openForm([Map<String, dynamic>? product]) async {
    final nameCtrl =
        TextEditingController(text: product?['name']?.toString() ?? '');
    String category = product?['category']?.toString() ?? _categories.first;
    String unit = product?['unit']?.toString() ?? _units.first;
    String? error;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(product == null ? 'Add product' : 'Edit product'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Name',
                    errorText: error,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    for (final c in _categories)
                      DropdownMenuItem(value: c, child: Text(c)),
                  ],
                  onChanged: (v) => setLocal(() => category = v ?? category),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: unit,
                  decoration: const InputDecoration(labelText: 'Unit'),
                  items: [
                    for (final u in _units)
                      DropdownMenuItem(value: u, child: Text(u)),
                  ],
                  onChanged: (v) => setLocal(() => unit = v ?? unit),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                final name = nameCtrl.text.trim();
                if (name.length < 2) {
                  setLocal(() => error = 'Name needs at least 2 characters.');
                  return;
                }
                final err = product == null
                    ? await ApiService.createProduct(name, category, unit)
                    : await ApiService.updateProduct(
                        product['id'] as int, name, category, unit);
                if (err != null) {
                  setLocal(() => error = err);
                  return;
                }
                if (ctx.mounted) Navigator.pop(ctx, true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      _say(product == null ? 'Product added' : 'Product updated');
      _reload();
    }
  }

  Future<void> _delete(Map<String, dynamic> product) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete product?'),
        content: Text('Delete ${product['name']}? This cannot be undone.'),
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
    if (ok != true) return;
    final err = await ApiService.deleteProduct(product['id'] as int);
    if (!mounted) return;
    if (err != null) {
      _say(err);
      return;
    }
    _say('Product deleted');
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Products')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add product'),
      ),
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
          final products = List<dynamic>.from(snapshot.data!);
          products.sort((a, b) {
            final c = '${a['category']}'.compareTo('${b['category']}');
            return c != 0 ? c : '${a['name']}'.compareTo('${b['name']}');
          });
          if (products.isEmpty) {
            return const Center(child: Text('No products yet.'));
          }
          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              await _future;
            },
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
              itemCount: products.length,
              itemBuilder: (context, i) {
                final p = products[i] as Map<String, dynamic>;
                return Card(
                  child: ListTile(
                    title: Text(p['name'].toString()),
                    subtitle: Text('${p['category']}  |  ${p['unit']}'),
                    onTap: () => _openForm(p),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete),
                      color: Colors.red,
                      tooltip: 'Delete',
                      onPressed: () => _delete(p),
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
