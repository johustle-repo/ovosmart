import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import '../services/fb.dart';

class SorterControlScreen extends StatelessWidget {
  const SorterControlScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ref = FB.sorter();
    return Scaffold(
      appBar: AppBar(title: Text('Sorter Control'.toUpperCase())),
      body: StreamBuilder<DatabaseEvent>(
        stream: ref.onValue,
        builder: (_, snap) {
          final data = (snap.data?.snapshot.value as Map?) ?? {};
          final liveWeight = (data['liveWeight'] ?? 0).toString();
          final lastClass  = (data['lastClass'] ?? '-').toString();
          final status     = (data['status'] ?? 'idle').toString();

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _kv('Live Weight (g)', liveWeight),
                _kv('Last Class', lastClass),
                _kv('Status', status),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  children: ['S','M','L','XL']
                      .map((s) => FilledButton.tonal(
                    onPressed: () => FB.sendGate(s),
                    child: Text('Gate $s'),
                  ))
                      .toList(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    FilledButton(
                      onPressed: () => FB.tareScale(),
                      child: const Text('Tare Scale'),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton(
                      onPressed: () => FB.takePictureOnce(),
                      child: const Text('Capture Now'),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _kv(String k, String v) => Card(
    child: ListTile(title: Text(k), subtitle: Text(v)),
  );
}
