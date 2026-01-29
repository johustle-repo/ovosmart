// lib/auths/verify_email.dart
// ignore_for_file: file_names

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class VerifyEmailPage extends StatefulWidget {
  const VerifyEmailPage({super.key, this.onContinue});
  final Future<void> Function()? onContinue;

  @override
  State<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends State<VerifyEmailPage> {
  final _auth = FirebaseAuth.instance;
  bool _sending = false;
  bool _refreshing = false;
  String? _error;
  int _cooldown = 0;
  Timer? _cooldownTimer;

  // === Brand palette (matches Login / Register) ===
  static const Color _brand = Color(0xFFE64F00); // primary orange
  static const Color _brandDeep = Color(0xFF8C2E00); // deep burnt
  static const Color _brandLite = Color(0xFFFF7A2A); // lighter orange
  static const Color _mint = Color(0xFFDFFFCC);      // accent
  static const Color _cocoa = Color(0xFF8B5E3C);     // cocoa accent
  static const Color _cream = Color(0xFFFFF1E6);     // card bg
  static const Color _ink   = Color(0xFF3E2A1C);     // text
  static const Color _line  = Color(0xFFE6D3C6);     // subtle border

  @override
  void initState() {
    super.initState();
    _autoProbe();
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  User? get _user => _auth.currentUser;

  Future<void> _autoProbe() async {
    for (var i = 0; i < 6; i++) {
      await Future.delayed(const Duration(seconds: 5));
      if (!mounted) return;
      final ok = await _refreshVerified();
      if (ok) break;
    }
  }

  Future<bool> _refreshVerified() async {
    if (_user == null) return false;
    try {
      setState(() => _refreshing = true);
      await _user!.reload();
      final refreshed = _auth.currentUser;
      if (refreshed != null && refreshed.emailVerified) {
        if (mounted) {
          if (widget.onContinue != null) await widget.onContinue!();
          Navigator.of(context).maybePop(); // AuthGate will re-route
        }
        return true;
      }
    } catch (_) {
      setState(() => _error = 'Couldn’t refresh status. Try again.');
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
    return false;
  }

  Future<void> _resendEmail() async {
    final u = _user;
    if (u == null || _cooldown > 0) return;

    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await u.sendEmailVerification();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Verification email sent. Check your inbox/spam.'),
          backgroundColor: _cocoa,
          behavior: SnackBarBehavior.floating,
        ),
      );
      _startCooldown(30);
    } on FirebaseAuthException catch (e) {
      setState(() => _error = _mapAuthError(e));
    } catch (_) {
      setState(() => _error = 'Couldn’t send verification email.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _startCooldown(int seconds) {
    _cooldownTimer?.cancel();
    setState(() => _cooldown = seconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_cooldown <= 1) {
        t.cancel();
        setState(() => _cooldown = 0);
      } else {
        setState(() => _cooldown--);
      }
    });
  }

  Future<void> _changeEmailDialog() async {
    final controller = TextEditingController(text: _user?.email ?? '');
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Change email'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'New email',
              prefixIcon: Icon(Icons.alternate_email),
            ),
            validator: (v) {
              final t = v?.trim() ?? '';
              if (t.isEmpty) return 'Email is required.';
              final ok = RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(t);
              if (!ok) return 'Enter a valid email.';
              return null;
            },
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _cocoa,
              foregroundColor: Colors.white,
              shape: const StadiumBorder(),
            ),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final newEmail = controller.text.trim();
              try {
                await _user!.verifyBeforeUpdateEmail(newEmail);
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('We sent a confirmation link to your new email. Open it to finish updating.'),
                    ),
                  );
                }
              } on FirebaseAuthException catch (e) {
                final msg = _mapAuthError(e);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                }
              } catch (_) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Couldn’t update email.')),
                  );
                }
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  String _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'requires-recent-login':
        return 'Please sign in again to perform this action.';
      case 'invalid-email':
        return 'Invalid email address.';
      case 'email-already-in-use':
        return 'That email is already in use.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment.';
      default:
        return 'Auth error: ${e.code}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = _user;
    if (u == null) {
      return const Scaffold(body: Center(child: Text('No active session.')));
    }

    return Scaffold(
      // Brand gradient background (same as Register)
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_brandDeep, _brand, _brandLite],
          ),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Card(
              elevation: 10,
              shadowColor: Colors.black26,
              margin: const EdgeInsets.all(16),
              color: _cream,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: _line),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.mark_email_read_outlined, size: 56, color: _cocoa),
                    const SizedBox(height: 12),
                    const Text(
                      'Check your inbox',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: _ink),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'We sent a verification link to:',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54),
                    ),
                    const SizedBox(height: 6),
                    SelectableText(
                      u.email ?? '(no email)',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _ink),
                    ),
                    const SizedBox(height: 16),

                    if (_error != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.red.withOpacity(.25)),
                        ),
                        child: Text(_error!, style: const TextStyle(color: Colors.red)),
                      ),
                      const SizedBox(height: 12),
                    ],

                    Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: _cocoa,
                              foregroundColor: Colors.white,
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            onPressed: (_sending || _cooldown > 0) ? null : _resendEmail,
                            child: _sending
                                ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                                : Text(_cooldown > 0 ? 'Resend ($_cooldown)' : 'Resend email'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              shape: const StadiumBorder(),
                              side: BorderSide(color: _cocoa.withOpacity(.6), width: 1.1),
                              foregroundColor: _cocoa,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            onPressed: _refreshing ? null : _refreshVerified,
                            child: _refreshing
                                ? const SizedBox(
                                width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                                : const Text('I’ve verified'),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Expanded(
                          child: TextButton.icon(
                            style: TextButton.styleFrom(foregroundColor: _cocoa),
                            onPressed: _changeEmailDialog,
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Change email'),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: TextButton.icon(
                            style: TextButton.styleFrom(foregroundColor: _cocoa),
                            onPressed: () async => _auth.signOut(),
                            icon: const Icon(Icons.logout),
                            label: const Text('Sign out'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Tip: Check Spam/Promotions if you don’t see the email.',
                      style: TextStyle(color: Colors.black54),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
