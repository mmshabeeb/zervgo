import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/zervgo_theme.dart';
import '../../../domain/models/partner_models.dart';
import '../../core/partner_state.dart';
import '../../core/widgets/zervgo_widgets.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      final state = ref.read(partnerControllerProvider);
      if (!state.isAuthenticated) {
        context.go(state.onboardingSeen ? '/auth/login' : '/onboarding/1');
        return;
      }
      final status = state.profile.verificationStatus;
      if (status == PartnerVerificationStatus.approved) {
        context.go('/home');
      } else if (status == PartnerVerificationStatus.submitted ||
          status == PartnerVerificationStatus.inReview) {
        context.go('/verification');
      } else {
        context.go('/setup');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? ZervGoColors.bgNight : ZervGoColors.bgLight,
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const ZervGoLogo(height: 92),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                    decoration: BoxDecoration(
                      color: ZervGoColors.red,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Text(
                      'PARTNER',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Get jobs near you.',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : ZervGoColors.navy,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Earn on your terms. Keep 100%.',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: ZervGoColors.red,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 110,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: const LinearProgressIndicator(
                minHeight: 3,
                color: ZervGoColors.red,
                backgroundColor: Color(0x337D8CA3),
              ),
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            'BY J&S ENGINEERING',
            style: TextStyle(
              color: ZervGoColors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(flex: 2, child: Container(height: 6, color: ZervGoColors.navy)),
              Expanded(flex: 1, child: Container(height: 6, color: ZervGoColors.red)),
            ],
          ),
        ],
      ),
    );
  }
}
