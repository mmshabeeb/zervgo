import 'dart:math' as math;

import '../core/utils/format.dart';
import 'models.dart';
import 'pricing.dart';
import 'seed.dart';

/// Demo-speed timings for the simulated professional (real values would come
/// from the partner's actions). Everything is overridable in tests.
class SimTiming {
  const SimTiming({
    this.accept = const Duration(seconds: 6),
    this.startTrip = const Duration(seconds: 8),
    this.travel = const Duration(seconds: 24),
    this.enterOtp = const Duration(seconds: 18),
    this.work = const Duration(seconds: 25),
    this.requestWindow = const Duration(minutes: 2, seconds: 30),
    this.autoConfirm = const Duration(hours: 2),
    this.paymentExpiry = const Duration(minutes: 15),
  });
  final Duration accept;
  final Duration startTrip;
  final Duration travel;
  final Duration enterOtp;
  final Duration work;
  final Duration requestWindow; // BR timer: 2:30
  final Duration autoConfirm; // 2 h
  final Duration paymentExpiry; // 15 min
}

typedef Clock = DateTime Function();

class AuthResult {
  const AuthResult(this.isNewUser, this.user);
  final bool isNewUser;
  final AppUser? user;
}

class HomeData {
  const HomeData(
      {required this.categories,
      required this.activeOrder,
      required this.topRated,
      required this.unread});
  final List<ServiceCategory> categories;
  final Order? activeOrder;
  final List<PartnerView> topRated;
  final int unread;
}

enum PartnerSort { recommended, nearest, rating, priceLow, experience }

class SearchResults {
  const SearchResults(this.categories, this.partners);
  final List<ServiceCategory> categories;
  final List<PartnerView> partners;
}

/// In-memory stand-in for the NestJS API. All business rules from
/// `Documentation/ZervGo_Platform_Workflows_and_Logic.pdf` live here (server is
/// the source of truth); the app only renders and sends intents.
class MockBackend {
  MockBackend({
    required this.categories,
    Clock? clock,
    this.timing = const SimTiming(),
    this.latency = const Duration(milliseconds: 350),
  }) : _clock = clock ?? DateTime.now {
    _partners = [...kSeedPartners];
    _promos = [
      PromoCode(
        code: 'ZERV100',
        isPercent: false,
        value: 10000,
        minOrderPaise: 50000,
        validUntil: DateTime(2099, 12, 31),
        appliesToFirstOnly: false,
      ),
      PromoCode(
        code: 'WELCOME20',
        isPercent: true,
        value: 20,
        capPaise: 30000,
        minOrderPaise: 30000,
        validUntil: DateTime(2099, 12, 31),
        appliesToFirstOnly: true,
      ),
      PromoCode(
        code: 'OLDCODE',
        isPercent: false,
        value: 5000,
        minOrderPaise: 0,
        validUntil: DateTime(2020, 1, 1),
      ),
    ];
  }

  final List<ServiceCategory> categories;
  final SimTiming timing;
  final Duration latency;
  final Clock _clock;

  DateTime get now => _clock();
  Future<void> _lag() => Future<void>.delayed(latency);

  late List<Partner> _partners;
  late List<PromoCode> _promos;

  // ---- state ---------------------------------------------------------------
  AppUser? _user;
  final List<Address> _addresses = [];
  final Set<String> _favorites = {};
  final List<Order> _orders = [];
  final List<Conversation> _conversations = [];
  final List<NotificationItem> _notifications = [];
  final Map<String, String> _otps = {}; // orderId -> plain OTP (hash in prod)
  final Map<String, DateTime> _due = {}; // orderId -> next simulated step
  final Map<String, int> _otpAttempts = {};
  final Map<String, String> _idempotency = {};
  final Map<String, int> _reviewsByOrder = {};
  final List<_PendingReply> _replies = [];
  int _orderSeq = 2845;
  int _idSeq = 100;
  String _id(String p) => '${p}_${_idSeq++}';

  // ---- auth ---------------------------------------------------------------
  final Map<String, List<DateTime>> _otpSends = {};
  final Map<String, int> _wrongAttempts = {};
  final Map<String, DateTime> _lockedUntil = {};
  final Map<String, DateTime> _otpIssuedAt = {};
  final Map<String, AppUser> _registered = {};
  final Set<String> blockedNumbers = {'9999999999'};

  /// Demo OTP accepted by the mock SMS provider.
  static const demoOtp = '1234';
  static const demoPhone = '9876543210';

  AppUser? get currentUser => _user;

  /// Restore a previously stored session (profile fields only; the mock keeps
  /// no server-side data across launches except the demo account).
  void restoreSession(AppUser u) {
    _registered[u.phone] = u;
    _user = u;
    _seedFor(u);
  }

  Future<void> sendOtp(String phone10, {String purpose = 'login'}) async {
    await _lag();
    if (!Validators.isMobile(phone10)) {
      throw const ApiException('invalid_phone',
          'Enter a valid 10-digit mobile number.', status: 400);
    }
    if (blockedNumbers.contains(phone10)) {
      throw const ApiException(
          'account_blocked', 'Account blocked, contact support.',
          status: 403);
    }
    final e164 = '+91$phone10';
    if (purpose == 'signup' && _registered.containsKey(e164)) {
      throw const ApiException(
          'account_exists', 'Account exists, log in instead.',
          status: 409);
    }
    final lock = _lockedUntil[phone10];
    if (lock != null && now.isBefore(lock)) {
      throw ApiException('locked',
          'Too many wrong attempts. Try again in ${lock.difference(now).inMinutes + 1} min.',
          status: 429);
    }
    final sends = _otpSends.putIfAbsent(phone10, () => []);
    sends.removeWhere((t) => now.difference(t) > const Duration(hours: 1));
    if (sends.length >= 5) {
      final wait =
          const Duration(hours: 1) - now.difference(sends.first); // BR-AUTH-01
      throw ApiException('rate_limited',
          'Too many OTP requests. Try again in ${wait.inMinutes + 1} min.',
          status: 429);
    }
    sends.add(now);
    _otpIssuedAt[phone10] = now;
  }

