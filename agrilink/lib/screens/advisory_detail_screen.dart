import 'package:flutter/material.dart';
import 'chat_screen.dart';

class AdvisoryDetailScreen extends StatelessWidget {
  final Map<String, dynamic> article;
  const AdvisoryDetailScreen({super.key, required this.article});

  @override
  Widget build(BuildContext context) {
    final created = (article['created_at'] ?? '').toString();
    final date = created.length >= 10 ? created.substring(0, 10) : created;
    return Scaffold(
      appBar: AppBar(title: const Text('Advisory')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              article['title'].toString(),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Chip(label: Text(article['category'].toString())),
                const SizedBox(width: 8),
                Text(date),
              ],
            ),
            const Divider(height: 24),
            Text(
              article['body'].toString(),
              style: const TextStyle(fontSize: 16, height: 1.5),
            ),
              const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatScreen(
                      otherUserId: article['author_id'] as int,
                      otherName: 'Extension officer',
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.chat),
              label: const Text('Ask the extension officer'),
            

            ),
          ],
        ),
      ),
    );
  }
}
