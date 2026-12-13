import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import '../../core/widgets/brand.dart';
import '../../state/providers.dart';

/// 1. Splash â€” max 1.5 s, then routes per token / onboarding_seen.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key, this.duration = const Duration(milliseconds: 1400)});
  final Duration duration;
  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: widget.duration)..forward();
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer(widget.duration, _route);
  }

  void _route() {
    if (!mounted) return;
    final s = ref.read(sessionProvider);
    if (s.loggedIn) {
      context.go('/home');
    } else if (!s.onboardingSeen) {
      context.go('/onboarding');
    } else {
      context.go('/auth/login');
    }
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: dark ? ZColors.bgNight : ZColors.lightBg,
      body: Container(
        decoration: BoxDecoration(
          gradient: dark
              ? const RadialGradient(
                  center: Alignment(0, -1),
                  radius: 1.3,
                  colors: [Color(0xFF0E2E66), ZColors.bgNight],
                  stops: [0, .6])
              : const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white, Color(0xFFE9EFFA)]),
        ),
        child: SafeArea(
          child: Column(children: [
            Expanded(
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  ScaleTransition(
                    scale: CurvedAnimation(parent: _c, curve: Curves.easeOutBack)
                        .drive(Tween(begin: .82, end: 1)),
                    child: FadeTransition(
                      opacity: CurvedAnimation(
                          parent: _c, curve: const Interval(0, .5)),
                      child: ZLogo(width: MediaQuery.sizeOf(context).width * .62),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text('Find trusted professionals near you.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: dark ? Colors.white : ZColors.navy)),
                  const SizedBox(height: 2),
                  Text('Book. Track. Done.',
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: dark ? ZColors.redOnDark : ZColors.red)),
                ]),
              ),
            ),
            SizedBox(
              width: 64,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (_, _) => LinearProgressIndicator(
                    value: _c.value,
                    minHeight: 3,
                    backgroundColor: dark ? ZColors.darkLine : ZColors.lightLine,
                    color: ZColors.red,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
            Text('BY J&S ENGINEERING',
                style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.w600,
                    color: dark ? ZColors.darkTextMuted : ZColors.lightTextMuted)),
            const SizedBox(height: 18),
            Row(children: [
              Expanded(flex: 3, child: Container(height: 5, color: ZColors.navy)),
              Expanded(flex: 2, child: Container(height: 5, color: ZColors.red)),
            ]),
          ]),
        ),
      ),
    );
  }
}
