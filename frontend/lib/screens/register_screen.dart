import 'package:flutter/material.dart';
import '../services/api_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _district = TextEditingController();

  String? _role;
  String? _type;
  bool _obscure = true;
  bool _saving = false;

  static const _farmerTypes = ['smallholder', 'urban', 'commercial'];
  static const _buyerTypes = ['trader', 'business', 'household'];

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _password.dispose();
    _district.dispose();
    super.dispose();
  }

  String _cap(String s) => s[0].toUpperCase() + s.substring(1);

  /// Turns the server's message into a friendlier one.
  String _friendly(String error) {
    if (error == 'Email already registered') {
      return 'This email is already registered. Try logging in instead.';
    }
    if (error == 'Phone already registered') {
      return 'This phone number is already in use. Use a different number.';
    }
    if (error == "Can't reach the server.") {
      return "Can't reach the server. Check your connection and try again.";
    }
    return 'Registration failed: $error';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final data = <String, dynamic>{
      'full_name': _name.text.trim(),
      'phone': _phone.text.trim(),
      'email': _email.text.trim(),
      'password': _password.text,
      'role': _role,
    };
    if (_role == 'farmer') {
      data['farmer_type'] = _type;
    } else {
      data['buyer_type'] = _type;
    }
    if (_district.text.trim().isNotEmpty) {
      data['district'] = _district.text.trim();
    }

    final messenger = ScaffoldMessenger.of(context);
    final error = await ApiService.register(data);
    if (!mounted) return;
    setState(() => _saving = false);

    if (error != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(_friendly(error)),
          backgroundColor: Colors.red.shade700,
        ),
      );
      return;
    }
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Registered successfully! Please log in.'),
        backgroundColor: Color(0xFF2E7D32),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final types = _role == 'farmer' ? _farmerTypes : _buyerTypes;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Register'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(
                  labelText: 'Full name',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().length < 2)
                    ? 'Enter at least 2 characters'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone',
                  prefixIcon: Icon(Icons.phone),
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().length < 9)
                    ? 'Enter at least 9 digits'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email),
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final e = (v ?? '').trim();
                  if (!e.contains('@') || !e.contains('.')) {
                    return 'Enter a valid email';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _password,
                obscureText: _obscure,
                decoration: InputDecoration(
                  labelText: 'Password (8+ characters)',
                  prefixIcon: const Icon(Icons.lock),
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: Icon(
                        _obscure ? Icons.visibility : Icons.visibility_off),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                validator: (v) => (v == null || v.length < 8)
                    ? 'Use at least 8 characters'
                    : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _role,
                decoration: const InputDecoration(
                  labelText: 'I am a',
                  prefixIcon: Icon(Icons.badge),
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'farmer', child: Text('Farmer')),
                  DropdownMenuItem(value: 'buyer', child: Text('Buyer')),
                ],
                onChanged: (v) => setState(() {
                  _role = v;
                  _type = null;
                }),
                validator: (v) => v == null ? 'Choose a role' : null,
              ),
              if (_role != null) ...[
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  key: ValueKey(_role),
                  value: _type,
                  decoration: InputDecoration(
                    labelText:
                        _role == 'farmer' ? 'Farmer type' : 'Buyer type',
                    prefixIcon: const Icon(Icons.category),
                    border: const OutlineInputBorder(),
                  ),
                  items: types
                      .map((t) =>
                          DropdownMenuItem(value: t, child: Text(_cap(t))))
                      .toList(),
                  onChanged: (v) => setState(() => _type = v),
                  validator: (v) => v == null ? 'Choose a type' : null,
                ),
              ],
              const SizedBox(height: 16),
              TextFormField(
                controller: _district,
                decoration: const InputDecoration(
                  labelText: 'District (optional)',
                  prefixIcon: Icon(Icons.location_on),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _saving ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E7D32),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Create Account',
                        style: TextStyle(fontSize: 18)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
