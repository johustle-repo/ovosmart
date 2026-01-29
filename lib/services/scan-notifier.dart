import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';

class ScanNotifier {
  ScanNotifier._();
  static final ScanNotifier instance = ScanNotifier._();

  final DatabaseReference _rtdb = FirebaseDatabase.instance.ref('egg_predictions');
  final CollectionReference _notes =
  FirebaseFirestore.instance.collection('notification_database');

  StreamSubscription<DatabaseEvent>? _sub;

  // tweak if you want
  final int minItemsForAlert = 6;
  final double staleThresholdPct = 10;
  final double oldThresholdPct = 10;

  void start() {
    _sub ??= _rtdb.onChildAdded.listen(_onBatch, onError: (e) {});
  }

  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
  }

  Future<void> _onBatch(DatabaseEvent e) async {
    final raw = e.snapshot.value;
    if (raw is! Map) return;
    final map = Map<String, dynamic>.from(raw);
    final zones = Map<String, dynamic>.from(map['zones'] ?? {});

    int fresh=0, mid=0, old=0, stale=0, none=0;
    for (final v in zones.values) {
      final s = (v is Map && v['label'] != null ? '${v['label']}' : '$v').toLowerCase();
      if (s.contains('fresh')) fresh++;
      else if (s.contains('mid'))   mid++;
      else if (s.contains('old'))   old++;
      else if (s.contains('stale')) stale++;
      else none++;
    }
    final total = fresh+mid+old+stale+none;
    if (total == 0) return;
    final batchId = e.snapshot.key ?? 'unknown';

    // summary
    await _notes.add({
      'title': 'Batch scanned',
      'description': 'Total $total. Fresh $fresh, Mid $mid, Old $old, Stale $stale.',
      'name': 'quality/batch_summary',
      'severity': 'low',
      'timestamp': FieldValue.serverTimestamp(),
      'read': false,
      'batchId': batchId,
      'totals': {'fresh':fresh,'mid':mid,'old':old,'stale':stale,'none':none},
    });

    // alerts
    if (total >= minItemsForAlert) {
      final stalePct = stale * 100 / total;
      final oldPct   = old   * 100 / total;

      if (stalePct >= staleThresholdPct) {
        await _notes.add({
          'title': 'High stale rate',
          'description': 'Stale ${stalePct.toStringAsFixed(1)}% (≥ $staleThresholdPct%) in batch $batchId.',
          'name': 'quality/threshold_stale',
          'severity': 'medium',
          'timestamp': FieldValue.serverTimestamp(),
          'read': false,
          'batchId': batchId,
        });
      }
      if (oldPct >= oldThresholdPct) {
        await _notes.add({
          'title': 'High old rate',
          'description': 'Old ${oldPct.toStringAsFixed(1)}% (≥ $oldThresholdPct%) in batch $batchId.',
          'name': 'quality/threshold_old',
          'severity': 'medium',
          'timestamp': FieldValue.serverTimestamp(),
          'read': false,
          'batchId': batchId,
        });
      }
    }
  }
}