  Future<AuthResult> verifyOtp(String phone10, String code) async {
    await _lag();
    final lock = _lockedUntil[phone10];
    if (lock != null && now.isBefore(lock)) {
      throw ApiException('locked',
          'Too many wrong attempts. Try again in ${lock.difference(now).inMinutes + 1} min.',
          status: 429);
    }
    final issued = _otpIssuedAt[phone10];
    if (issued == null || now.difference(issued) > const Duration(minutes: 5)) {
      throw const ApiException(
          'otp_expired', 'This code has expired. Request a new one.');
    }
    if (code != demoOtp) {
      final n = (_wrongAttempts[phone10] ?? 0) + 1;
      _wrongAttempts[phone10] = n;
      if (n >= 5) {
        // BR-AUTH-02: 5 wrong attempts lock the number for 15 minutes.
        _lockedUntil[phone10] = now.add(const Duration(minutes: 15));
        _wrongAttempts[phone10] = 0;
        throw const ApiException(
            'locked', 'Too many wrong attempts. Try again in 15 min.',
            status: 429);
      }
      throw ApiException('otp_incorrect', 'Incorrect code',
          status: 400, );
    }
    _wrongAttempts[phone10] = 0;
    _otpIssuedAt.remove(phone10); // single-use
    final e164 = '+91$phone10';
    final existing = _registered[e164];
    if (existing != null) {
      _user = existing;
      _seedFor(existing);
      return AuthResult(false, existing);
    }
    if (phone10 == demoPhone) {
      final u = AppUser(
          id: 'u_demo',
          name: 'Aarav Mehta',
          phone: e164,
          email: 'aarav@example.com');
      _registered[e164] = u;
      _user = u;
      _seedFor(u);
      return AuthResult(false, u);
    }
    return const AuthResult(true, null);
  }

  Future<AppUser> signup(
      {required String name, required String phone10, String email = ''}) async {
    await _lag();
    final e164 = '+91$phone10';
    if (_registered.containsKey(e164)) {
      throw const ApiException(
          'account_exists', 'Account exists, log in instead.',
          status: 409);
    }
    final nameErr = Validators.name(name);
    if (nameErr != null) throw ApiException('invalid_name', nameErr, status: 400);
    final u = AppUser(id: _id('u'), name: name.trim(), phone: e164, email: email.trim());
    _registered[e164] = u;
    _user = u;
    return u;
  }

  /// Google / Apple: the ID token is verified server-side. A phone number is
  /// mandatory (BR-AUTH-04), so mock social accounts are always "new".
  Future<AuthResult> social(String provider) async {
    await _lag();
    return const AuthResult(true, null);
  }

  void logout() {
    _user = null;
    _addresses.clear();
    _orders.clear();
    _conversations.clear();
    _favorites.clear();
    _notifications.clear();
    _otps.clear();
    _due.clear();
    _replies.clear();
  }

  Future<void> deleteAccount() async {
    await _lag();
    if (_orders.any((o) => o.status.isOngoing)) {
      throw const ApiException('active_orders',
          'You have an ongoing booking. Complete or cancel it before deleting your account.');
    }
    if (_user != null) _registered.remove(_user!.phone);
    logout();
  }

  Future<AppUser> updateProfile({String? name, String? email}) async {
    await _lag();
    if (name != null) {
      final err = Validators.name(name);
      if (err != null) throw ApiException('invalid_name', err, status: 400);
    }
    if (email != null) {
      final err = Validators.emailOptional(email);
      if (err != null) throw ApiException('invalid_email', err, status: 400);
    }
    final u = _user!.copyWith(name: name?.trim(), email: email?.trim());
    _user = u;
    _registered[u.phone] = u;
    return u;
  }

