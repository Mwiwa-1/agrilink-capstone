import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'chat_screen.dart';

class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  late Future<List<dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = ApiService.getInbox();
  }

  void _reload() {
    setState(() {
      _future = ApiService.getInbox();
    });
  }

  /// The inbox comes newest first, so the first message seen
  /// from each sender is their latest one.
  List<Map<String, dynamic>> _latestPerSender(List<dynamic> messages) {
    final latest = <int, Map<String, dynamic>>{};
    for (final m in messages) {
      final msg = m as Map<String, dynamic>;
      latest.putIfAbsent(msg['sender_id'] as int, () => msg);
    }
    return latest.values.toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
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
          final chats = _latestPerSender(snapshot.data!);
          if (chats.isEmpty) {
            return const Center(child: Text('No messages yet.'));
          }
          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              await _future;
            },
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(8),
              itemCount: chats.length,
              itemBuilder: (context, i) {
                final m = chats[i];
                final senderId = m['sender_id'] as int;
                final name = 'User #$senderId';
                final created = (m['created_at'] ?? '').toString();
                final date =
                    created.length >= 10 ? created.substring(0, 10) : created;
                return Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFC8E6C9),
                      child: Icon(Icons.person, color: Color(0xFF2E7D32)),
                    ),
                    title: Text(name),
                    subtitle: Text(
                      m['body'].toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Text(
                      date,
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatScreen(
                            otherUserId: senderId,
                            otherName: name,
                          ),
                        ),
                      );
                      if (!mounted) return;
                      _reload();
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
