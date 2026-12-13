import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/auth_screens.dart';
import '../features/auth/onboarding_screen.dart';
import '../features/auth/splash_screen.dart';
import '../features/booking/booking_screen.dart';
import '../features/booking/confirm_pay_screens.dart';
import '../features/booking/location_screens.dart';
import '../features/discovery/discovery_screens.dart';
import '../features/home/home_screen.dart';
import '../features/messages/messages_screens.dart';
import '../features/orders/orders_screens.dart';
import '../features/partner/partner_screens.dart';
import '../features/profile/profile_screens.dart';
import '../state/providers.dart';
import 'widgets/app_shell.dart';

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

const _publicPrefixes = ['/splash', '/onboarding', '/auth'];

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final s = ref.read(sessionProvider);
      final loc = state.matchedLocation;
      final isPublic = _publicPrefixes.any(loc.startsWith);
      if (!s.loggedIn && !isPublic) return '/auth/login';
      // Logged in users never see auth/onboarding (location-permission is allowed).
      if (s.loggedIn && (loc.startsWith('/auth') || loc.startsWith('/onboarding'))) {
        // Allow the OTP/signup chain to finish its own navigation.
        return null;
      }
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(path: '/auth/login', builder: (_, _) => const LoginScreen()),
      GoRoute(
          path: '/auth/signup',
          builder: (_, s) => SignupScreen(args: s.extra as SignupArgs?)),
      GoRoute(
          path: '/auth/otp',
          redirect: (_, s) => s.extra is OtpArgs ? null : '/auth/login',
          builder: (_, s) => OtpScreen(args: s.extra as OtpArgs)),
      GoRoute(
          path: '/location-permission',
          builder: (_, _) => const LocationPermissionScreen()),

      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/works', builder: (_, _) => const WorksScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/bookings', builder: (_, _) => const OrdersScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/messages', builder: (_, _) => const MessagesScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
          ]),
        ],
      ),

      // Full-screen routes pushed above the tab shell.
      GoRoute(
          path: '/search',
          parentNavigatorKey: _rootKey,
          builder: (_, _) => const SearchScreen()),
      GoRoute(
          path: '/category/:id',
          parentNavigatorKey: _rootKey,
          builder: (_, s) => PartnerListScreen(categoryId: s.pathParameters['id'])),
      GoRoute(
          path: '/partners',
          parentNavigatorKey: _rootKey,
          builder: (_, s) => PartnerListScreen(kind: s.uri.queryParameters['kind'])),
      GoRoute(
          path: '/partners/:id',
          parentNavigatorKey: _rootKey,
          builder: (_, s) => PartnerProfileScreen(partnerId: s.pathParameters['id']!)),
      GoRoute(
          path: '/partners/:id/reviews',
          parentNavigatorKey: _rootKey,
          builder: (_, s) => ReviewsScreen(partnerId: s.pathParameters['id']!)),
      GoRoute(
          path: '/favorites',
          parentNavigatorKey: _rootKey,
          builder: (_, _) => const FavoritesScreen()),

      // Booking flow (modal stack)
      GoRoute(
          path: '/book/location',
          parentNavigatorKey: _rootKey,
          builder: (_, _) => const LocationScreen(forBooking: true)),
      GoRoute(
          path: '/book/confirm',
          parentNavigatorKey: _rootKey,
          builder: (_, _) => const ConfirmPayScreen()),
      GoRoute(
          path: '/book/request/:orderId',
          parentNavigatorKey: _rootKey,
          builder: (_, s) => RequestSentScreen(orderId: s.pathParameters['orderId']!)),
      GoRoute(
          path: '/book/:partnerId',
          parentNavigatorKey: _rootKey,
          builder: (_, s) => BookingScreen(partnerId: s.pathParameters['partnerId']!)),

      GoRoute(
          path: '/location',
          parentNavigatorKey: _rootKey,
          builder: (_, _) => const LocationScreen()),
      GoRoute(
          path: '/addresses',
          parentNavigatorKey: _rootKey,
          builder: (_, _) => const SavedAddressesScreen()),
      GoRoute(
          path: '/addresses/new',
          parentNavigatorKey: _rootKey,
          builder: (_, s) => AddAddressScreen(
              args: s.extra is AddAddressArgs
                  ? s.extra as AddAddressArgs
                  : const AddAddressArgs(lat: 12.9784, lng: 77.6408, area: 'Bengaluru'))),

      GoRoute(
          path: '/orders/:id',
          parentNavigatorKey: _rootKey,
          builder: (_, s) => OrderDetailScreen(orderId: s.pathParameters['id']!)),
      GoRoute(
          path: '/orders/:id/review',
          parentNavigatorKey: _rootKey,
          builder: (_, s) => ReviewScreen(orderId: s.pathParameters['id']!)),
      GoRoute(
          path: '/orders/:id/invoice',
          parentNavigatorKey: _rootKey,
          builder: (_, s) => InvoiceScreen(orderId: s.pathParameters['id']!)),

      GoRoute(
          path: '/messages/:id',
          parentNavigatorKey: _rootKey,
          builder: (_, s) => ChatScreen(conversationId: s.pathParameters['id']!)),
      GoRoute(
          path: '/notifications',
          parentNavigatorKey: _rootKey,
          builder: (_, _) => const NotificationsScreen()),
      GoRoute(
          path: '/profile/edit',
          parentNavigatorKey: _rootKey,
          builder: (_, _) => const EditProfileScreen()),
      GoRoute(
          path: '/payment-methods',
          parentNavigatorKey: _rootKey,
          builder: (_, _) => const PaymentMethodsScreen()),
      GoRoute(
          path: '/settings',
          parentNavigatorKey: _rootKey,
          builder: (_, _) => const SettingsScreen()),
    ],
    errorBuilder: (_, s) => Scaffold(
        body: Center(child: Text('Page not found: ${s.uri}', textAlign: TextAlign.center))),
  );
});