  // ---- seeding for the demo account ---------------------------------------
  void _seedFor(AppUser u) {
    if (_addresses.isNotEmpty || _orders.isNotEmpty) return;
    if (u.phone != '+91$demoPhone') return;
    _addresses.addAll(const [
      Address(
          id: 'a_home',
          label: 'Home',
          flat: 'Flat 402, Sunrise Apartments',
          street: '12th Main Road, Indiranagar',
          area: 'Bengaluru',
          pincode: '560038',
          landmark: 'Near Metro Station',
          lat: kHomeLat,
          lng: kHomeLng,
          isDefault: true),
      Address(
          id: 'a_work',
          label: 'Work',
          flat: 'Prestige Tech Park',
          street: 'Marathahalli',
          area: 'Bengaluru',
          pincode: '560037',
          lat: 12.9569,
          lng: 77.7011),
    ]);
    _favorites.addAll(['p_suresh', 'p_ravi', 'p_meena', 'p_anil']);
    final t = now;
    final home = _addresses.first;
    PriceBreakdown pb(String label, int unit, int units) => PriceBreakdown(
        label: '$label (service charges included)',
        unitPaise: unit,
        units: units,
        subtotalPaise: unit * units);

    // Active order (stage 2: on the way) â€” matches the "Your active booking" card.
    final startH = t.hour.clamp(8, 19);
    final active = Order(
      id: 'ZG2841',
      partnerId: 'p_ravi',
      partnerName: 'Ravi Kumar',
      categoryId: 'c_ac',
      serviceName: 'AC repair',
      mode: BookingMode.hourly,
      dates: [DateTime(t.year, t.month, t.day)],
      startHour: startH,
      hours: 2,
      notes: 'Split AC in the bedroom is leaking water.',
      address: home,
      price: pb('2 hrs Ã— ${Money.rupees(39900)}', 39900, 2),
      payMethod: PayMethod.upi,
      status: OrderStatus.onTheWay,
      createdAt: t.subtract(const Duration(hours: 2)),
      paymentPaid: true,
      etaMin: 12,
      events: [
        OrderEvent(OrderStatus.requested, t.subtract(const Duration(minutes: 50))),
        OrderEvent(OrderStatus.confirmed, t.subtract(const Duration(minutes: 47))),
        OrderEvent(OrderStatus.onTheWay, t.subtract(const Duration(minutes: 6))),
      ],
    );
    _orders.add(active);
    _otps[active.id] = '4827';
    _due[active.id] = t.add(timing.travel);

    _orders.add(Order(
      id: 'ZG2790',
      partnerId: 'p_suresh',
      partnerName: 'Suresh Kumar',
      categoryId: 'c_electrician',
      serviceName: 'Electrician',
      mode: BookingMode.hourly,
      dates: [DateTime(t.year, t.month, t.day).subtract(const Duration(days: 16))],
      startHour: 10,
      hours: 2,
      notes: '',
      address: home,
      price: pb('2 hrs Ã— ${Money.rupees(34900)}', 34900, 2),
      payMethod: PayMethod.upi,
      status: OrderStatus.invoiced,
      createdAt: t.subtract(const Duration(days: 17)),
      paymentPaid: true,
      completionConfirmed: true,
      reviewRating: 5,
      reviewText: 'Quick and neat work.',
      events: [
        OrderEvent(OrderStatus.invoiced, t.subtract(const Duration(days: 16))),
      ],
    ));
    _orders.add(Order(
      id: 'ZG2755',
      partnerId: 'p_meena',
      partnerName: 'Meena Devi',
      categoryId: 'c_cleaner',
      serviceName: 'House cleaner',
      mode: BookingMode.hourly,
      dates: [DateTime(t.year, t.month, t.day).subtract(const Duration(days: 32))],
      startHour: 9,
      hours: 6,
      notes: '',
      address: home,
      price: pb('6 hrs Ã— ${Money.rupees(19900)}', 19900, 6),
      payMethod: PayMethod.payAfterService,
      status: OrderStatus.invoiced,
      createdAt: t.subtract(const Duration(days: 33)),
      paymentPaid: true,
      completionConfirmed: true,
      events: [
        OrderEvent(OrderStatus.invoiced, t.subtract(const Duration(days: 32))),
      ],
    ));
    _orders.add(Order(
      id: 'ZG2701',
      partnerId: 'p_mohammed',
      partnerName: 'Mohammed Ali',
      categoryId: 'c_plumber',
      serviceName: 'Plumber',
      mode: BookingMode.hourly,
      dates: [DateTime(t.year, t.month, t.day).subtract(const Duration(days: 45))],
      startHour: 15,
      hours: 1,
      notes: '',
      address: home,
      price: pb('1 hr Ã— ${Money.rupees(29900)}', 29900, 1),
      payMethod: PayMethod.upi,
      status: OrderStatus.cancelled,
      createdAt: t.subtract(const Duration(days: 46)),
      paymentPaid: true,
      refundPaise: 29900,
      cancelledBy: 'customer',
      cancelReason: 'Plans changed',
      events: [
        OrderEvent(OrderStatus.cancelled, t.subtract(const Duration(days: 46))),
      ],
    ));

    _conversations.addAll([
      Conversation(
        id: 'support',
        title: 'ZervGo Support',
        subtitle: '24/7',
        isSupport: true,
        unread: 1,
        messages: [
          ChatMessage(
              id: 'm_s1',
              fromMe: false,
              text: 'Hi ${u.name.split(' ').first}, how can we help?',
              at: t.subtract(const Duration(minutes: 1))),
        ],
      ),
      Conversation(
        id: 'c_ZG2841',
        title: 'Ravi Kumar',
        subtitle: 'AC repair',
        orderId: 'ZG2841',
        partnerId: 'p_ravi',
        unread: 2,
        messages: [
          ChatMessage(
              id: 'm_r1',
              fromMe: true,
              text: 'Hi Ravi, the AC is in the bedroom, flat 402.',
              at: t.subtract(const Duration(minutes: 20))),
          ChatMessage(
              id: 'm_r2',
              fromMe: false,
              text: 'Sure sir. I am on my way, 10 minutes.',
              at: t.subtract(const Duration(minutes: 5))),
          ChatMessage(
              id: 'm_r3',
              fromMe: false,
              text: 'Please share the Service OTP when I arrive.',
              at: t.subtract(const Duration(minutes: 2))),
        ],
      ),
      Conversation(
        id: 'c_ZG2790',
        title: 'Suresh Kumar',
        subtitle: 'Electrician',
        orderId: 'ZG2790',
        partnerId: 'p_suresh',
        readOnly: true,
        messages: [
          ChatMessage(
              id: 'm_x1',
              fromMe: false,
              text: 'Work completed. Thank you!',
              at: t.subtract(const Duration(days: 16))),
        ],
      ),
    ]);
    _notifications.addAll([
      NotificationItem(
          id: 'n1',
          title: 'Professional is on the way',
          body: 'Ravi K. is arriving in about 12 min.',
          at: t.subtract(const Duration(minutes: 6)),
          deepLink: 'zervgo://orders/ZG2841'),
      NotificationItem(
          id: 'n2',
          title: 'Booking confirmed',
          body: 'Ravi K. accepted your AC repair request.',
          at: t.subtract(const Duration(minutes: 47)),
          deepLink: 'zervgo://orders/ZG2841',
          read: true),
    ]);
  }

  // ---- catalogue / discovery ------------------------------------------------
  Future<List<ServiceCategory>> getCategories() async {
    await _lag();
    return categories.where((c) => c.isActive).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  }

