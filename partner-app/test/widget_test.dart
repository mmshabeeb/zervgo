import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zervgo_partner/core/validation/validators.dart';
import 'package:zervgo_partner/data/repositories/partner_repository.dart';
import 'package:zervgo_partner/domain/models/partner_models.dart';
import 'package:zervgo_partner/main.dart';

void main() {
  group('ZervGo Partner validators & business rules', () {
    test('validates Indian mobile numbers and Verhoeff Aadhaar checksum', () {
      expect(ZervGoValidators.isValidIndianMobile('9876543210'), isTrue);
      expect(ZervGoValidators.isValidIndianMobile('5876543210'), isFalse);
      expect(ZervGoValidators.isValidIndianMobile('98765'), isFalse);

      expect(ZervGoValidators.isValidAadhaar('234123412346'), isTrue);
      expect(ZervGoValidators.isValidAadhaar('234123412345'), isFalse);
      expect(ZervGoValidators.maskAadhaar('234123412346'), 'XXXX XXXX 2346');

      expect(ZervGoValidators.formatInr(940000), '₹9,400');
      expect(ZervGoValidators.formatInr(104700), '₹1,047');
    });

    test('enforces onboarding gate (T-01, T-02) and Service OTP lock (T-05)', () {
      final store = MockPartnerStore();
      expect(store.profile.completenessPercent, 50);
      expect(store.profile.canGoOnline, isFalse);
      expect(() => store.toggleOnline(true), throwsA(isA<PartnerException>()));

      // Complete all steps and submit KYC
      store.savePricing(store.profile.pricing);
      store.savePreferences(
        preferences: store.profile.preferences,
        workModes: store.profile.workModes,
      );
      store.saveAvailability(workingDays: store.profile.workingDays, availableNow: false);
      store.submitKyc(
        aadhaarNumber: '234123412346',
        frontUploaded: true,
        backUploaded: true,
        consent: true,
      );
      expect(store.profile.completenessPercent, 100);
      expect(store.profile.verificationStatus, PartnerVerificationStatus.inReview);
      expect(store.profile.canGoOnline, isFalse);

      // Admin approves -> partner can go online
      store.approveForDemo();
      expect(store.profile.canGoOnline, isTrue);

      // Wrong Service OTP 5 times locks entry (T-05 / BR-OTP-03)
      for (var i = 0; i < 5; i++) {
        expect(() => store.verifyServiceOtp('ZG2845', '9999'), throwsA(isA<PartnerException>()));
      }
      expect(
        () => store.verifyServiceOtp('ZG2845', '4827'),
        throwsA(predicate((e) => e.toString().contains('Locked for 10 minutes'))),
      );
    });
  });

  group('ZervGo Partner App widget flow', () {
    testWidgets('Splash -> Onboarding -> Login -> OTP -> Incomplete Home -> Verified tabs & Dark theme', (tester) async {
      await tester.pumpWidget(const ProviderScope(child: ZervGoPartnerApp()));
      expect(find.text('PARTNER'), findsOneWidget);

      // Wait for Splash auto-navigation to Onboarding 1
      await tester.pump(const Duration(milliseconds: 1000));
      await tester.pumpAndSettle();
      expect(find.text('Get jobs near you'), findsOneWidget);

      // Skip to Login
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      expect(find.text('Log in or sign up'), findsOneWidget);

      // Send OTP
      await tester.tap(find.text('Send OTP'));
      await tester.pumpAndSettle();
      expect(find.text('Enter the 4-digit code'), findsOneWidget);

      // Enter 4th digit "7" on keypad -> auto-verifies -> Setup Intro
      await tester.tap(find.text('7'));
      await tester.pumpAndSettle();
      expect(find.text('Set up your partner profile'), findsOneWidget);

      // Tap "Do it later" -> Incomplete Home (50%)
      await tester.tap(find.text('Do it later'));
      await tester.pumpAndSettle();
      expect(find.text('Job requests are locked'), findsOneWidget);

      // Scroll down to Preview Verified Partner Home
      await tester.scrollUntilVisible(
        find.text('Preview Verified Partner Home (QA Demo)'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Preview Verified Partner Home (QA Demo)'));
      await tester.pumpAndSettle();
      expect(find.text('New job request'), findsOneWidget);

      // Navigate across Bottom Navigation Tabs
      await tester.tap(find.text('Jobs'));
      await tester.pumpAndSettle();
      expect(find.text('Ongoing job'), findsOneWidget);

      await tester.tap(find.text('Earnings'));
      await tester.pumpAndSettle();
      expect(find.text('Daily earnings'), findsOneWidget);

      await tester.tap(find.text('Portfolio'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Work gallery'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Work gallery'), findsOneWidget);

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Appearance'), findsOneWidget);

      // Switch to Dark theme (T-12)
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(find.text('Dark theme'), findsOneWidget);
    });
  });
}
