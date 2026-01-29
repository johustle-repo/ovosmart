// lib/screens/notification_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/drawer_service.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  static const Color _brand = Color(0xFFCC5500);
  static final DateFormat _fmt = DateFormat('MMM d, yyyy • hh:mm a');

  // cache of last server-confirmed docs to avoid flicker
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _lastServerDocs = const [];

  Stream<QuerySnapshot<Map<String, dynamic>>> _stream() {
    // latest 10, include metadata so we can check pending writes
    return FirebaseFirestore.instance
        .collection('notification_database')
        .orderBy('timestamp', descending: true)
        .limit(10)
        .snapshots(includeMetadataChanges: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF7F2),
      appBar: AppBar(
        title: const Text(
          'NOTIFICATIONS',
          style: TextStyle(
            letterSpacing: 5,
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: _brand,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      drawer: const DrawerService(),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _stream(),
        builder: (context, snap) {
          // Network / query error
          if (snap.hasError) {
            return _centerMsg('Error: ${snap.error}');
          }

          // No snapshot yet: show cached server docs if we have any, else loader
          if (!snap.hasData) {
            if (_lastServerDocs.isNotEmpty) {
              return _buildList(_lastServerDocs);
            }
            return const Center(child: CircularProgressIndicator());
          }

          final qs = snap.data!;
          final isServer = !qs.metadata.hasPendingWrites && !qs.metadata.isFromCache;

          // If server-confirmed, update cache
          if (isServer) {
            _lastServerDocs = qs.docs;
          }

          // Prefer server-confirmed docs; fall back to current snapshot docs; if both empty, show empty state
          final docs = _lastServerDocs.isNotEmpty ? _lastServerDocs : qs.docs;

          if (docs.isEmpty) {
            return _centerMsg('No notifications (last 10).');
          }

          return _buildList(docs);
        },
      ),
    );
  }

  Widget _buildList(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
    return ListView.separated(
      key: const PageStorageKey('notif-list'),
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: docs.length,
      separatorBuilder: (_, __) => const SizedBox(height: 6),
      itemBuilder: (context, i) {
        final doc = docs[i];
        final data = doc.data();

        final id = doc.id;
        final title = (data['title'] ?? '').toString().trim();
        final description = (data['description'] ?? '').toString().trim();
        final type = (data['name'] ?? 'general').toString();
        final severity = (data['severity'] ?? 'low').toString().toLowerCase();
        final read = (data['read'] ?? false) == true;

        final ts = _parseTimestamp(data['timestamp']);
        final stamped = _fmt.format(ts);

        return _NotificationCard(
          key: ValueKey(id),
          title: title.isEmpty ? '(no title)' : title,
          description: description.isEmpty ? '(no description)' : description,
          timestamp: stamped,
          type: type,
          severity: severity,
          read: read,
          onToggleRead: () async {
            try {
              await doc.reference.update({
                'read': !read,
                'updatedAt': FieldValue.serverTimestamp(),
              });
            } catch (_) {
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Could not update read state.')),
              );
            }
          },
        );
      },
    );
  }

  static DateTime _parseTimestamp(dynamic raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is int) {
      final isSeconds = raw.toString().length == 10;
      return DateTime.fromMillisecondsSinceEpoch(isSeconds ? raw * 1000 : raw).toLocal();
    }
    if (raw is double) return DateTime.fromMillisecondsSinceEpoch(raw.toInt()).toLocal();
    if (raw is String) {
      try {
        return DateTime.parse(raw.replaceAll(' ', 'T')).toLocal();
      } catch (_) {
        return DateTime.now();
      }
    }
    return DateTime.now();
  }

  static Widget _centerMsg(String msg) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    children: [
      const SizedBox(height: 60),
      Center(child: Text(msg, style: const TextStyle(color: Colors.black54))),
    ],
  );
}

class _NotificationCard extends StatelessWidget {
  final String title;
  final String description;
  final String timestamp;
  final String type;
  final String severity;
  final bool read;
  final VoidCallback onToggleRead;

  static const Color _brand = Color(0xFFCC5500);

  const _NotificationCard({
    super.key,
    required this.title,
    required this.description,
    required this.timestamp,
    required this.type,
    required this.severity,
    required this.read,
    required this.onToggleRead,
  });

  IconData _iconForType(String t) {
    final key = t.toLowerCase();
    if (key.contains('warning') || key.contains('alert')) return Icons.warning_amber_rounded;
    if (key.contains('system')) return Icons.settings_suggest_outlined;
    if (key.contains('device')) return Icons.sensors_outlined;
    if (key.contains('info')) return Icons.info_outline;
    if (key.contains('quality')) return Icons.egg_alt_outlined;
    return Icons.notifications_none_rounded;
  }

  (Color bg, Color fg, String label) _severityStyle(String s) {
    switch (s) {
      case 'critical':
        return (Colors.red.shade50, Colors.red.shade800, 'CRITICAL');
      case 'high':
        return (Colors.orange.shade50, Colors.orange.shade800, 'HIGH');
      case 'medium':
        return (Colors.amber.shade50, Colors.amber.shade800, 'MEDIUM');
      default:
        return (Colors.blueGrey.shade50, Colors.blueGrey.shade700, 'LOW');
    }
  }

  static Color _borderColor(String s) {
    switch (s) {
      case 'critical':
        return Colors.red.shade300;
      case 'high':
        return Colors.orange.shade300;
      case 'medium':
        return Colors.amber.shade300;
      default:
        return Colors.blueGrey.shade200;
    }
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg, sevLabel) = _severityStyle(severity);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      color: Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: _borderColor(severity), width: 4)),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            bottomLeft: Radius.circular(16),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: _brand.withOpacity(.12),
                    child: Icon(_iconForType(type), color: _brand),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onToggleRead,
                    icon: Icon(read ? Icons.mark_email_read : Icons.mark_email_unread, size: 18),
                    label: Text(read ? 'Read' : 'Unread'),
                    style: TextButton.styleFrom(
                      foregroundColor: read ? Colors.grey.shade700 : _brand,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Severity chip
              Container(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: fg.withOpacity(.3)),
                ),
                child: Text(sevLabel, style: TextStyle(fontSize: 12, color: fg, fontWeight: FontWeight.w700)),
              ),

              const SizedBox(height: 8),

              // Body
              Text(
                description,
                style: const TextStyle(fontSize: 14, color: Color(0xFF424242)),
              ),

              const SizedBox(height: 10),

              // Footer
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                    decoration: BoxDecoration(
                      color: _brand.withOpacity(.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _brand.withOpacity(.18)),
                    ),
                    child: Text(
                      type,
                      style: const TextStyle(fontSize: 12, color: _brand, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const Spacer(),
                  Text(timestamp, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