  ServiceCategory? categoryById(String id) {
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  PartnerView _view(Partner p, double lat, double lng) {
    final km = Geo.haversineKm(lat, lng, p.lat, p.lng);
    final inRange = km <= p.radiusKm; // BR-DISC-01
    final distScore = (1 - km / p.radiusKm).clamp(0.0, 1.0);
    final ratingScore = p.bayesianRating / 5;
    final respScore = 1 - math.min(p.medianResponseSec / 150, 1);
    // BR-DISC-03 Recommended score.
    final score = .35 * distScore +
        .30 * ratingScore +
        .15 * p.completionRate +
        .10 * respScore +
        .10 * (p.isFeatured ? 1 : 0);
    return PartnerView(
        partner: p,
        distanceKm: km,
        etaMin: Geo.etaMinutes(km) + 8,
        inRange: inRange,
        score: score);
  }

  bool _eligible(Partner p) => !p.suspended && p.verified;

  Future<HomeData> home(double lat, double lng) async {
    await _lag();
    final cats = await _catsNoLag();
    final top = _topRated(lat, lng).take(5).toList();
    final active = _orders.where((o) => o.status.isActive).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return HomeData(
      categories: cats,
      activeOrder: active.isEmpty ? null : _publicOrder(active.last),
      topRated: top,
      unread: unreadCount,
    );
  }

  Future<List<ServiceCategory>> _catsNoLag() async => categories
      .where((c) => c.isActive)
      .toList()
    ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

  /// Top rated (BR-DISC-05): rating >= 4.5 with >= 10 reviews, within 25 km.
  List<PartnerView> _topRated(double lat, double lng) {
    final list = _partners
        .where(_eligible)
        .where((p) => p.rating >= 4.5 && p.reviewCount >= 10)
        .map((p) => _view(p, lat, lng))
        .where((v) => v.distanceKm <= 25 && v.inRange)
        .toList()
      ..sort((a, b) =>
          b.partner.bayesianRating.compareTo(a.partner.bayesianRating));
    return list;
  }

  Future<List<PartnerView>> featured(double lat, double lng) async {
    await _lag();
    return _partners
        .where(_eligible)
        .where((p) => p.isFeatured)
        .map((p) => _view(p, lat, lng))
        .where((v) => v.inRange)
        .toList();
  }

  Future<List<PartnerView>> topRated(double lat, double lng) async {
    await _lag();
    return _topRated(lat, lng);
  }

  Future<List<PartnerView>> listPartners({
    required double lat,
    required double lng,
    String? categoryId,
    PartnerSort sort = PartnerSort.recommended,
    bool availableNow = false,
    double? maxDistanceKm,
    double? minRating,
    int? maxHourlyPaise,
    String? query,
  }) async {
    await _lag();
    var list = _partners
        .where(_eligible)
        .where((p) => categoryId == null || p.categoryId == categoryId)
        .map((p) => _view(p, lat, lng))
        .where((v) => v.inRange)
        .toList();
    if (availableNow) list = list.where((v) => v.partner.isAvailableNow).toList();
    if (maxDistanceKm != null) {
      list = list.where((v) => v.distanceKm <= maxDistanceKm).toList();
    }
    if (minRating != null) {
      list = list.where((v) => v.partner.rating >= minRating).toList();
    }
    if (maxHourlyPaise != null) {
      list = list.where((v) => v.partner.hourlyPaise <= maxHourlyPaise).toList();
    }
    if (query != null && query.trim().isNotEmpty) {
      final q = query.toLowerCase();
      list = list
          .where((v) =>
              v.partner.name.toLowerCase().contains(q) ||
              v.partner.skillLabel.toLowerCase().contains(q))
          .toList();
    }
    int cmp(PartnerView a, PartnerView b) => switch (sort) {
          PartnerSort.recommended => b.score.compareTo(a.score),
          PartnerSort.nearest => a.distanceKm.compareTo(b.distanceKm),
          PartnerSort.rating =>
            b.partner.bayesianRating.compareTo(a.partner.bayesianRating),
          PartnerSort.priceLow =>
            a.partner.hourlyPaise.compareTo(b.partner.hourlyPaise),
          PartnerSort.experience => b.partner.years.compareTo(a.partner.years),
        };
    list.sort(cmp);
    return list;
  }

  /// Number of eligible partners per category near the customer (for the
  /// muted "Notify me" state on empty categories).
  Future<Map<String, int>> categoryCounts(double lat, double lng) async {
    final m = <String, int>{};
    for (final p in _partners.where(_eligible)) {
      if (_view(p, lat, lng).inRange) {
        m[p.categoryId] = (m[p.categoryId] ?? 0) + 1;
      }
    }
    return m;
  }

  Future<PartnerView> partner(String id, double lat, double lng) async {
    await _lag();
    final p = _partners.where((e) => e.id == id).firstOrNull;
    if (p == null) {
      throw const ApiException('not_found', 'Professional not found.', status: 404);
    }
    return _view(p, lat, lng);
  }

  Future<List<Review>> reviews(String partnerId) async {
    await _lag();
    return seedReviews(partnerId);
  }

  Future<SearchResults> search(String q, double lat, double lng) async {
    await _lag();
    final s = q.trim().toLowerCase();
    if (s.isEmpty) return const SearchResults([], []);
    final cats = categories
        .where((c) => c.isActive && c.name.toLowerCase().contains(s))
        .toList();
    final partners = _partners
        .where(_eligible)
        .where((p) =>
            p.name.toLowerCase().contains(s) ||
            p.skillLabel.toLowerCase().contains(s))
        .map((p) => _view(p, lat, lng))
        .where((v) => v.inRange)
        .toList()
      ..sort((a, b) => b.score.compareTo(a.score));
    return SearchResults(cats, partners);
  }

  // ---- availability ---------------------------------------------------------
  /// Busy windows of a partner on a date, in minutes-of-day. Deterministic
  /// per partner+date, plus the customer's own live orders with that partner.
  List<(int, int)> _busy(Partner p, DateTime date) {
    final seed = p.id.hashCode ^ (date.year * 372 + date.month * 31 + date.day);
    final r = math.Random(seed);
    final out = <(int, int)>[];
    if (r.nextInt(10) < 4) {
      final s = 10 + r.nextInt(5);
      out.add((s * 60, (s + 2 + r.nextInt(2)) * 60));
    }
    for (final o in _orders) {
      if (o.partnerId == p.id &&
          (o.status.isActive || o.status == OrderStatus.requested) &&
          o.dates.any((d) => _sameDay(d, date))) {
        out.add((o.startHour * 60, (o.startHour + o.hours) * 60));
      }
    }
    return out;
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<Map<int, bool>> slots(String partnerId, DateTime date, int hours) async {
    await _lag();
    final p = _partners.firstWhere((e) => e.id == partnerId);
    if (!p.workingDays.contains(date.weekday)) {
      return {};
    }
    return SlotEngine.startHours(
        partner: p, date: date, hours: hours, busy: _busy(p, date), now: now);
  }

  /// Dates on which the partner is *not* bookable (non-working or fully busy).
  bool dayBookable(Partner p, DateTime date) {
    final d0 = DateTime(now.year, now.month, now.day);
    if (date.isBefore(d0)) return false;
    return p.workingDays.contains(date.weekday);
  }

  // ---- addresses / serviceability ------------------------------------------
  List<Address> addressesSync() => List.unmodifiable(_addresses);

  Future<Address> addAddress({
    required String label,
    required String flat,
    required String street,
    required String area,
    required String pincode,
    String landmark = '',
    required double lat,
    required double lng,
    bool ignoreDuplicate = false,
  }) async {
    await _lag();
    if (flat.trim().isEmpty ||
        street.trim().isEmpty ||
        area.trim().isEmpty) {
      throw const ApiException('invalid_address',
          'Flat, street and area are required.', status: 400);
    }
    final pinErr = Validators.pincode(pincode);
    if (pinErr != null) throw ApiException('invalid_pincode', pinErr, status: 400);
    if (!ignoreDuplicate) {
      for (final a in _addresses) {
        if (Geo.haversineKm(a.lat, a.lng, lat, lng) * 1000 < 20) {
          throw ApiException('duplicate_address',
              'You already saved "${a.label}" within 20 m of this pin.',
              status: 409);
        }
      }
    }
    final a = Address(
      id: _id('a'),
      label: label,
      flat: flat.trim(),
      street: street.trim(),
      area: area.trim(),
      pincode: pincode.trim(),
      landmark: landmark.trim(),
      lat: lat,
      lng: lng,
      isDefault: _addresses.isEmpty,
    );
    _addresses.add(a);
    return a;
  }

  Future<void> setDefaultAddress(String id) async {
    await _lag();
    for (var i = 0; i < _addresses.length; i++) {
      _addresses[i] = _addresses[i].copyWith(isDefault: _addresses[i].id == id);
    }
  }

  Future<void> deleteAddress(String id) async {
    await _lag();
    final wasDefault = _addresses.firstWhere((a) => a.id == id).isDefault;
    _addresses.removeWhere((a) => a.id == id);
    if (wasDefault && _addresses.isNotEmpty) {
      _addresses[0] = _addresses[0].copyWith(isDefault: true);
    }
  }

  /// POST /v1/serviceability â€” inside a live service area AND inside the
  /// partner's radius.
  Future<void> serviceability(double lat, double lng, {String? partnerId}) async {
    await _lag();
    final place = _nearestPlace(lat, lng);
    final distToPlace = Geo.haversineKm(lat, lng, place.lat, place.lng);
    if (!place.live || distToPlace > 12) {
      throw const ApiException('outside_service_area',
          'We do not serve this area yet.');
    }
    if (partnerId != null) {
      final p = _partners.firstWhere((e) => e.id == partnerId);
      if (Geo.haversineKm(lat, lng, p.lat, p.lng) > p.radiusKm) {
        throw const ApiException('outside_partner_radius',
            'This professional does not serve the selected location.');
      }
    }
  }

  MockPlace _nearestPlace(double lat, double lng) {
    MockPlace best = kPlaces.first;
    var bd = double.infinity;
    for (final p in kPlaces) {
      final d = Geo.haversineKm(lat, lng, p.lat, p.lng);
      if (d < bd) {
        bd = d;
        best = p;
      }
    }
    return best;
  }

  /// Reverse geocoder used by the draggable pin.
  Future<MockPlace> reverseGeocode(double lat, double lng) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    return _nearestPlace(lat, lng);
  }

  List<MockPlace> placesAutocomplete(String q) {
    final s = q.trim().toLowerCase();
    if (s.isEmpty) return const [];
    return kPlaces
        .where((p) =>
            p.name.toLowerCase().contains(s) || p.area.toLowerCase().contains(s))
        .toList();
  }

  // ---- favourites -----------------------------------------------------------
  Set<String> get favoriteIds => Set.unmodifiable(_favorites);

  Future<void> setFavorite(String partnerId, bool on) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    on ? _favorites.add(partnerId) : _favorites.remove(partnerId);
  }

