import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';

class AddListingScreen extends StatefulWidget {
  /// Pass an existing listing to edit it. Leave null to add a new one.
  final Map<String, dynamic>? listing;

  const AddListingScreen({super.key, this.listing});

  @override
  State<AddListingScreen> createState() => _AddListingScreenState();
}

class _AddListingScreenState extends State<AddListingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _quantity = TextEditingController();
  final _price = TextEditingController();
  final _minOrder = TextEditingController();
  final _location = TextEditingController();
  final _description = TextEditingController();

  late Future<List<dynamic>> _productsFuture;
  int? _productId;
  DateTime? _harvestDate;
  DateTime? _bestBefore;
  XFile? _photo;
  bool _urgent = false;
  bool _saving = false;

  bool get _isEdit => widget.listing != null;

  String _numText(dynamic v) {
    if (v == null) return '';
    if (v is num && v == v.roundToDouble()) return v.toInt().toString();
    return v.toString();
  }

  @override
  void initState() {
    super.initState();
    _productsFuture = ApiService.getProducts();

    final l = widget.listing;
    if (l != null) {
      _productId = l['product_id'] as int?;
      _quantity.text = _numText(l['quantity']);
      _price.text = _numText(l['price_per_unit']);
      _minOrder.text = _numText(l['min_order_qty']);
      _location.text = (l['location'] ?? '').toString();
      _description.text = (l['description'] ?? '').toString();
      _urgent = l['is_urgent'] == true;
      if (l['harvest_date'] != null) {
        _harvestDate = DateTime.tryParse(l['harvest_date'].toString());
      }
      if (l['best_before'] != null) {
        _bestBefore = DateTime.tryParse(l['best_before'].toString());
      }
    }
  }

  @override
  void dispose() {
    _quantity.dispose();
    _price.dispose();
    _minOrder.dispose();
    _location.dispose();
    _description.dispose();
    super.dispose();
  }

  String _fmt(DateTime d) => d.toIso8601String().split('T').first;

  Future<void> _pickDate(bool harvest) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: (harvest ? _harvestDate : _bestBefore) ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
    );
    if (picked == null) return;
    setState(() {
      if (harvest) {
        _harvestDate = picked;
      } else {
        _bestBefore = picked;
      }
    });
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 80,
    );
    if (picked != null) {
      setState(() => _photo = picked);
    }
  }

  String? _positive(String? v) {
    final n = double.tryParse(v ?? '');
    if (n == null || n <= 0) return 'Enter a number above 0';
    return null;
  }

  String? _minOrderCheck(String? v) {
    final basic = _positive(v);
    if (basic != null) return basic;
    final qty = double.tryParse(_quantity.text);
    if (qty != null && double.parse(v!) > qty) {
      return 'Cannot be more than quantity';
    }
    return null;
  }

  void _say(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final data = <String, dynamic>{
      'product_id': _productId,
      'quantity': double.parse(_quantity.text),
      'price_per_unit': double.parse(_price.text),
      'min_order_qty': double.parse(_minOrder.text),
      'location': _location.text.trim(),
      'is_urgent': _urgent,
    };
    if (_description.text.trim().isNotEmpty) {
      data['description'] = _description.text.trim();
    }
    if (_harvestDate != null) data['harvest_date'] = _fmt(_harvestDate!);
    if (_bestBefore != null) data['best_before'] = _fmt(_bestBefore!);

    int listingId;
    if (_isEdit) {
      listingId = widget.listing!['id'] as int;
      final error = await ApiService.updateListing(listingId, data);
      if (!mounted) return;
      if (error != null) {
        setState(() => _saving = false);
        _say(error);
        return;
      }
    } else {
      final result = await ApiService.createListing(data);
      if (!mounted) return;
      if (result.containsKey('error')) {
        setState(() => _saving = false);
        _say(result['error'] as String);
        return;
      }
      listingId = result['id'] as int? ?? -1;
    }

    String? photoError;

    if (listingId == -1) {
      setState(() => _saving = false);
      _say('Could not create listing. Please try again.');
      return;
    }

    if (_photo != null) {
      photoError = await ApiService.uploadListingImage(
        listingId,
        _photo!.path,
      );
      if (!mounted) return;
    }

    setState(() => _saving = false);
    if (photoError != null) {
      _say('Listing saved, but the photo failed: $photoError');
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Listing' : 'Add Listing')),
      body: FutureBuilder<List<dynamic>>(
        future: _productsFuture,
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
                    onPressed: () => setState(() {
                      _productsFuture = ApiService.getProducts();
                    }),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }
          final products = snapshot.data ?? [];
          if (products.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('No products in the catalogue yet. '
                    'Run seed.py in the backend folder.'),
              ),
            );
          }
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                DropdownButtonFormField<int>(
                  value: _productId,
                  decoration: const InputDecoration(labelText: 'Product'),
                  items: products
                      .map((p) => DropdownMenuItem<int>(
                            value: p['id'] as int,
                            child: Text('${p['name']} (${p['unit']})'),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _productId = v),
                  validator: (v) => v == null ? 'Choose a product' : null,
                ),
                TextFormField(
                  controller: _quantity,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Quantity'),
                  validator: _positive,
                ),
                TextFormField(
                  controller: _price,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration:
                      const InputDecoration(labelText: 'Price per unit'),
                  validator: _positive,
                ),
                TextFormField(
                  controller: _minOrder,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration:
                      const InputDecoration(labelText: 'Minimum order'),
                  validator: _minOrderCheck,
                ),
                TextFormField(
                  controller: _location,
                  decoration: const InputDecoration(labelText: 'Location'),
                  validator: (v) => (v == null || v.trim().length < 2)
                      ? 'Enter at least 2 characters'
                      : null,
                ),
                TextFormField(
                  controller: _description,
                  maxLines: 3,
                  decoration: const InputDecoration(
                      labelText: 'Description (optional)'),
                ),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_harvestDate == null
                      ? 'Harvest date (optional)'
                      : 'Harvest: ${_fmt(_harvestDate!)}'),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () => _pickDate(true),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_bestBefore == null
                      ? 'Best before (optional)'
                      : 'Best before: ${_fmt(_bestBefore!)}'),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () => _pickDate(false),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Urgent sale'),
                  value: _urgent,
                  onChanged: (v) => setState(() => _urgent = v),
                ),
                const SizedBox(height: 8),
                Text(_isEdit
                    ? 'New photo (optional, replaces the old one)'
                    : 'Photo (optional)'),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickPhoto(ImageSource.camera),
                        icon: const Icon(Icons.photo_camera),
                        label: const Text('Camera'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickPhoto(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library),
                        label: const Text('Gallery'),
                      ),
                    ),
                  ],
                ),
                if (_photo != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(
                      File(_photo!.path),
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => setState(() => _photo = null),
                    icon: const Icon(Icons.close),
                    label: const Text('Remove photo'),
                  ),
                ],
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _saving ? null : _submit,
                  child: _saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_isEdit ? 'Save Changes' : 'Save Listing'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
