import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import '../../core/widgets/common.dart';
import '../../state/providers.dart';

class _Slide {
  const _Slide(this.title, this.body, this.icon, this.chipA, this.chipB);
  final String title;
  final String body;
  final IconData icon;
  final ({IconData icon, String text}) chipA;
  final ({IconData icon, String text}) chipB;
}

const _slides = [
  _Slide(
    'Find trusted professionals near you',
    'Browse electricians, plumbers, AC technicians, cooks, drivers and 30 service categories, all nearby.',
    Icons.search_rounded,
    (icon: Icons.star_rounded, text: '4.9 rating'),
    (icon: Icons.near_me_outlined, text: '1.2 km away'),
  ),
  _Slide(
    'Clear hourly and daily prices',
    'Choose your own professional and see upfront rates before you book. No hidden fees, no haggling.',
    Icons.currency_rupee_rounded,
    (icon: Icons.schedule_rounded, text: '₹349 / hour'),
    (icon: Icons.calendar_today_outlined, text: '₹2,200 / day'),
  ),
  _Slide(
    'Safe, verified and tracked',
    'Every professional is ID Verified and Background Checked. Share your Service OTP to start, and track six live stages.',
    Icons.verified_user_outlined,
    (icon: Icons.verified_outlined, text: 'ID Verified'),
    (icon: Icons.lock_outline_rounded, text: 'Service OTP 4827'),
  ),
];

/// 2–4. Onboarding 1 to 3 (single pager so swipe, Next and system back all work).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _ctrl = PageController();
  int _page = 0;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await ref.read(sessionProvider.notifier).markOnboardingSeen();
    if (mounted) context.go('/auth/login');
  }

  void _next() {
    if (_page == _slides.length - 1) {
      _finish();
    } else {
      _ctrl.nextPage(
          duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return PopScope(
      canPop: _page == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _page > 0) {
          _ctrl.previousPage(
              duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _finish,
                child: Text('Skip', style: TextStyle(color: z.textSecondary)),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _ctrl,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) => _SlideView(_slides[i]),
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < _slides.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _page ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: i == _page ? ZColors.red : z.line,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ]),
            Padding(
              padding: const EdgeInsets.all(ZSpace.screenPad + 4),
              child: PrimaryButton(
                label: _page == _slides.length - 1 ? 'Get started' : 'Next',
                onPressed: _next,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _SlideView extends StatelessWidget {
  const _SlideView(this.s);
  final _Slide s;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(children: [
        const SizedBox(height: 12),
        AspectRatio(
          aspectRatio: 1.05,
          child: Stack(children: [
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [z.heroStart, ZColors.navy2]),
                  borderRadius: BorderRadius.circular(32),
                ),
                child: Center(
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .10),
                        shape: BoxShape.circle),
                    child: Icon(s.icon, size: 60, color: Colors.white),
                  ),
                ),
              ),
            ),
            Positioned(left: 18, top: 28, child: _FloatChip(s.chipA)),
            Positioned(right: 18, bottom: 32, child: _FloatChip(s.chipB)),
          ]),
        ),
        const SizedBox(height: 32),
        Text(s.title,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 26, height: 1.2, fontWeight: FontWeight.w800, color: z.text)),
        const SizedBox(height: 12),
        Text(s.body,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14.5, height: 1.5, color: z.textSecondary)),
        const SizedBox(height: 16),
      ]),
    );
  }
}

class _FloatChip extends StatelessWidget {
  const _FloatChip(this.c);
  final ({IconData icon, String text}) c;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: z.surface,
        borderRadius: BorderRadius.circular(ZRadius.chip),
        border: Border.all(color: z.line),
        boxShadow: const [
          BoxShadow(color: Color(0x33000000), blurRadius: 14, offset: Offset(0, 5))
        ],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(c.icon, size: 16, color: z.accent),
        const SizedBox(width: 6),
        Text(c.text,
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: z.text)),
      ]),
    );
  }
}
