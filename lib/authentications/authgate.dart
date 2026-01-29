// lib/auth/auth_gate.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

// If your verify screen path is different, tweak this import.
import 'package:updated_ovosmart/authentications/verify-email.dart';

import '../screens/admin-screen.dart';
import '../screens/dashboard.dart';
import '../services/scan-notifier.dart';
import 'login.dart';

// Client-side notifications (free). Change path if needed.
/// Firestore schema (expected):
/// /users/{uid}
///   displayName: string
///   role: "admin" | "user"
///   createdAt, updatedAt: timestamps (optional)
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final _auth = FirebaseAuth.instance;

  @override
  void dispose() {
    // Ensure background listeners stop if this widget is torn down.
    ScanNotifier.instance.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _auth.userChanges(),
      builder: (context, authSnap) {
        if (authSnap.connectionState == ConnectionState.waiting) {
          return const _LoadingScaffold();
        }

        final user = authSnap.data;

        // Not signed in → Login
        if (user == null) {
          // safety: stop any background listeners on logout
          ScanNotifier.instance.stop();
          return const LoginPage();
        }

        // No kiosk / anonymous
        if (user.isAnonymous) {
          _auth.signOut();
          return const LoginPage();
        }

        // Email/password must be verified
        final usesPassword = user.providerData.any((p) => p.providerId == 'password');
        if (usesPassword && !user.emailVerified) {
          // Do NOT start ScanNotifier yet
          return VerifyEmailPage(
            onContinue: () async {
              await _auth.currentUser?.reload();
              // Stream will emit; UI will rebuild automatically
            },
          );
        }

        // Signed in (and verified if password provider) → load role live
        final userDocRef = FirebaseFirestore.instance.collection('users').doc(user.uid);

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: userDocRef.snapshots(),
          builder: (context, userSnap) {
            if (userSnap.connectionState == ConnectionState.waiting) {
              return const _LoadingScaffold();
            }

            Map<String, dynamic> data = userSnap.data?.data() ?? {};

            // If no profile doc yet, create minimal one (non-blocking), treat as 'user'
            if (userSnap.data == null || !(userSnap.data!.exists)) {
              data = {
                'displayName': user.displayName ?? '',
                'email': user.email ?? '',
                'role': 'user',
                'createdAt': FieldValue.serverTimestamp(),
                'updatedAt': FieldValue.serverTimestamp(),
                'provider': usesPassword
                    ? 'password'
                    : (user.providerData.isNotEmpty
                    ? user.providerData.first.providerId
                    : 'unknown'),
              };
              userDocRef.set(data, SetOptions(merge: true)).catchError((_) {});
            }

            final role = (data['role'] ?? 'user').toString().toLowerCase();

            // Start client-side notifications (idempotent; safe to call repeatedly).
            ScanNotifier.instance.start();

            if (role == 'admin') return const AdminScreen();
            return const OvoSmartDashboard();
          },
        );
      },
    );
  }
}

class _LoadingScaffold extends StatelessWidget {
  const _LoadingScaffold();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: SizedBox(width: 42, height: 42, child: CircularProgressIndicator()),
      ),
    );
  }
}
