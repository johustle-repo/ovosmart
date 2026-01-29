// ignore: file_names
// lib/screens/admin.dart
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final _search = TextEditingController();
  String _roleFilter = 'all'; // all | admin | user
  String _sort = 'created';   // created | name | email | role
  bool _desc = true;
  bool _busy = false;

  Stream<QuerySnapshot<Map<String, dynamic>>> _usersStream() {
    final base = FirebaseFirestore.instance.collection('users');

    Query<Map<String, dynamic>> q;
    switch (_sort) {
      case 'name':
        q = base.orderBy('displayName', descending: _desc);
        break;
      case 'email':
        q = base.orderBy('email', descending: _desc);
        break;
      case 'role':
        q = base.orderBy('role', descending: _desc).orderBy('displayName');
        break;
      case 'created':
      default:
        q = base.orderBy('createdAt', descending: _desc);
        break;
    }

    // NOTE: role filter is done client-side for simplicity; if your collection is huge,
    // you can maintain composite indexes or keep per-role subcollections.
    return q.limit(500).snapshots();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _setRole(String uid, String newRole) async {
    setState(() => _busy = true);
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set(
        {
          'role': newRole,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Role updated → $newRole')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Failed to update role.')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendReset(String email) async {
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User has no email on record.')),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Password reset sent to $email')),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Reset failed: ${e.code}')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteProfileDoc(String uid) async {
    // This only deletes the Firestore user profile doc, NOT the Auth user.
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete profile document?'),
        content: const Text(
          'This removes the /users/{uid} document. It does not delete the Auth account. Continue?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );

    if (ok != true) return;

    setState(() => _busy = true);
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile document deleted.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Delete failed.')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<QueryDocumentSnapshot<Map<String, dynamic>>> _filterAndSearch(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
      ) {
    final term = _search.text.trim().toLowerCase();
    final roleWanted = _roleFilter;

    return docs.where((d) {
      final data = d.data();
      final name = (data['displayName'] ?? '').toString().toLowerCase();
      final email = (data['email'] ?? '').toString().toLowerCase();
      final role = (data['role'] ?? 'user').toString().toLowerCase();

      final matchesRole = (roleWanted == 'all') ? true : (role == roleWanted);
      final matchesSearch = term.isEmpty || name.contains(term) || email.contains(term);
      return matchesRole && matchesSearch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin • Users'),
        actions: [
          if (_busy)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
            ),
          PopupMenuButton<String>(
            tooltip: 'Sort',
            onSelected: (v) => setState(() => _sort = v),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'created', child: Text('Sort by Created')),
              PopupMenuItem(value: 'name', child: Text('Sort by Name')),
              PopupMenuItem(value: 'email', child: Text('Sort by Email')),
              PopupMenuItem(value: 'role', child: Text('Sort by Role')),
            ],
            icon: const Icon(Icons.sort),
          ),
          IconButton(
            tooltip: _desc ? 'Descending' : 'Ascending',
            icon: Icon(_desc ? Icons.south : Icons.north),
            onPressed: () => setState(() => _desc = !_desc),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          // Filters
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: Row(
              children: [
                // Search
                Expanded(
                  child: TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      hintText: 'Search name or email…',
                      isDense: true,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Role filter
                DropdownButtonHideUnderline(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      border: Border.all(color: scheme.outlineVariant),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: DropdownButton<String>(
                      value: _roleFilter,
                      onChanged: (v) => setState(() => _roleFilter = v ?? 'all'),
                      items: const [
                        DropdownMenuItem(value: 'all', child: Text('All roles')),
                        DropdownMenuItem(value: 'admin', child: Text('Admin')),
                        DropdownMenuItem(value: 'user', child: Text('User')),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Users list
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _usersStream(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Center(child: Text('Error loading users: ${snap.error}'));
                }
                final docs = snap.data?.docs ?? [];
                if (docs.isEmpty) return const Center(child: Text('No users found.'));

                final filtered = _filterAndSearch(docs);

                // Summary chips
                final admins = filtered.where((d) => (d.data()['role'] ?? 'user') == 'admin').length;
                final users = filtered.length - admins;

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _chip('Total', filtered.length),
                            _chip('Admins', admins),
                            _chip('Users', users),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final d = filtered[i];
                          final data = d.data();
                          final uid = d.id;
                          final name = (data['displayName'] ?? '').toString();
                          final email = (data['email'] ?? '').toString();
                          final role = (data['role'] ?? 'user').toString();
                          final createdAt = data['createdAt'];
                          String createdStr = '—';
                          if (createdAt is Timestamp) {
                            createdStr = createdAt.toDate().toLocal().toString();
                          }

                          return ListTile(
                            title: Text(name.isEmpty ? '(no name)' : name,
                                style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(email.isEmpty ? '(no email)' : email),
                                const SizedBox(height: 4),
                                Text('Role: $role   •   Created: $createdStr',
                                    style: Theme.of(context).textTheme.bodySmall),
                              ],
                            ),
                            trailing: PopupMenuButton<String>(
                              onSelected: (value) {
                                switch (value) {
                                  case 'make_admin':
                                    _setRole(uid, 'admin');
                                    break;
                                  case 'make_user':
                                    _setRole(uid, 'user');
                                    break;
                                  case 'reset':
                                    _sendReset(email);
                                    break;
                                  case 'delete_doc':
                                    _deleteProfileDoc(uid);
                                    break;
                                }
                              },
                              itemBuilder: (_) => [
                                if (role != 'admin')
                                  const PopupMenuItem(
                                    value: 'make_admin',
                                    child: ListTile(
                                      leading: Icon(Icons.admin_panel_settings_outlined),
                                      title: Text('Make admin'),
                                    ),
                                  ),
                                if (role != 'user')
                                  const PopupMenuItem(
                                    value: 'make_user',
                                    child: ListTile(
                                      leading: Icon(Icons.person_outline),
                                      title: Text('Make user'),
                                    ),
                                  ),
                                const PopupMenuDivider(),
                                const PopupMenuItem(
                                  value: 'reset',
                                  child: ListTile(
                                    leading: Icon(Icons.lock_reset),
                                    title: Text('Send password reset'),
                                  ),
                                ),
                                const PopupMenuDivider(),
                                const PopupMenuItem(
                                  value: 'delete_doc',
                                  child: ListTile(
                                    leading: Icon(Icons.delete_outline),
                                    title: Text('Delete profile doc'),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, int count) {
    return Chip(
      label: Text('$label: $count'),
      avatar: const Icon(Icons.countertops, size: 16),
    );
  }
}
