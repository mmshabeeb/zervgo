import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/zervgo_theme.dart';
import '../../core/partner_state.dart';
import '../../core/widgets/zervgo_widgets.dart';

class _SlideData {
  const _SlideData({
    required this.icon,
    required this.topChip,
    required this.bottomChip,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String topChip;
  final String bottomChip;
  final String title;
  final String body;
}

const _slides = [
  _SlideData(
    icon: Icons.location_on_outlined,
    topChip: 'New job nearby',
    bottomChip: '2.1 km away',
    title: 'Get jobs near you',
    body: 'Customers in your area book you directly for the work you do.',
  ),
  _SlideData(
    icon: Icons.credit_card_outlined,
    topChip: '₹349 / hour',
    bottomChip: '₹2,200 / day',
    title: 'Set your own prices',
    body: 'Choose hourly, half day, daily, weekly or per-work rates. You decide.',
  ),
  _SlideData(
    icon: Icons.verified_user_outlined,
    topChip: '0% commission',
    bottomChip: 'Weekly payout',
    title: 'Keep 100% of your earnings',
    body: '0% commission and weekly payouts straight to your bank account.',
  ),
];

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, required this.initialIndex});

  final int initialIndex;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  late final PageController _controller;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, 2);
    _controller = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _finishToLogin() {
    ref.read(partnerControllerProvider.notifier).markOnboardingSeen();
    context.go('/auth/login');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const ZervGoLogo(height: 28, markOnly: true),
                  TextButton(
                    onPressed: _finishToLogin,
                    child: const Text('Skip', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _slides.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, idx) {
                    final s = _slides[idx];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 220,
                              height: 220,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: (isDark ? ZervGoColors.navy2 : ZervGoColors.navy).withValues(alpha: 0.12),
                              ),
                              alignment: Alignment.center,
                              child: Transform.rotate(
                                angle: -0.1,
                                child: Container(
                                  width: 146,
                                  height: 146,
                                  decoration: BoxDecoration(
                                    color: ZervGoColors.navy2,
                                    borderRadius: BorderRadius.circular(28),
                                  ),
                                  child: Icon(s.icon, color: Colors.white, size: 54),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 12,
                              left: -10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).cardTheme.color,
                                  borderRadius: BorderRadius.circular(30),
                                  border: Border.all(
                                    color: isDark ? ZervGoColors.lineDark : ZervGoColors.lineLight,
                                  ),
                                ),
                                child: Text(
                                  s.topChip,
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 18,
                              right: -12,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                                decoration: BoxDecoration(
                                  color: ZervGoColors.red,
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                child: Text(
                                  s.bottomChip,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 36),
                        Text(
                          s.title,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          s.body,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 14),
                        ),
                      ],
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: List.generate(3, (i) {
                      final active = i == _index;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(right: 6),
                        height: 6,
                        width: active ? 22 : 6,
                        decoration: BoxDecoration(
                          color: active ? ZervGoColors.red : ZervGoColors.textMuted.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      );
                    }),
                  ),
                  SizedBox(
                    width: 148,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_index < 2) {
                          _controller.nextPage(
                            duration: const Duration(milliseconds: 260),
                            curve: Curves.easeOutCubic,
                          );
                        } else {
                          _finishToLogin();
                        }
                      },
                      child: Text(_index == 2 ? 'Get started' : 'Next'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
