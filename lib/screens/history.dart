import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../services/fb.dart';
import 'package:intl/intl.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final q = FB.predictions().orderBy('timestamp', descending: true).limit(200);

    return Scaffold(
      appBar: AppBar(title: const Text('Predictions History')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: q.snapshots(),
        builder: (_, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snap.data?.docs ?? [];
          if (docs.isEmpty) return const Center(child: Text('No data'));
          return ListView.separated(
            itemCount: docs.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final d = docs[i].data();
              final ts = (d['timestamp'] ?? '').toString();
              final sum = Map<String, dynamic>.from(d['summary'] ?? {});
              final line = ['fresh','mid','old','stale']
                  .map((k) => '${k[0].toUpperCase()}${k.substring(1)}: ${sum[k] ?? 0}')
                  .join('  •  ');
              String when;
              try {
                when = DateFormat('MMM d, yyyy – hh:mm a')
                    .format(DateTime.parse(ts).toLocal());
              } catch (_) {
                when = ts;
              }
              return ListTile(
                title: Text(when),
                subtitle: Text(line),
              );
            },
          );
        },
      ),
    );
  }
}
