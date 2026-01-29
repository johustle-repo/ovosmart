// lib/splashscreen.dart
import 'dart:async';
import 'package:flutter/material.dart';

import '../authentications/authgate.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();

    // Simple entrance animation
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();

    _scale = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    );

    _fade = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );

    // Hold splash for a short beat, then route to AuthGate
    Timer(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 450),
          pageBuilder: (_, __, ___) => const AuthGate(),
          transitionsBuilder: (_, anim, __, child) => FadeTransition(
            opacity: anim,
            child: child,
          ),
        ),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Brand colors (OvoSmart vibe)
  static const Color _navy = Color(0xFFAE4200);
  static const Color _mint = Color(0xFFFFAE64);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: _navy,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Soft gradient wash
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFFF6200), // deeper navy
                  _navy,
                  Color(0xFF6C2A00), // tint
                ],
              ),
            ),
          ),

          // Center logo + wordmark
          Center(
            child: FadeTransition(
              opacity: _fade,
              child: ScaleTransition(
                scale: _scale,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Circle logo placeholder — swap with Image.asset if you have a logo
                    Container(
                      width: 200,
                      height: 200,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: _mint.withOpacity(.25), width: 2),
                        boxShadow: const [
                          BoxShadow(
                            blurRadius: 24,
                            offset: Offset(0, 10),
                            color: Colors.black26,
                          ),
                        ],
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF66300F), _navy],
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Image.asset("images/logo2.png")
                    ),
                    const SizedBox(height: 18),
                    // Text(
                    //   'OvoSmart',
                    //   style: theme.textTheme.displaySmall?.copyWith(
                    //     color: Colors.white,
                    //     fontWeight: FontWeight.w700,
                    //     letterSpacing: 0.5,
                    //   ),
                    // ),
                    const SizedBox(height: 6),
                    Text(
                      'Smart Tray • Sorting • Analytics',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white70,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Subtle progress hint at bottom
          Positioned(
            left: 24,
            right: 24,
            bottom: 42,
            child: Opacity(
              opacity: 0.85,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  _Dot(delayMs: 0),
                  _Dot(delayMs: 180),
                  _Dot(delayMs: 360),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatefulWidget {
  final int delayMs;
  const _Dot({required this.delayMs});

  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _a;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    _a = CurvedAnimation(parent: _c, curve: Curves.easeInOutCubic);
    Future.delayed(Duration(milliseconds: widget.delayMs), () {
      if (mounted) {
        _c.repeat(reverse: true);
      }
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _a,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
            color: _SplashScreenState._mint,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}
