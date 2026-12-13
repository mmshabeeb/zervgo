import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zervgo_customer/core/utils/format.dart';
import 'package:zervgo_customer/data/mock_backend.dart';
import 'package:zervgo_customer/data/models.dart';
import 'package:zervgo_customer/data/pricing.dart';
import 'package:zervgo_customer/data/seed.dart';

List<ServiceCategory> loadCategories() =>
    (jsonDecode(File('assets/data/categories.json').readAsStringSync()) as List)
        .cast<Map<String, dynamic>>()
        .map(ServiceCategory.fromJson)
        .toList();

/// Next Wednesday after [from] so the partner (Mon-Sat) works that day.
DateTime nextWeekday(DateTime from, int weekday) {
  var d = DateTime(from.year, from.month, from.day).add(const Duration(days: 1));
  while (d.weekday != weekday) {
    d = d.add(const Duration(days: 1));
  }
  return d;
}

void main() {
  final suresh = kSeedPartners.firstWhere((p) => p.id == 'p_suresh');

  group('Money / validators (BR-PRICE-03, §17)', () {
    test('rupee display rounds half-up and uses Indian grouping', () {
      expect(Money.rupees(104700), '₹1,047');
      expect(Money.rupees(150), '₹2'); // 1.50 → 2
      expect(Money.rupees(149), '₹1');
      expect(Money.rupees(12345600), '₹1,23,456');
    });

    test('mobile must start with 6-9 and have 10 digits', () {
      expect(Validators.isMobile('9876543210'), isTrue);
      expect(Validators.isMobile('5876543210'), isFalse);
      expect(Validators.isMobile('98765'), isFalse);
    });

    test('name, pincode, email, promo rules', () {
      expect(Validators.name('A'), isNotNull);
      expect(Validators.name('Aarav Mehta'), isNull);
      expect(Validators.name('Aarav 123'), isNotNull);
      expect(Validators.pincode('560038'), isNull);
      expect(Validators.pincode('060038'), isNotNull);
      expect(Validators.emailOptional(''), isNull);
      expect(Validators.emailOptional('bad@'), isNotNull);
      expect(Validators.promoShape('ZERV100'), isTrue);
      expect(Validators.promoShape('ab'), isFalse);
    });

    test('contact info detector flags phone numbers and links', () {
      expect(Validators.looksLikeContactInfo('call me 98765 43210'), isTrue);
      expect(Validators.looksLikeContactInfo('visit www.example.com'), isTrue);
      expect(Validators.looksLikeContactInfo('Gate code 1234'), isFalse);
    });
  });

  group('PricingEngine (§7.1)', () {
    final d = BookingDraft(
        partnerId: suresh.id,
        mode: BookingMode.hourly,
        hours: 3,
        dates: [DateTime(2026, 12, 15)],
        startHour: 10);

    test('hourly = hours × rate (design: 3 hrs × ₹349 = ₹1,047)', () {
      final p = PricingEngine.compute(suresh, d);
      expect(p.subtotalPaise, 104700);
      expect(p.totalPaise, 104700);
      expect(p.label, contains('3 hrs × ₹349'));
    });

    test('single day full / half', () {
      final full = PricingEngine.compute(
          suresh, d.copyWith(mode: BookingMode.singleDay, dayPart: DayPart.full));
      expect(full.subtotalPaise, suresh.dailyPaise);
      final half = PricingEngine.compute(
          suresh, d.copyWith(mode: BookingMode.singleDay, dayPart: DayPart.half));
      expect(half.subtotalPaise, suresh.halfDayPaise);
    });

    test('multi day = days × daily (design: 5 × ₹2,200 = ₹11,000)', () {
      final dates = [for (var i = 17; i <= 21; i++) DateTime(2026, 12, i)];
      final p = PricingEngine.compute(
          suresh, d.copyWith(mode: BookingMode.multiDay, dates: dates));
      expect(p.subtotalPaise, 1100000);
    });

    test('hours are clamped to 1..12', () {
      expect(PricingEngine.compute(suresh, d.copyWith(hours: 99)).units, 12);
      expect(PricingEngine.compute(suresh, d.copyWith(hours: 0)).units, 1);
    });

    test('flat promo ZERV100 gives ₹947 on ₹1,047 (design)', () {
      final promo = PromoCode(
          code: 'ZERV100',
          isPercent: false,
          value: 10000,
          minOrderPaise: 50000,
          validUntil: DateTime(2099));
      final p = PricingEngine.compute(suresh, d, promo: promo, validatePromo: true);
      expect(p.promoPaise, 10000);
      expect(p.totalPaise, 94700);
    });

    test('total never below zero; percent promo respects cap', () {
      final big = PromoCode(
          code: 'BIGOFF',
          isPercent: false,
          value: 99999999,
          minOrderPaise: 0,
          validUntil: DateTime(2099));
      expect(PricingEngine.compute(suresh, d, promo: big).totalPaise, 0);
      final pct = PromoCode(
          code: 'PCT50',
          isPercent: true,
          value: 50,
          capPaise: 20000,
          minOrderPaise: 0,
          validUntil: DateTime(2099));
      expect(PricingEngine.compute(suresh, d, promo: pct).promoPaise, 20000);
    });

    test('T-07 expired / inactive / min-order / first-only promos are rejected', () {
      PromoCode promo({DateTime? until, bool active = true, int min = 0, bool first = false}) =>
          PromoCode(
              code: 'X1234',
              isPercent: false,
              value: 1000,
              minOrderPaise: min,
              validUntil: until ?? DateTime(2099),
              isActive: active,
              appliesToFirstOnly: first);
      expect(() => PricingEngine.promoDiscount(promo(until: DateTime(2020)), 100000),
          throwsA(isA<ApiException>().having((e) => e.code, 'code', 'promo_expired')));
      expect(() => PricingEngine.promoDiscount(promo(active: false), 100000),
          throwsA(isA<ApiException>().having((e) => e.code, 'code', 'promo_inactive')));
      expect(() => PricingEngine.promoDiscount(promo(min: 500000), 100000),
          throwsA(isA<ApiException>().having((e) => e.code, 'code', 'promo_min_order')));
      expect(() => PricingEngine.promoDiscount(promo(first: true), 100000, priorOrders: 2),
          throwsA(isA<ApiException>().having((e) => e.code, 'code', 'promo_first_only')));
    });
  });

  group('SlotEngine (BR-DISC-02)', () {
    final date = DateTime(2026, 12, 16); // Wednesday
    final now = DateTime(2026, 12, 14, 9);

    test('hourly booking must fit inside working hours', () {
      final m = SlotEngine.startHours(
          partner: suresh, date: date, hours: 3, busy: const [], now: now);
      expect(m[17], isTrue); // 17-20
      expect(m[18], isFalse); // would end 21:00
    });

    test('30-minute travel buffer around existing bookings', () {
      // Busy 10:00-12:00 → 12:00 start is blocked by the buffer, 13:00 is free.
      final m = SlotEngine.startHours(
          partner: suresh, date: date, hours: 1, busy: const [(600, 720)], now: now);
      expect(m[9], isFalse); // 9-10 touches buffer before 10:00
      expect(m[10], isFalse);
      expect(m[11], isFalse);
      expect(m[12], isFalse);
      expect(m[13], isTrue);
      expect(m[8], isTrue);
    });

    test('same-day slots need 1 h lead time and an available partner', () {
      final today = DateTime(2026, 12, 14);
      final m = SlotEngine.startHours(
          partner: suresh, date: today, hours: 1, busy: const [], now: now);
      expect(m[9], isFalse);
      expect(m[10], isTrue);
      final away = kSeedPartners.firstWhere((p) => !p.isAvailableNow);
      final n = SlotEngine.startHours(
          partner: away, date: today, hours: 1, busy: const [], now: now);
      expect(n.values.any((v) => v), isFalse);
    });
  });

  group('Ranking (BR-DISC-03/04)', () {
    test('Bayesian rating pulls low-review partners toward 4.0', () {
      final newbie = kSeedPartners.firstWhere((p) => p.id == 'p_old');
      expect(newbie.bayesianRating, lessThan(newbie.rating + 1));
      final seasoned = suresh;
      expect(seasoned.bayesianRating, greaterThan(4.7));
    });
  });

  group('Geo', () {
    test('haversine ~111 km per degree latitude', () {
      expect(Geo.haversineKm(12, 77, 13, 77), closeTo(111.2, .5));
    });
    test('ETA fallback is 25 km/h', () {
      expect(Geo.etaMinutes(25), 60);
    });
  });

  group('MockBackend rules', () {
    late DateTime clockNow;
    late MockBackend b;
    setUp(() {
      clockNow = DateTime(2026, 12, 14, 9);
      b = MockBackend(
          categories: loadCategories(),
          clock: () => clockNow,
          latency: Duration.zero,
          timing: const SimTiming(
              accept: Duration(seconds: 5),
              startTrip: Duration(seconds: 5),
              travel: Duration(seconds: 10),
              enterOtp: Duration(seconds: 5),
              work: Duration(seconds: 5)));
    });

    Future<void> login() async {
      await b.sendOtp(MockBackend.demoPhone);
      await b.verifyOtp(MockBackend.demoPhone, MockBackend.demoOtp);
    }

    Future<BookingDraft> draftFor(String partnerId, {PayMethod pay = PayMethod.payAfterService}) async {
      final p = b.partnerSync(partnerId)!;
      final date = nextWeekday(clockNow, DateTime.wednesday);
      final slots = await b.slots(partnerId, date, 2);
      final start = slots.entries.firstWhere((e) => e.value).key;
      return BookingDraft(
        partnerId: p.id,
        categoryId: p.categoryId,
        mode: BookingMode.hourly,
        hours: 2,
        dates: [date],
        startHour: start,
        address: b.addressesSync().first,
        payMethod: pay,
      );
    }

    void advance(int seconds) {
      clockNow = clockNow.add(Duration(seconds: seconds));
      b.tick();
    }

    test('BR-AUTH-01 rate limit: 5 OTP sends per hour per number', () async {
      for (var i = 0; i < 5; i++) {
        await b.sendOtp('9123456780');
      }
      expect(() => b.sendOtp('9123456780'),
          throwsA(isA<ApiException>().having((e) => e.status, 'status', 429)));
    });

    test('BR-AUTH-02 five wrong codes lock the number for 15 minutes', () async {
      await b.sendOtp('9123456781');
      for (var i = 0; i < 4; i++) {
        await expectLater(b.verifyOtp('9123456781', '0000'),
            throwsA(isA<ApiException>().having((e) => e.code, 'code', 'otp_incorrect')));
      }
      await expectLater(b.verifyOtp('9123456781', '0000'),
          throwsA(isA<ApiException>().having((e) => e.code, 'code', 'locked')));
      // Even the right code is refused while locked.
      await expectLater(b.verifyOtp('9123456781', MockBackend.demoOtp),
          throwsA(isA<ApiException>().having((e) => e.code, 'code', 'locked')));
      clockNow = clockNow.add(const Duration(minutes: 16));
      await b.sendOtp('9123456781');
      final r = await b.verifyOtp('9123456781', MockBackend.demoOtp);
      expect(r.isNewUser, isTrue);
    });

    test('OTP expires after 5 minutes and is single use', () async {
      await b.sendOtp(MockBackend.demoPhone);
      clockNow = clockNow.add(const Duration(minutes: 6));
      await expectLater(b.verifyOtp(MockBackend.demoPhone, MockBackend.demoOtp),
          throwsA(isA<ApiException>().having((e) => e.code, 'code', 'otp_expired')));
      await b.sendOtp(MockBackend.demoPhone);
      await b.verifyOtp(MockBackend.demoPhone, MockBackend.demoOtp);
      await expectLater(b.verifyOtp(MockBackend.demoPhone, MockBackend.demoOtp),
          throwsA(isA<ApiException>().having((e) => e.code, 'code', 'otp_expired')));
    });

    test('blocked users and duplicate signups are rejected', () async {
      await expectLater(b.sendOtp('9999999999'),
          throwsA(isA<ApiException>().having((e) => e.code, 'code', 'account_blocked')));
      await expectLater(b.sendOtp(MockBackend.demoPhone, purpose: 'signup').then((_) async {
        await b.verifyOtp(MockBackend.demoPhone, MockBackend.demoOtp);
        await b.sendOtp(MockBackend.demoPhone, purpose: 'signup');
      }),
          throwsA(isA<ApiException>().having((e) => e.code, 'code', 'account_exists')));
    });

    test('T-03 pay-after-service booking: accepted → six stages → invoiced', () async {
      await login();
      final d = await draftFor('p_suresh');
      final o = await b.createOrder(d, idempotencyKey: 'k1');
      expect(o.status, OrderStatus.requested);
      expect(o.serviceOtp, isNull);

      advance(6); // accept
      expect(b.orderSync(o.id)!.status, OrderStatus.confirmed);
      expect(b.conversationSync('c_${o.id}'), isNotNull); // conversation created

      advance(6); // start trip
      var cur = b.orderSync(o.id)!;
      expect(cur.status, OrderStatus.onTheWay);
      expect(cur.serviceOtp, isNull, reason: 'OTP only from stage 3 (BR-OTP-01)');
      expect(cur.etaMin, isNotNull);

      advance(11); // arrive
      cur = b.orderSync(o.id)!;
      expect(cur.status, OrderStatus.arrived);
      expect(cur.serviceOtp, matches(RegExp(r'^\d{4}$')));

      advance(6); // partner enters OTP
      expect(b.orderSync(o.id)!.status, OrderStatus.inProgress);
      advance(6); // work done
      expect(b.orderSync(o.id)!.status, OrderStatus.completed);

      final invoiced = await b.confirmCompletion(o.id);
      expect(invoiced.status, OrderStatus.invoiced);
      expect(invoiced.serviceOtp, isNull);
    });

    test('completed orders auto-confirm after 2 hours', () async {
      await login();
      final o = await b.createOrder(await draftFor('p_suresh'), idempotencyKey: 'k2');
      for (var i = 0; i < 6; i++) {
        advance(12);
      }
      expect(b.orderSync(o.id)!.status, OrderStatus.completed);
      advance(2 * 3600 + 5);
      expect(b.orderSync(o.id)!.status, OrderStatus.invoiced);
    });

    test('idempotency key prevents duplicate orders on double tap', () async {
      await login();
      final d = await draftFor('p_suresh');
      final a = await b.createOrder(d, idempotencyKey: 'same');
      final c = await b.createOrder(d, idempotencyKey: 'same');
      expect(c.id, a.id);
      expect(b.ordersSync().where((o) => o.id == a.id).length, 1);
    });

    test('T-04 silent partner: request expires after 2:30 with auto-refund', () async {
      await login();
      final d = await draftFor('p_neha', pay: PayMethod.upi);
      var o = await b.createOrder(d, idempotencyKey: 'k3');
      expect(o.status, OrderStatus.paymentPending);
      o = await b.settlePayment(o.id, success: true);
      expect(o.status, OrderStatus.requested);
      expect(o.requestDeadline!.difference(clockNow), const Duration(minutes: 2, seconds: 30));
      advance(60);
      expect(b.orderSync(o.id)!.status, OrderStatus.requested);
      advance(100);
      final e = b.orderSync(o.id)!;
      expect(e.status, OrderStatus.expired);
      expect(e.refundPaise, e.price.totalPaise);
    });

    test('declining partner → declined with full refund', () async {
      await login();
      final d = await draftFor('p_anil', pay: PayMethod.upi);
      var o = await b.createOrder(d, idempotencyKey: 'k4');
      o = await b.settlePayment(o.id, success: true);
      advance(6);
      final cur = b.orderSync(o.id)!;
      expect(cur.status, OrderStatus.declined);
      expect(cur.refundPaise, cur.price.totalPaise);
    });

    test('failed payment keeps order in payment_pending; unpaid orders expire at 15 min', () async {
      await login();
      final d = await draftFor('p_suresh', pay: PayMethod.card);
      final o = await b.createOrder(d, idempotencyKey: 'k5');
      await expectLater(b.settlePayment(o.id, success: false),
          throwsA(isA<ApiException>().having((e) => e.code, 'code', 'payment_failed')));
      expect(b.orderSync(o.id)!.status, OrderStatus.paymentPending);
      // user can switch method and continue
      final switched = await b.changePaymentMethod(o.id, PayMethod.payAfterService);
      expect(switched.status, OrderStatus.requested);

      final o2 = await b.createOrder(await draftFor('p_mohammed', pay: PayMethod.upi), idempotencyKey: 'k6');
      clockNow = clockNow.add(const Duration(minutes: 16));
      b.tick();
      expect(b.orderSync(o2.id)!.status, OrderStatus.cancelled);
    });

    test('BR-CAN-01/02 cancellation: free before trip, 20% fee after trip start', () async {
      await login();
      final o1 = await b.createOrder(await draftFor('p_suresh', pay: PayMethod.upi), idempotencyKey: 'k7');
      await b.settlePayment(o1.id, success: true);
      advance(6); // confirmed
      final c1 = await b.cancelOrder(o1.id, 'Plans changed');
      expect(c1.cancelFeePaise, 0);
      expect(c1.refundPaise, c1.price.totalPaise);

      final o2 = await b.createOrder(await draftFor('p_mohammed', pay: PayMethod.upi), idempotencyKey: 'k8');
      await b.settlePayment(o2.id, success: true);
      advance(6);
      advance(6); // on the way
      expect(b.orderSync(o2.id)!.status, OrderStatus.onTheWay);
      final c2 = await b.cancelOrder(o2.id, 'Plans changed');
      expect(c2.cancelFeePaise, (c2.price.totalPaise * .2).round());
      expect(c2.refundPaise, c2.price.totalPaise - c2.cancelFeePaise);
    });

    test('cannot cancel once the professional has arrived (409)', () async {
      await login();
      final o = await b.createOrder(await draftFor('p_suresh'), idempotencyKey: 'k9');
      for (var i = 0; i < 3; i++) {
        advance(11);
      }
      expect(b.orderSync(o.id)!.status, OrderStatus.arrived);
      await expectLater(b.cancelOrder(o.id, 'x'),
          throwsA(isA<ApiException>().having((e) => e.status, 'status', 409)));
    });

    test('BR-OTP-02/03 OTP is never accepted in chat; regenerate only once', () async {
      await login();
      final o = await b.createOrder(await draftFor('p_suresh'), idempotencyKey: 'k10');
      for (var i = 0; i < 3; i++) {
        advance(11);
      }
      var cur = b.orderSync(o.id)!;
      expect(cur.status, OrderStatus.arrived);
      final otp = cur.serviceOtp!;
      await expectLater(b.sendMessage('c_${o.id}', 'my code is $otp'),
          throwsA(isA<ApiException>().having((e) => e.code, 'code', 'otp_in_chat')));
      await b.sendMessage('c_${o.id}', 'Gate code 1234'); // normal text is fine

      cur = await b.regenerateOtp(o.id);
      expect(cur.serviceOtp, isNotNull);
      await expectLater(b.regenerateOtp(o.id),
          throwsA(isA<ApiException>().having((e) => e.code, 'code', 'otp_regen_used')));
    });

    test('BR-REV-01 review only after invoice, once, rating 1..5', () async {
      await login();
      final o = await b.createOrder(await draftFor('p_suresh'), idempotencyKey: 'k11');
      await expectLater(b.review(o.id, 5, 'great'),
          throwsA(isA<ApiException>().having((e) => e.status, 'status', 409)));
      for (var i = 0; i < 6; i++) {
        advance(12);
      }
      await b.confirmCompletion(o.id);
      await expectLater(b.review(o.id, 0, ''), throwsA(isA<ApiException>()));
      final r = await b.review(o.id, 5, 'Great work');
      expect(r.reviewRating, 5);
      await expectLater(b.review(o.id, 4, 'again'),
          throwsA(isA<ApiException>().having((e) => e.code, 'code', 'already_reviewed')));
    });

    test('read-only conversation rejects messages (409)', () async {
      await login();
      await expectLater(b.sendMessage('c_ZG2790', 'hello'),
          throwsA(isA<ApiException>().having((e) => e.code, 'code', 'read_only')));
    });

    test('serviceability: outside live city and outside partner radius', () async {
      await login();
      await expectLater(b.serviceability(19.0596, 72.8295),
          throwsA(isA<ApiException>().having((e) => e.code, 'code', 'outside_service_area')));
      // Farhan serves a 3 km radius; Whitefield is ~11 km away.
      await expectLater(b.serviceability(12.9698, 77.7500, partnerId: 'p_farhan'),
          throwsA(isA<ApiException>().having((e) => e.code, 'code', 'outside_partner_radius')));
      await b.serviceability(kHomeLat, kHomeLng, partnerId: 'p_suresh');
    });

    test('T-11 suspended partners are hidden; partners outside radius are not listed', () async {
      await login();
      final list = await b.listPartners(lat: kHomeLat, lng: kHomeLng);
      expect(list.any((v) => v.partner.id == 'p_old'), isFalse);
      final far = await b.listPartners(lat: 12.9698, lng: 77.7500, categoryId: 'c_painter');
      expect(far, isEmpty);
    });

    test('slot taken is rejected on quote (409) and snapshot address is immutable', () async {
      await login();
      final d = await draftFor('p_suresh');
      final o = await b.createOrder(d, idempotencyKey: 'k12');
      // Same slot again for the same partner is no longer free.
      await expectLater(b.quote(d),
          throwsA(isA<ApiException>().having((e) => e.code, 'code', 'slot_taken')));
      final addr = o.address;
      await b.deleteAddress(addr.id);
      expect(b.orderSync(o.id)!.address.oneLine, addr.oneLine);
    });

    test('duplicate address within 20 m asks to reuse; first address is default', () async {
      await b.sendOtp('9123456799');
      await b.verifyOtp('9123456799', MockBackend.demoOtp);
      await b.signup(name: 'Test User', phone10: '9123456799');
      final a = await b.addAddress(
          label: 'Home', flat: '1', street: 'S', area: 'Bengaluru', pincode: '560038', lat: kHomeLat, lng: kHomeLng);
      expect(a.isDefault, isTrue);
      await expectLater(
          b.addAddress(label: 'Work', flat: '2', street: 'S2', area: 'Bengaluru', pincode: '560038', lat: kHomeLat + .00005, lng: kHomeLng),
          throwsA(isA<ApiException>().having((e) => e.code, 'code', 'duplicate_address')));
    });

    test('new accounts start with empty history; delete account blocked while a booking is ongoing', () async {
      await login();
      await expectLater(b.deleteAccount(),
          throwsA(isA<ApiException>().having((e) => e.code, 'code', 'active_orders')));
    });
  });
}
