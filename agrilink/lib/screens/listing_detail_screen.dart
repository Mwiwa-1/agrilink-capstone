import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import 'chat_screen.dart';

class ListingDetailScreen extends StatefulWidget {
  final Map<String, dynamic> listing;
  final String productName;
  final String unit;

  const ListingDetailScreen({
    super.key,
    required this.listing,
    required this.productName,
    required this.unit,
  });

  @override
  State<ListingDetailScreen> createState() => _ListingDetailScreenState();
}

class _ListingDetailScreenState extends State<ListingDetailScreen> {
  final _qtyController = TextEditingController();
  late Future<Map<String, dynamic>> _farmerFuture;
  bool _busy = false;
  String? _error;

  double get _available =>
      double.tryParse('${widget.listing['quantity']}') ?? 0;
  double get _minOrder =>
      double.tryParse('${widget.listing['min_order_qty']}') ?? 0;
  double get _price =>
      double.tryParse('${widget.listing['price_per_unit']}') ?? 0;

  double? get _enteredQty => double.tryParse(_qtyController.text.trim());

  @override
  void initState() {
    super.initState();
    _farmerFuture = _loadFarmer();
  }

  Future<Map<String, dynamic>> _loadFarmer() =>
      ApiService.getFarmer(widget.listing['farmer_id'] as int);

  void _retryFarmer() {
    setState(() {
      _farmerFuture = _loadFarmer();
    });
  }

  @override
  void dispose() {
    _qtyController.dispose();
    super.dispose();
  }

  String? _validate() {
    final q = _enteredQty;
    if (q == null || q <= 0) return 'Enter a quantity above 0.';
    if (q < _minOrder) {
      return 'Minimum order is $_minOrder ${widget.unit}.';
    }
    if (q > _available) {
      return 'Only $_available ${widget.unit} available.';
    }
    return null;
  }

  Future<void> _placeOrder() async {
    final problem = _validate();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _error = null;
      _busy = true;
    });

    final result = await ApiService.placeOrder(
      widget.listing['id'] as int,
      _enteredQty!,
    );
    if (!mounted) return;

    if (result['error'] != null) {
      setState(() {
        _busy = false;
        _error = result['error'].toString();
      });
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Order placed. Waiting for the farmer.')),
    );
    Navigator.pop(context, true);
  }

  Future<void> _call(String phone) async {
    bool opened = false;
    try {
      opened = await launchUrl(Uri(scheme: 'tel', path: phone));
    } catch (_) {}
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open the phone app. Number: $phone')),
      );
    }
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: const TextStyle(color: Colors.grey)),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget _sellerCard() {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: FutureBuilder<Map<String, dynamic>>(
          future: _farmerFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 48,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final data = snapshot.data;
            if (snapshot.hasError || data == null || data['error'] != null) {
              return Row(
                children: [
                  const Expanded(
                    child: Text("Couldn't load the seller's contact."),
                  ),
                  TextButton(
                    onPressed: _retryFarmer,
                    child: const Text('Retry'),
                  ),
                ],
              );
            }
            final name = '${data['full_name'] ?? ''}';
            final phone = '${data['phone'] ?? ''}';
            final district = '${data['district'] ?? ''}';
            return Row(
              children: [
                const Icon(Icons.person, size: 36, color: Color(0xFF2E7D32)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Seller',
                          style: TextStyle(color: Colors.grey, fontSize: 12)),
                      Text(name,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                      if (district.isNotEmpty) Text(district),
                      Text(phone),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: phone.isEmpty ? null : () => _call(phone),
                  icon: const Icon(Icons.call),
                  label: const Text('Call'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.listing;
    final entered = _enteredQty;
    final total = (entered != null && entered > 0) ? entered * _price : null;
    final description = item['description']?.toString() ?? '';

    return Scaffold(
      appBar: AppBar(title: Text(widget.productName)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (item['image_url'] != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  ApiService.imageUrl(item['image_url']),
                  height: 200,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox(
                    height: 80,
                    child: Center(child: Icon(Icons.broken_image)),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            _row('Price', '$_price per ${widget.unit}'),
            _row('Available', '$_available ${widget.unit}'),
            _row('Minimum order', '$_minOrder ${widget.unit}'),
            _row('Location', '${item['location'] ?? ''}'),
            if (item['harvest_date'] != null)
              _row('Harvest date', '${item['harvest_date']}'),
            if (item['best_before'] != null)
              _row('Best before', '${item['best_before']}'),
            if (item['is_urgent'] == true)
              _row('Urgent', 'Seller wants to sell quickly'),
            if (description.isNotEmpty) _row('About', description),
            const SizedBox(height: 16),
            _sellerCard(),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatScreen(
                      otherUserId: widget.listing['farmer_id'] as int,
                      otherName: 'Seller',
                      listingId: widget.listing['id'] as int,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.chat),
              label: const Text('Message seller'),
            ),

            const SizedBox(height: 24),
            TextField(
              controller: _qtyController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(
                labelText: 'Quantity (${widget.unit})',
                border: const OutlineInputBorder(),
                errorText: _error,
              ),
            ),
            const SizedBox(height: 12),
            if (total != null)
              Text(
                'Total: ${total.toStringAsFixed(2)}',
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold),
              ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _busy ? null : _placeOrder,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E7D32),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _busy
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Place Order',
                      style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
      ),
    );
  }
}
