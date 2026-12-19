import 'package:flutter/material.dart';
import '../services/api_service.dart';

class AddAdvisoryScreen extends StatefulWidget {
  /// Pass an existing article to edit it. Leave null to add a new one.
  final Map<String, dynamic>? article;

  const AddAdvisoryScreen({super.key, this.article});

  @override
  State<AddAdvisoryScreen> createState() => _AddAdvisoryScreenState();
}

class _AddAdvisoryScreenState extends State<AddAdvisoryScreen> {
  static const _categories = [
    'cereal', 'legume', 'vegetable', 'fruit', 'livestock',
    'apiculture', 'rabbits', 'fisheries', 'farm_inputs',
  ];

  final _title = TextEditingController();
  final _body = TextEditingController();
  String _category = 'vegetable';
  bool _busy = false;
  String? _error;

  bool get _isEdit => widget.article != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _title.text = widget.article!['title'] ?? '';
      _body.text = widget.article!['body'] ?? '';
      _category = widget.article!['category'] ?? 'vegetable';
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    final title = _title.text.trim();
    final body = _body.text.trim();
    
    if (title.length < 3) {
      setState(() => _error = 'The title needs at least 3 characters.');
      return;
    }
    if (body.length < 10) {
      setState(() => _error = 'The advice needs at least 10 characters.');
      return;
    }
    
    setState(() {
      _busy = true;
      _error = null;
    });

    String? error;
    if (_isEdit) {
      error = await ApiService.updateAdvisory(
        widget.article!['id'] as int, title, _category, body);
    } else {
      error = await ApiService.createAdvisory(title, _category, body);
    }

    if (!mounted) return;
    if (error != null) {
      setState(() {
        _busy = false;
        _error = error;
      });
      return;
    }
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(_isEdit ? 'Advice updated.' : 'Advice posted.')),
    );
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit advice' : 'Post advice')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _title,
              maxLength: 150,
              decoration: const InputDecoration(
                labelText: 'Title',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _category,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final c in _categories)
                  DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: (v) => setState(() => _category = v ?? _category),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _body,
              minLines: 6,
              maxLines: 12,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Advice',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  _error!,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _busy ? null : _post,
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
                  : Text(_isEdit ? 'Save Changes' : 'Post', 
                         style: const TextStyle(fontSize: 18)),
            ),
          ],
        ),
      ),
    );
  }
}