  Future<List<Partner>> favoritePartners() async {
    await _lag();
    return _partners.where((p) => _favorites.contains(p.id)).toList();
  }

  Partner? partnerSync(String id) =>
      _partners.where((p) => p.id == id).firstOrNull;

  // ---- pricing / promo -------------------------------------------------------
  int get _priorOrders =>
      _orders.where((o) => o.status != OrderStatus.cancelled && o.status != OrderStatus.expired && o.status != OrderStatus.declined).length;

  PromoCode? _promo(String code) => _promos
      .where((p) => p.code.toLowerCase() == code.trim().toLowerCase())
      .firstOrNull;

  /// POST /v1/bookings/draft â€” validates and recomputes the price (BR-PRICE-01).
  Future<PriceBreakdown> quote(BookingDraft d, {bool validatePromo = true}) async {
    await _lag();
    return _quoteSync(d, validatePromo: validatePromo);
  }

  PriceBreakdown _quoteSync(BookingDraft d, {bool validatePromo = true}) {
    final p = _partners.where((e) => e.id == d.partnerId).firstOrNull;
    if (p == null || p.suspended) {
      throw const ApiException(
          'partner_unavailable', 'This professional is no longer available.',
          status: 409);
    }
    _validateDraft(p, d);
    PromoCode? promo;
    if (d.promoCode != null && d.promoCode!.trim().isNotEmpty) {
      promo = _promo(d.promoCode!);
      if (promo == null) {
        throw const ApiException('promo_invalid', 'This promo code is not valid.');
      }
    }
    return PricingEngine.compute(p, d,
        promo: promo, validatePromo: validatePromo, priorOrders: _priorOrders, now: now);
  }

  void _validateDraft(Partner p, BookingDraft d) {
    if (d.dates.isEmpty) {
      throw const ApiException('no_date', 'Choose a date.', status: 400);
    }
    if (d.notes.length > 300) {
      throw const ApiException(
          'notes_too_long', 'Notes can be up to 300 characters.', status: 400);
    }
    if (d.mode == BookingMode.hourly && (d.hours < 1 || d.hours > 12)) {
      throw const ApiException('invalid_hours', 'Choose 1 to 12 hours.', status: 400);
    }
    if (d.mode == BookingMode.multiDay && d.dates.length > PricingEngine.maxDays) {
      throw const ApiException(
          'too_many_days', 'You can book up to 30 days at a time.', status: 400);
    }
    for (final date in d.dates) {
      if (!dayBookable(p, date)) {
        throw ApiException('day_unavailable',
            '${p.name} is not available on ${Fmt.day(date)}.');
      }
    }
    if (d.startHour == null) {
      throw const ApiException('no_start', 'Choose a start time.', status: 400);
    }
    final span = switch (d.mode) {
      BookingMode.hourly => d.hours,
      BookingMode.singleDay =>
        d.dayPart == DayPart.half ? PricingEngine.halfDayHours : PricingEngine.fullDayHours,
      BookingMode.multiDay => PricingEngine.fullDayHours,
    };
    for (final date in d.dates) {
      final free = SlotEngine.startHours(
          partner: p, date: date, hours: span, busy: _busy(p, date), now: now);
      if (free[d.startHour] != true) {
        throw const ApiException(
            'slot_taken', 'Slot no longer available. Please pick another time.',
            status: 409);
      }
    }
  }

  Future<int> validatePromo(String code, BookingDraft d) async {
    await _lag();
    if (!Validators.promoShape(code)) {
      throw const ApiException(
          'promo_invalid', 'Promo codes are 4 to 16 letters or numbers.');
    }
    final promo = _promo(code);
    if (promo == null) {
      throw const ApiException('promo_invalid', 'This promo code is not valid.');
    }
    final p = _partners.firstWhere((e) => e.id == d.partnerId);
    final base = PricingEngine.compute(p, d.copyWith(clearPromo: true));
    return PricingEngine.promoDiscount(promo, base.subtotalPaise,
        categoryId: d.categoryId, priorOrders: _priorOrders, now: now);
  }

  // ---- orders ----------------------------------------------------------------
  Order _publicOrder(Order o) =>
      o.stage >= 3 && o.stage <= 5 ? o.copyWith(serviceOtp: _otps[o.id]) : o.copyWith(clearOtp: true);

  Future<List<Order>> orders() async {
    await _lag();
    return ordersSync();
  }

  List<Order> ordersSync() =>
      _orders.map(_publicOrder).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  Order? orderSync(String id) =>
      _orders.where((o) => o.id == id).map(_publicOrder).firstOrNull;

