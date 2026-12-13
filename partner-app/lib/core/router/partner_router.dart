import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../ui/core/partner_shell.dart';
import '../../ui/features/auth/login_screen.dart';
import '../../ui/features/auth/onboarding_screen.dart';
import '../../ui/features/auth/otp_screen.dart';
import '../../ui/features/auth/splash_screen.dart';
import '../../ui/features/earnings/earnings_tab_screen.dart';
import '../../ui/features/home/home_tab_screen.dart';
import '../../ui/features/jobs/jobs_tab_screen.dart';
import '../../ui/features/portfolio/portfolio_tab_screen.dart';
import '../../ui/features/profile/profile_tab_screen.dart';
import '../../ui/features/setup_wizard/setup_intro_screen.dart';
import '../../ui/features/setup_wizard/step_availability_screen.dart';
import '../../ui/features/setup_wizard/step_categories_screen.dart';
import '../../ui/features/setup_wizard/step_kyc_screen.dart';
import '../../ui/features/setup_wizard/step_preferences_screen.dart';
import '../../ui/features/setup_wizard/step_pricing_screen.dart';
import '../../ui/features/setup_wizard/step_profile_screen.dart';
import '../../ui/features/setup_wizard/step_service_area_screen.dart';
import '../../ui/features/verification/approved_screen.dart';
import '../../ui/features/verification/verification_pending_screen.dart';

final partnerRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/splash',
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(
        path: '/onboarding/:step',
        builder: (_, state) {
          final idx = (int.tryParse(state.pathParameters['step'] ?? '1') ?? 1) - 1;
          return OnboardingScreen(initialIndex: idx);
        },
      ),
      GoRoute(path: '/auth/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/auth/otp', builder: (_, _) => const OtpScreen()),
      GoRoute(path: '/setup', builder: (_, _) => const SetupIntroScreen()),
      GoRoute(path: '/setup/categories', builder: (_, _) => const StepCategoriesScreen()),
      GoRoute(path: '/setup/profile', builder: (_, _) => const StepProfileScreen()),
      GoRoute(path: '/setup/area', builder: (_, _) => const StepServiceAreaScreen()),
      GoRoute(path: '/setup/pricing', builder: (_, _) => const StepPricingScreen()),
      GoRoute(path: '/setup/preferences', builder: (_, _) => const StepPreferencesScreen()),
      GoRoute(path: '/setup/availability', builder: (_, _) => const StepAvailabilityScreen()),
      GoRoute(path: '/setup/kyc', builder: (_, _) => const StepKycScreen()),
      GoRoute(path: '/verification', builder: (_, _) => const VerificationPendingScreen()),
      GoRoute(path: '/verification/approved', builder: (_, _) => const ApprovedScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => PartnerShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/home', builder: (_, _) => const HomeTabScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/jobs', builder: (_, _) => const JobsTabScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/earnings', builder: (_, _) => const EarningsTabScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/portfolio', builder: (_, _) => const PortfolioTabScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/profile', builder: (_, _) => const ProfileTabScreen())]),
        ],
      ),
    ],
  );
});

Page<void> fadeSlidePage(Widget child, GoRouterState state) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionsBuilder: (context, animation, _, child) => FadeTransition(
      opacity: animation,
      child: child,
    ),
  );
}
