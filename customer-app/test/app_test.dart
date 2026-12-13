import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zervgo_customer/app.dart';
import 'package:zervgo_customer/data/mock_backend.dart';
import 'package:zervgo_customer/data/models.dart';
import 'package:zervgo_customer/state/providers.dart';

MockBackend _backend() => MockBackend(
      categories: (jsonDecode(File('assets/data/categories.json').readAsStringSync()) as List)
          .cast<Map<String, dynamic>>()
          .map(ServiceCategory.fromJson)
          .toList(),
      latency: Duration.zero,
    );

Future<void> _pumpApp(
  WidgetTester tester,
  Map<String, Object> prefsValues, {
  bool loggedIn = false,
}) async {
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues(prefsValues);
  final prefs = await SharedPreferences.getInstance();
  final backend = _backend();
  if (loggedIn) {
    backend.restoreSession(const AppUser(
        id: 'u_demo', name: 'Aarav Mehta', phone: '+919876543210', email: 'aarav@example.com'));
  }
  await tester.pumpWidget(ProviderScope(
    retry: (_, _) => null,
    overrides: [
      sharedPrefsProvider.overrideWithValue(prefs),
      backendProvider.overrideWithValue(backend),
    ],
    child: const ZervGoApp(),
  ));
}

/// Pump several short frames (skeleton shimmers never settle).
Future<void> _settle(WidgetTester tester, {int frames = 12}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('first launch: splash → onboarding (3 slides) → login', (tester) async {
    await _pumpApp(tester, {});
    expect(find.text('Book. Track. Done.'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1600));
    await _settle(tester, frames: 3);

    expect(find.text('Find trusted professionals\nnear you'), findsNothing); // title wraps naturally
    expect(find.textContaining('Find trusted professionals'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await _settle(tester, frames: 5);
    expect(find.text('Clear hourly and daily prices'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await _settle(tester, frames: 5);
    expect(find.text('Get started'), findsOneWidget);
    await tester.tap(find.text('Get started'));
    await _settle(tester, frames: 5);

    expect(find.text('Welcome back'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('login validates the mobile number and signs in with OTP', (tester) async {
    await _pumpApp(tester, {'onboarding_seen': true});
    await tester.pump(const Duration(milliseconds: 1600));
    await _settle(tester, frames: 3);
    expect(find.text('Welcome back'), findsOneWidget);

    // Invalid number
    await tester.enterText(find.byType(TextField).first, '12345');
    await tester.tap(find.text('Send OTP'));
    await _settle(tester, frames: 3);
    expect(find.text('Enter a valid 10-digit mobile number'), findsOneWidget);

    // Valid demo number
    await tester.enterText(find.byType(TextField).first, '9876543210');
    await tester.tap(find.text('Send OTP'));
    await _settle(tester, frames: 5);
    expect(find.text('Enter the 4-digit code'), findsOneWidget);

    // Wrong code first
    for (final k in ['0', '0', '0', '0']) {
      await tester.tap(find.text(k).last);
      await tester.pump(const Duration(milliseconds: 50));
    }
    await _settle(tester, frames: 6);
    expect(find.text('Incorrect code'), findsOneWidget);

    // Correct code auto-submits
    for (final k in ['1', '2', '3', '4']) {
      await tester.tap(find.text(k).last);
      await tester.pump(const Duration(milliseconds: 50));
    }
    await _settle(tester, frames: 8);
    expect(find.text('Allow location'), findsOneWidget);
    await tester.tap(find.text('Allow location'));
    await _settle(tester, frames: 15);
    expect(find.textContaining('What service do you need'), findsOneWidget);
    await _unmount(tester);
  });

  for (final mode in ['light', 'dark']) {
    testWidgets('home renders in $mode theme with active booking and popular services',
        (tester) async {
      await _pumpApp(tester, {'onboarding_seen': true, 'theme_pref': mode}, loggedIn: true);
      await tester.pump(const Duration(milliseconds: 1600));
      await _settle(tester, frames: 15);

      expect(find.text('Popular services'), findsOneWidget);
      expect(find.text('Electrician'), findsWidgets);
      expect(find.text('Your active booking'), findsOneWidget);
      expect(find.textContaining('Stage 2 of 6'), findsOneWidget);
      // Service OTP stays hidden until stage 3.
      expect(find.text('Share Service OTP on arrival'), findsNothing);
      expect(find.text('Top rated near you'), findsOneWidget);
      await _unmount(tester);
    });
  }

  testWidgets('bottom tabs navigate: Works, Bookings, Messages, Profile', (tester) async {
    await _pumpApp(tester, {'onboarding_seen': true}, loggedIn: true);
    await tester.pump(const Duration(milliseconds: 1600));
    await _settle(tester, frames: 10);

    await tester.tap(find.text('Works').last);
    await _settle(tester, frames: 12);
    expect(find.text('All services'), findsOneWidget);

    await tester.tap(find.text('Bookings').last);
    await _settle(tester, frames: 10);
    expect(find.text('My orders'), findsOneWidget);
    expect(find.textContaining('AC repair · Ravi K.'), findsOneWidget);

    await tester.tap(find.text('Messages').last);
    await _settle(tester, frames: 10);
    expect(find.text('ZervGo Support · 24/7'), findsOneWidget);

    await tester.tap(find.text('Profile').last);
    await _settle(tester, frames: 10);
    expect(find.text('Aarav Mehta'), findsOneWidget);
    expect(find.text('Appearance'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('theme switch persists and applies immediately', (tester) async {
    await _pumpApp(tester, {'onboarding_seen': true, 'theme_pref': 'light'}, loggedIn: true);
    await tester.pump(const Duration(milliseconds: 1600));
    await _settle(tester, frames: 8);
    await tester.tap(find.text('Profile').last);
    await _settle(tester, frames: 8);
    await tester.tap(find.text('Dark'));
    await _settle(tester, frames: 8);
    final ctx = tester.element(find.text('Appearance'));
    expect(Theme.of(ctx).brightness, Brightness.dark);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('theme_pref'), 'dark');
    await _unmount(tester);
  });
}
