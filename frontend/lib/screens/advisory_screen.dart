import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'advisory_detail_screen.dart';
import 'add_advisory_screen.dart';

class AdvisoryScreen extends StatefulWidget {
  const AdvisoryScreen({super.key});

  @override
  State<AdvisoryScreen> createState() => _AdvisoryScreenState();
}

class _AdvisoryScreenState extends State<AdvisoryScreen> {
  late Future<List<dynamic>> _future;
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _future = ApiService.getAdvisory();
    _checkAdmin();
  }

  Future<void> _checkAdmin() async {
    final me = await ApiService.getMe();
    if (mounted && me['role'] == 'admin') {
      setState(() => _isAdmin = true);
    }
  }

  void _reload() {
    setState(() {
      _future = ApiService.getAdvisory();
    });
  }

  Future<void> _delete(Map<String, dynamic> article) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete advice?'),
        content: const Text('This cannot be undone.'),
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

    final error = await ApiService.deleteAdvisory(article['id'] as int);
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Advice deleted')),
    );
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Advisory'),
        actions: [
          if (_isAdmin)
            IconButton(
              icon: const Icon(Icons.add),
              tooltip: 'Post new advice',
              onPressed: () async {
                final posted = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => const AddAdvisoryScreen()),
                );
                if (posted == true) _reload();
              },
            ),
        ],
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
          final articles = snapshot.data!;
          if (articles.isEmpty) {
            return const Center(child: Text('No advisory articles yet.'));
          }
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(12),
              itemCount: articles.length,
              itemBuilder: (context, i) {
                final a = articles[i] as Map<String, dynamic>;
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.menu_book),
                    title: Text(a['title'].toString()),
                    subtitle: Text(a['category'].toString()),
                    trailing: _isAdmin 
    ? Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.blue),
            onPressed: () async {
              final edited = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => AddAdvisoryScreen(article: a),
                ),
              );
              if (edited == true) _reload();
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            onPressed: () => _delete(a),
          ),
        ],
      )
    : const Icon(Icons.chevron_right),

                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AdvisoryDetailScreen(article: a),
                        ),
                      );
                    },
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
