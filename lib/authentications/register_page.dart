// lib/auths/registration_page.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RegistrationPage extends StatefulWidget {
  const RegistrationPage({super.key});

  @override
  State<RegistrationPage> createState() => _RegistrationPageState();
}

class _RegistrationPageState extends State<RegistrationPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _phone = TextEditingController();

  bool _loading = false;
  bool _obscure1 = true;
  bool _obscure2 = true;
  String? _error;

  // ==== Brand colors (same vibe as your login page) ====
  static const Color _brand = Color(0xFFE64F00); // primary orange
  static const Color _mint  = Color(0xFFDFFFCC); // mint accent
  static const Color _dark  = Color(0xFF1A1A1A);

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_form.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _email.text.trim(),
        password: _password.text,
      );

      final user = cred.user!;
      await user.updateDisplayName(_name.text.trim());

      final doc = FirebaseFirestore.instance.collection('users').doc(user.uid);
      await doc.set({
        'displayName': _name.text.trim(),
        'email': _email.text.trim(),
        'phone': _phone.text.trim().isEmpty ? null : _phone.text.trim(),
        'role': 'user',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'provider': 'password',
      }, SetOptions(merge: true));

      try {
        await user.sendEmailVerification();
      } catch (_) {}

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account created. Please verify your email.')),
      );
    } on FirebaseAuthException catch (e) {
      setState(() => _error = _mapAuthError(e));
    } catch (_) {
      setState(() => _error = 'Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'That email is already in use.';
      case 'invalid-email':
        return 'Invalid email address.';
      case 'weak-password':
        return 'Password is too weak (min 6 chars).';
      case 'operation-not-allowed':
        return 'Email/password sign-in is disabled.';
      default:
        return 'Auth error: ${e.code}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      // === Updated background: brand gradient ===
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF8C2E00), // deep burnt orange
              _brand,            // brand
              Color(0xFFFF7A2A), // lighter orange
            ],
          ),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Card(
                color: Colors.white,
                elevation: 10,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _form,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // ===== Brand header / logo =====
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: Colors.white,
                            // border: Border.all(color: _brand.withOpacity(.25)),
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: 120,
                                height: 120,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _brand,
                                  border: Border.all(color: _mint.withOpacity(.6), width: 2),
                                  boxShadow: const [
                                    BoxShadow(blurRadius: 18, offset: Offset(0, 8), color: Colors.black26),
                                  ],
                                ),
                                alignment: Alignment.center,
                                // Swap with your asset if you prefer
                                child: Image.asset("images/logo2.png", width: 100,),
                              ),
                              const SizedBox(height: 10),
                              // Text(
                              //   'OvoSmart',
                              //   style: theme.textTheme.headlineSmall?.copyWith(
                              //     fontWeight: FontWeight.w800,
                              //     color: _dark,
                              //     letterSpacing: .2,
                              //   ),
                              // ),
                              Text(
                                'Create your account',
                                style: theme.textTheme.bodyMedium?.copyWith(color: Colors.black54),
                              ),
                            ],
                          ),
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

                        TextFormField(
                          controller: _name,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Full name',
                            prefixIcon: Icon(Icons.person_outline),
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return 'Full name is required.';
                            if (v.trim().length < 2) return 'Enter a valid name.';
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),

                        TextFormField(
                          controller: _email,
                          textInputAction: TextInputAction.next,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            prefixIcon: Icon(Icons.alternate_email),
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) {
                            final t = v?.trim() ?? '';
                            if (t.isEmpty) return 'Email is required.';
                            final ok = RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(t);
                            if (!ok) return 'Enter a valid email.';
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),

                        // TextFormField(
                        //   controller: _phone,
                        //   textInputAction: TextInputAction.next,
                        //   keyboardType: TextInputType.phone,
                        //   decoration: const InputDecoration(
                        //     labelText: 'Phone (optional)',
                        //     prefixIcon: Icon(Icons.phone_outlined),
                        //     border: OutlineInputBorder(),
                        //   ),
                        // ),
                        // const SizedBox(height: 12),

                        TextFormField(
                          controller: _password,
                          obscureText: _obscure1,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(Icons.lock_outline),
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              icon: Icon(_obscure1 ? Icons.visibility_off : Icons.visibility),
                              onPressed: () => setState(() => _obscure1 = !_obscure1),
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Password is required.';
                            if (v.length < 6) return 'Min 6 characters.';
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),

                        TextFormField(
                          controller: _confirm,
                          obscureText: _obscure2,
                          decoration: InputDecoration(
                            labelText: 'Confirm password',
                            prefixIcon: const Icon(Icons.verified_user_outlined),
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              icon: Icon(_obscure2 ? Icons.visibility_off : Icons.visibility),
                              onPressed: () => setState(() => _obscure2 = !_obscure2),
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Confirm your password.';
                            if (v != _password.text) return 'Passwords do not match.';
                            return null;
                          },
                        ),
                        const SizedBox(height: 18),

                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _loading ? null : _register,
                            style: FilledButton.styleFrom(
                              backgroundColor: _brand,
                              foregroundColor: Colors.white,
                            ),
                            child: _loading
                                ? const SizedBox(
                                width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : const Text('Create account'),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextButton(
                          onPressed: _loading ? null : () => Navigator.of(context).maybePop(),
                          style: TextButton.styleFrom(foregroundColor: _brand),
                          child: const Text('Already have an account? Sign in'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