  /// POST /v1/orders (Idempotency-Key required).
  Future<Order> createOrder(BookingDraft d, {required String idempotencyKey}) async {
    await _lag();
    final prior = _idempotency[idempotencyKey];
    if (prior != null) return orderSync(prior)!;
    final p = _partners.where((e) => e.id == d.partnerId).firstOrNull;
    if (p == null || p.suspended) {
      throw const ApiException(
          'partner_unavailable', 'This professional is no longer available.',
          status: 409);
    }
    if (d.address == null) {
      throw const ApiException('no_address', 'Choose a service address.', status: 400);
    }
    await serviceability(d.address!.lat, d.address!.lng, partnerId: p.id);
    final price = _quoteSync(d);
    final cat = categoryById(p.categoryId);
    final prepaid = d.payMethod != PayMethod.payAfterService;
    final id = 'ZG${_orderSeq++}';
    final t = now;
    final order = Order(
      id: id,
      partnerId: p.id,
      partnerName: p.name,
      categoryId: p.categoryId,
      serviceName: cat?.name ?? p.skillLabel,
      mode: d.mode,
      dates: d.mode == BookingMode.multiDay
          ? (List.of(d.dates)..sort())
          : [d.dates.first],
      startHour: d.startHour!,
      hours: switch (d.mode) {
        BookingMode.hourly => d.hours,
        BookingMode.singleDay =>
          d.dayPart == DayPart.half ? PricingEngine.halfDayHours : PricingEngine.fullDayHours,
        BookingMode.multiDay => PricingEngine.fullDayHours,
      },
      notes: d.notes.trim(),
      address: d.address!, // immutable snapshot
      price: price,
      payMethod: d.payMethod,
      status: prepaid ? OrderStatus.paymentPending : OrderStatus.requested,
      createdAt: t,
      etaMin: null,
      events: [
        OrderEvent(prepaid ? OrderStatus.paymentPending : OrderStatus.requested, t)
      ],
      requestDeadline: prepaid ? null : t.add(timing.requestWindow),
    );
    _orders.add(order);
    _idempotency[idempotencyKey] = id;
    if (!prepaid) {
      _due[id] = t.add(timing.accept);
    } else {
      _due[id] = t.add(timing.paymentExpiry);
    }
    return _publicOrder(order);
  }

  /// Gateway webhook `payment.captured` / failure, simulated by the mock
  /// payment sheet.
  Future<Order> settlePayment(String orderId, {required bool success}) async {
    await _lag();
    final o = _orders.firstWhere((e) => e.id == orderId);
    if (o.status != OrderStatus.paymentPending) return _publicOrder(o);
    if (!success) {
      throw const ApiException('payment_failed',
          'Payment failed. You can retry or switch the payment method.');
    }
    final t = now;
    _replace(o.copyWith(
      status: OrderStatus.requested,
      paymentPaid: true,
      requestDeadline: t.add(timing.requestWindow),
      events: [...o.events, OrderEvent(OrderStatus.requested, t)],
    ));
    _due[orderId] = t.add(timing.accept);
    return orderSync(orderId)!;
  }

  /// Switch the payment method of an order stuck in `payment_pending`.
  Future<Order> changePaymentMethod(String orderId, PayMethod m) async {
    await _lag();
    final o = _orders.firstWhere((e) => e.id == orderId);
    if (m == PayMethod.payAfterService) {
      final t = now;
      _replace(Order(
        id: o.id, partnerId: o.partnerId, partnerName: o.partnerName,
        categoryId: o.categoryId, serviceName: o.serviceName, mode: o.mode,
        dates: o.dates, startHour: o.startHour, hours: o.hours, notes: o.notes,
        address: o.address, price: o.price, payMethod: m,
        status: OrderStatus.requested, createdAt: o.createdAt,
        events: [...o.events, OrderEvent(OrderStatus.requested, t)],
        requestDeadline: t.add(timing.requestWindow),
      ));
      _due[orderId] = t.add(timing.accept);
    } else {
      _replace(Order(
        id: o.id, partnerId: o.partnerId, partnerName: o.partnerName,
        categoryId: o.categoryId, serviceName: o.serviceName, mode: o.mode,
        dates: o.dates, startHour: o.startHour, hours: o.hours, notes: o.notes,
        address: o.address, price: o.price, payMethod: m, status: o.status,
        createdAt: o.createdAt, events: o.events,
      ));
    }
    return orderSync(orderId)!;
  }

  void _replace(Order o) {
    final i = _orders.indexWhere((e) => e.id == o.id);
    _orders[i] = o;
  }

  /// POST /v1/orders/:id/cancel
  Future<Order> cancelOrder(String id, String reason) async {
    await _lag();
    final o = _orders.firstWhere((e) => e.id == id);
    if (!o.status.canCancel) {
      throw const ApiException('invalid_state',
          'This order can no longer be cancelled.', status: 409);
    }
    final fee = PricingEngine.cancellationFee(o);
    final paid = o.paymentPaid;
    final refund = paid ? o.price.totalPaise - fee : 0;
    final t = now;
    _replace(o.copyWith(
      status: OrderStatus.cancelled,
      cancelledBy: 'customer',
      cancelReason: reason,
      cancelFeePaise: fee,
      refundPaise: refund,
      clearEta: true,
      events: [...o.events, OrderEvent(OrderStatus.cancelled, t)],
    ));
    _due.remove(id);
    _notify('Order cancelled',
        paid && refund > 0
            ? '${Money.rupees(refund)} will be refunded to your original payment method.'
            : fee > 0
                ? 'A cancellation fee of ${Money.rupees(fee)} applies.'
                : 'Your booking ${o.id} was cancelled.',
        'zervgo://orders/$id');
    _systemMessage(id, 'Order cancelled by you.');
    return orderSync(id)!;
  }

  Future<Order> confirmCompletion(String id) async {
    await _lag();
    final o = _orders.firstWhere((e) => e.id == id);
    if (o.status != OrderStatus.completed) {
      throw const ApiException('invalid_state', 'Order is not awaiting confirmation.',
          status: 409);
    }
    _invoice(o);
    return orderSync(id)!;
  }

  void _invoice(Order o) {
    final t = now;
    _replace(o.copyWith(
      status: OrderStatus.invoiced,
      completionConfirmed: true,
      events: [...o.events, OrderEvent(OrderStatus.invoiced, t)],
    ));
    _due.remove(o.id);
    _notify('Invoice ready', 'Rate ${o.partnerName.split(' ').first} and download your invoice.',
        'zervgo://orders/${o.id}');
    _systemMessage(o.id, 'Invoice generated.');
  }

  /// POST /v1/orders/:id/review â€” BR-REV-01.
  Future<Order> review(String id, int rating, String text) async {
    await _lag();
    final o = _orders.firstWhere((e) => e.id == id);
    if (o.status != OrderStatus.invoiced) {
      throw const ApiException(
          'invalid_state', 'You can review after the order is completed.', status: 409);
    }
    if (o.reviewRating != null) {
      throw const ApiException('already_reviewed', 'You already reviewed this order.', status: 409);
    }
    final inv = o.timeOf(OrderStatus.invoiced) ?? o.createdAt;
    if (now.difference(inv) > const Duration(days: 14)) {
      throw const ApiException(
          'review_window_closed', 'Reviews are open for 14 days after completion.');
    }
    if (rating < 1 || rating > 5) {
      throw const ApiException('invalid_rating', 'Choose 1 to 5 stars.', status: 400);
    }
    if (text.length > 500) {
      throw const ApiException('review_too_long', 'Reviews can be up to 500 characters.', status: 400);
    }
    _replace(o.copyWith(reviewRating: rating, reviewText: text.trim()));
    _reviewsByOrder[id] = rating;
    return orderSync(id)!;
  }

  /// BR-OTP-02: customers can regenerate once if they suspect sharing.
  final Set<String> _otpRegenerated = {};
  Future<Order> regenerateOtp(String id) async {
    await _lag();
    final o = _orders.firstWhere((e) => e.id == id);
    if (o.status != OrderStatus.arrived) {
      throw const ApiException('invalid_state', 'The code can be changed only when the professional has arrived.', status: 409);
    }
    if (_otpRegenerated.contains(id)) {
      throw const ApiException('otp_regen_used', 'You can change the code only once. Contact support if you need help.');
    }
    _otpRegenerated.add(id);
    _otps[id] = (1000 + math.Random().nextInt(9000)).toString();
    return orderSync(id)!;
  }

  // ---- simulation (the "other side") ----------------------------------------
  /// Advance timers; returns true if anything changed.
  bool tick() {
    final t = now;
    var changed = false;
    for (final o in List.of(_orders)) {
      final due = _due[o.id];
      switch (o.status) {
        case OrderStatus.paymentPending:
          if (due != null && !t.isBefore(due)) {
            _replace(o.copyWith(
                status: OrderStatus.cancelled,
                cancelledBy: 'system',
                cancelReason: 'Payment not completed',
                events: [...o.events, OrderEvent(OrderStatus.cancelled, t)]));
            _due.remove(o.id);
            changed = true;
          }
        case OrderStatus.requested:
          final deadline = o.requestDeadline;
          if (deadline != null && !t.isBefore(deadline)) {
            _expire(o, OrderStatus.expired);
            changed = true;
          } else if (due != null &&
              !t.isBefore(due) &&
              !kSilentPartners.contains(o.partnerId)) {
            if (kDecliningPartners.contains(o.partnerId)) {
              _expire(o, OrderStatus.declined);
            } else {
              _accept(o);
            }
            changed = true;
          }
        case OrderStatus.confirmed:
          if (due != null && !t.isBefore(due)) {
            _startTrip(o);
            changed = true;
          }
        case OrderStatus.onTheWay:
          if (due != null && !t.isBefore(due)) {
            _arrive(o);
            changed = true;
          } else if (due != null) {
            // Count the ETA down proportionally to the simulated trip.
            final p = partnerSync(o.partnerId);
            final total = p == null
                ? 12
                : Geo.etaMinutes(Geo.haversineKm(
                        o.address.lat, o.address.lng, p.lat, p.lng)) +
                    2;
            final left = due.difference(t).inMilliseconds /
                timing.travel.inMilliseconds;
            final eta = math.max(1, (total * left.clamp(0.0, 1.0)).ceil());
            if (eta != o.etaMin) {
              _replace(o.copyWith(etaMin: eta));
              changed = true;
            }
          }
        case OrderStatus.arrived:
          if (due != null && !t.isBefore(due)) {
            _startWork(o);
            changed = true;
          }
        case OrderStatus.inProgress:
          if (due != null && !t.isBefore(due)) {
            _complete(o);
            changed = true;
          }
        case OrderStatus.completed:
          if (due != null && !t.isBefore(due)) {
            _invoice(o); // auto-confirm after 2 h
            changed = true;
          }
        default:
          break;
      }
    }
    // Scheduled chat replies from the simulated professional / support.
    final ready = _replies.where((r) => !t.isBefore(r.at)).toList();
    for (final r in ready) {
      _replies.remove(r);
      _addMessage(r.conversationId,
          ChatMessage(id: _id('m'), fromMe: false, text: r.text, at: t),
          incoming: true);
      changed = true;
    }
    return changed;
  }

  void _expire(Order o, OrderStatus s) {
    final t = now;
    _replace(o.copyWith(
      status: s,
      refundPaise: o.paymentPaid ? o.price.totalPaise : 0,
      cancelledBy: s == OrderStatus.declined ? 'partner' : 'system',
      events: [...o.events, OrderEvent(s, t)],
    ));
    _due.remove(o.id);
    _notify(
        s == OrderStatus.declined ? 'Request declined' : 'No response',
        o.paymentPaid
            ? '${o.partnerName.split(' ').first} could not take this job. A full refund of ${Money.rupees(o.price.totalPaise)} is on its way.'
            : '${o.partnerName.split(' ').first} could not take this job. Try another professional.',
        'zervgo://orders/${o.id}');
  }

  void _accept(Order o) {
    final t = now;
    _replace(o.copyWith(
        status: OrderStatus.confirmed,
        events: [...o.events, OrderEvent(OrderStatus.confirmed, t)]));
    _due[o.id] = t.add(timing.startTrip);
    final cid = 'c_${o.id}';
    if (!_conversations.any((c) => c.id == cid)) {
      _conversations.insert(
          _conversations.isEmpty ? 0 : 1,
          Conversation(
            id: cid,
            title: o.partnerName,
            subtitle: o.serviceName,
            orderId: o.id,
            partnerId: o.partnerId,
            unread: 1,
            messages: [
              ChatMessage(
                  id: _id('m'),
                  fromMe: false,
                  text:
                      'Hello! I have accepted your booking for ${o.scheduleLabel}.',
                  at: t),
            ],
          ));
    }
    _notify('Booking confirmed',
        '${o.partnerName.split(' ').first} accepted your ${o.serviceName} request.',
        'zervgo://orders/${o.id}');
  }

  void _startTrip(Order o) {
    final t = now;
    final p = partnerSync(o.partnerId);
    final eta = p == null
        ? 12
        : Geo.etaMinutes(Geo.haversineKm(o.address.lat, o.address.lng, p.lat, p.lng)) + 2;
    _replace(o.copyWith(
        status: OrderStatus.onTheWay,
        etaMin: eta,
        events: [...o.events, OrderEvent(OrderStatus.onTheWay, t)]));
    _otps[o.id] = (1000 + math.Random().nextInt(9000)).toString(); // BR-OTP-01
    _due[o.id] = t.add(timing.travel);
    _systemMessage(o.id, 'Professional is on the way.');
    _notify('Professional is on the way',
        '${o.partnerName.split(' ').first} is arriving in about $eta min.',
        'zervgo://orders/${o.id}');
  }

  void _arrive(Order o) {
    final t = now;
    _replace(o.copyWith(
        status: OrderStatus.arrived,
        clearEta: true,
        events: [...o.events, OrderEvent(OrderStatus.arrived, t)]));
    _due[o.id] = t.add(timing.enterOtp);
    _systemMessage(o.id, 'Professional has arrived.');
    // BR-OTP-02: push never carries the code.
    _notify('Professional has arrived', 'Open the app to see your Service OTP.',
        'zervgo://orders/${o.id}');
  }

  void _startWork(Order o) {
    final t = now;
    _replace(o.copyWith(
        status: OrderStatus.inProgress,
        events: [...o.events, OrderEvent(OrderStatus.inProgress, t)]));
    _due[o.id] = t.add(timing.work);
    _systemMessage(o.id, 'Service OTP verified. Work has started.');
  }

  void _complete(Order o) {
    final t = now;
    _replace(o.copyWith(
        status: OrderStatus.completed,
        events: [...o.events, OrderEvent(OrderStatus.completed, t)]));
    _due[o.id] = t.add(timing.autoConfirm);
    _systemMessage(o.id, 'Work marked complete. Please confirm.');
    _notify('Work completed',
        'Please confirm the job and rate ${o.partnerName.split(' ').first}.',
        'zervgo://orders/${o.id}');
  }

  /// Time at which a completed order auto-confirms (2 h).
  DateTime? autoConfirmAt(String orderId) => _due[orderId];

  // ---- messaging ---------------------------------------------------------------
  int get unreadCount => _conversations.fold(0, (s, c) => s + c.unread);

  List<Conversation> conversationsSync() {
    final list = List.of(_conversations);
    list.sort((a, b) {
      if (a.isSupport != b.isSupport) return a.isSupport ? -1 : 1;
      final at = a.last?.at ?? DateTime(2000);
      final bt = b.last?.at ?? DateTime(2000);
      return bt.compareTo(at);
    });
    return list;
  }

  Conversation? conversationSync(String id) =>
      _conversations.where((c) => c.id == id).firstOrNull;

  /// Ensures the support conversation exists, then returns it.
  Conversation supportConversation() {
    var c = _conversations.where((e) => e.isSupport).firstOrNull;
    if (c == null) {
      c = Conversation(
        id: 'support',
        title: 'ZervGo Support',
        subtitle: '24/7',
        isSupport: true,
        messages: [
          ChatMessage(
              id: _id('m'),
              fromMe: false,
              text: 'Hi ${_user?.name.split(' ').first ?? 'there'}, how can we help?',
              at: now),
        ],
      );
      _conversations.insert(0, c);
    }
    return c;
  }

  void markRead(String conversationId) {
    final i = _conversations.indexWhere((c) => c.id == conversationId);
    if (i >= 0 && _conversations[i].unread != 0) {
      _conversations[i] = _conversations[i].copyWith(unread: 0);
    }
  }

  void _addMessage(String cid, ChatMessage m, {bool incoming = false}) {
    final i = _conversations.indexWhere((c) => c.id == cid);
    if (i < 0) return;
    final c = _conversations[i];
    _conversations[i] = c.copyWith(
        messages: [...c.messages, m], unread: incoming ? c.unread + 1 : c.unread);
  }

  void _systemMessage(String orderId, String text) {
    final cid = 'c_$orderId';
    if (_conversations.any((c) => c.id == cid)) {
      _addMessage(cid,
          ChatMessage(id: _id('m'), fromMe: false, text: text, at: now, type: MsgType.system));
    }
  }

  /// POST /v1/conversations/:id/messages
  Future<void> sendMessage(String cid, String text,
      {MsgType type = MsgType.text}) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final c = _conversations.firstWhere((e) => e.id == cid);
    if (c.readOnly) {
      throw const ApiException('read_only',
          'This conversation is read-only because the order was completed over 7 days ago.',
          status: 409);
    }
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    // BR-OTP-02: the Service OTP must never appear in chat.
    if (c.orderId != null) {
      final otp = _otps[c.orderId!];
      final o = orderSync(c.orderId!);
      if (otp != null && o != null && o.stage >= 2 && trimmed.contains(otp)) {
        throw const ApiException('otp_in_chat',
            'For your safety the Service OTP cannot be sent in chat. Share it in person when the professional arrives.');
      }
    }
    if (Validators.hasProfanity(trimmed)) {
      throw const ApiException(
          'profanity', 'Please keep the conversation respectful.');
    }
    _addMessage(cid,
        ChatMessage(id: _id('m'), fromMe: true, text: trimmed, at: now, type: type));
    final reply = c.isSupport
        ? 'Thanks for reaching out. A support agent will respond shortly. Your ticket number is #T${1000 + math.Random().nextInt(9000)}.'
        : _cannedReply(trimmed);
    _replies.add(_PendingReply(cid, now.add(const Duration(seconds: 3)), reply));
  }

  String _cannedReply(String t) {
    final l = t.toLowerCase();
    if (l.contains('location')) return 'Got your location, thank you.';
    if (l.contains('gate')) return 'Noted the gate code. See you soon.';
    if (l.contains('late') || l.contains('where')) {
      return 'Sorry sir, a little traffic. I will be there shortly.';
    }
    return 'Okay sir, noted.';
  }

  Future<void> createTicket(String subject, {String? orderId}) async {
    await _lag();
    supportConversation();
  }

  // ---- notifications ------------------------------------------------------------
  void _notify(String title, String body, String? link) {
    _notifications.insert(
        0,
        NotificationItem(
            id: _id('n'), title: title, body: body, at: now, deepLink: link));
  }

  List<NotificationItem> notificationsSync() => List.unmodifiable(_notifications);

  void markNotificationsRead() {
    for (var i = 0; i < _notifications.length; i++) {
      final n = _notifications[i];
      if (!n.read) {
        _notifications[i] = NotificationItem(
            id: n.id,
            title: n.title,
            body: n.body,
            at: n.at,
            deepLink: n.deepLink,
            read: true);
      }
    }
  }

  int get unreadNotifications => _notifications.where((n) => !n.read).length;

  // ---- payment methods -------------------------------------------------------------
  final List<String> _savedMethods = ['UPI Â· aarav@okhdfcbank', 'Visa â€¢â€¢â€¢â€¢ 4242'];
  List<String> savedPaymentMethods() => List.unmodifiable(_savedMethods);
  void removePaymentMethod(String m) => _savedMethods.remove(m);
  void addUpi(String vpa) => _savedMethods.add('UPI Â· $vpa');
}

class _PendingReply {
  _PendingReply(this.conversationId, this.at, this.text);
  final String conversationId;
  final DateTime at;
  final String text;
}

