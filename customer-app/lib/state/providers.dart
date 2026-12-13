import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/mock_backend.dart';
import '../data/models.dart';
import '../data/pricing.dart';
import '../data/seed.dart';

// ---------------------------------------------------------------------------
// Infrastructure
// ---------------------------------------------------------------------------

/// Overridden in `main()` once SharedPreferences and the backend are ready.
final sharedPrefsProvider =
    Provider<SharedPreferences>((ref) => throw UnimplementedError());
final backendProvider =
    Provider<MockBackend>((ref) => throw UnimplementedError());

class PrefKeys {
  static const onboardingSeen = 'onboarding_seen';
  static const theme = 'theme_pref';
  static const user = 'session_user';
  static const locationPermAsked = 'location_perm_asked';
  static const pushEnabled = 'push_enabled';
}

/// Bumped whenever the (mock) server state changes â€” either through a user
/// action or through the simulated professional's timers. Providers that
/// mirror server state watch it. Stands in for the WebSocket push channel.
class LiveRevision extends Notifier<int> {
  Timer? _timer;

  @override
  int build() {
    final backend = ref.read(backendProvider);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (backend.currentUser != null && backend.tick()) state++;
    });
    ref.onDispose(() => _timer?.cancel());
    return 0;
  }

  void bump() => state++;
}

final liveRevisionProvider =
    NotifierProvider<LiveRevision, int>(LiveRevision.new);

// ---------------------------------------------------------------------------
// Session, onboarding, theme
// ---------------------------------------------------------------------------

class SessionState {
  const SessionState({this.user, this.onboardingSeen = false});
  final AppUser? user;
  final bool onboardingSeen;
  bool get loggedIn => user != null;
}

class SessionNotifier extends Notifier<SessionState> {
  @override
  SessionState build() {
    final prefs = ref.read(sharedPrefsProvider);
    final backend = ref.read(backendProvider);
    return SessionState(
      user: backend.currentUser,
      onboardingSeen: prefs.getBool(PrefKeys.onboardingSeen) ?? false,
    );
  }

  Future<void> markOnboardingSeen() async {
    await ref.read(sharedPrefsProvider).setBool(PrefKeys.onboardingSeen, true);
    state = SessionState(user: state.user, onboardingSeen: true);
  }

  Future<void> setUser(AppUser u) async {
    await ref.read(sharedPrefsProvider).setString(
        PrefKeys.user,
        jsonEncode({
          'id': u.id,
          'name': u.name,
          'phone': u.phone,
          'email': u.email,
        }));
    ref.read(liveRevisionProvider.notifier).bump();
    state = SessionState(user: u, onboardingSeen: true);
    ref.invalidate(serviceLocationProvider);
  }

  Future<void> logout() async {
    ref.read(backendProvider).logout();
    await ref.read(sharedPrefsProvider).remove(PrefKeys.user);
    state = SessionState(user: null, onboardingSeen: state.onboardingSeen);
    ref.invalidate(bookingDraftProvider);
    ref.invalidate(serviceLocationProvider);
    ref.invalidate(favoritesProvider);
  }

  Future<void> updateProfile({String? name, String? email}) async {
    final u = await ref.read(backendProvider).updateProfile(name: name, email: email);
    await setUser(u);
  }

  Future<void> deleteAccount() async {
    await ref.read(backendProvider).deleteAccount();
    await ref.read(sharedPrefsProvider).remove(PrefKeys.user);
    state = SessionState(user: null, onboardingSeen: state.onboardingSeen);
    ref.invalidate(bookingDraftProvider);
    ref.invalidate(serviceLocationProvider);
  }
}

final sessionProvider =
    NotifierProvider<SessionNotifier, SessionState>(SessionNotifier.new);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final v = ref.read(sharedPrefsProvider).getString(PrefKeys.theme);
    return switch (v) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> set(ThemeMode m) async {
    state = m;
    await ref.read(sharedPrefsProvider).setString(PrefKeys.theme, m.name);
  }
}

final themeModeProvider =
    NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

// ---------------------------------------------------------------------------
// Location
// ---------------------------------------------------------------------------

class ServiceLocation {
  const ServiceLocation({
    required this.lat,
    required this.lng,
    required this.title,
    this.subtitle = '',
    this.addressId,
  });
  final double lat;
  final double lng;
  final String title;
  final String subtitle;
  final String? addressId;
}

const _fallbackLocation = ServiceLocation(
    lat: kHomeLat, lng: kHomeLng, title: 'Indiranagar, Bengaluru');

class ServiceLocationNotifier extends Notifier<ServiceLocation> {
  @override
  ServiceLocation build() {
    final addrs = ref.read(backendProvider).addressesSync();
    final def = addrs.where((a) => a.isDefault).firstOrNull ?? addrs.firstOrNull;
    if (def != null) return fromAddress(def);
    return _fallbackLocation; // GPS stand-in until a location SDK is wired
  }

  static ServiceLocation fromAddress(Address a) => ServiceLocation(
      lat: a.lat,
      lng: a.lng,
      title: '${a.street.split(',').last.trim()}, ${a.area}',
      subtitle: a.label,
      addressId: a.id);

  void set(ServiceLocation l) => state = l;
  void setAddress(Address a) => state = fromAddress(a);
}

final serviceLocationProvider =
    NotifierProvider<ServiceLocationNotifier, ServiceLocation>(
        ServiceLocationNotifier.new);

// ---------------------------------------------------------------------------
// Catalogue / discovery
// ---------------------------------------------------------------------------

final categoriesProvider = FutureProvider<List<ServiceCategory>>(
    (ref) => ref.read(backendProvider).getCategories());

final categoryCountsProvider = FutureProvider<Map<String, int>>((ref) {
  final loc = ref.watch(serviceLocationProvider);
  return ref.read(backendProvider).categoryCounts(loc.lat, loc.lng);
});

final topRatedProvider = FutureProvider<List<PartnerView>>((ref) {
  final loc = ref.watch(serviceLocationProvider);
  return ref.read(backendProvider).topRated(loc.lat, loc.lng);
});

final featuredProvider = FutureProvider<List<PartnerView>>((ref) {
  final loc = ref.watch(serviceLocationProvider);
  return ref.read(backendProvider).featured(loc.lat, loc.lng);
});

@immutable
class PartnerQuery {
  const PartnerQuery({
    this.categoryId,
    this.sort = PartnerSort.recommended,
    this.availableNow = false,
    this.maxDistanceKm,
    this.minRating,
    this.maxHourlyPaise,
    this.topRatedOnly = false,
    this.featuredOnly = false,
  });
  final String? categoryId;
  final PartnerSort sort;
  final bool availableNow;
  final double? maxDistanceKm;
  final double? minRating;
  final int? maxHourlyPaise;
  final bool topRatedOnly;
  final bool featuredOnly;

  PartnerQuery copyWith({
    PartnerSort? sort,
    bool? availableNow,
    double? maxDistanceKm,
    bool clearDistance = false,
    double? minRating,
    bool clearRating = false,
    int? maxHourlyPaise,
    bool clearPrice = false,
  }) =>
      PartnerQuery(
        categoryId: categoryId,
        sort: sort ?? this.sort,
        availableNow: availableNow ?? this.availableNow,
        maxDistanceKm:
            clearDistance ? null : (maxDistanceKm ?? this.maxDistanceKm),
        minRating: clearRating ? null : (minRating ?? this.minRating),
        maxHourlyPaise:
            clearPrice ? null : (maxHourlyPaise ?? this.maxHourlyPaise),
        topRatedOnly: topRatedOnly,
        featuredOnly: featuredOnly,
      );

  @override
  bool operator ==(Object other) =>
      other is PartnerQuery &&
      other.categoryId == categoryId &&
      other.sort == sort &&
      other.availableNow == availableNow &&
      other.maxDistanceKm == maxDistanceKm &&
      other.minRating == minRating &&
      other.maxHourlyPaise == maxHourlyPaise &&
      other.topRatedOnly == topRatedOnly &&
      other.featuredOnly == featuredOnly;

  @override
  int get hashCode => Object.hash(categoryId, sort, availableNow, maxDistanceKm,
      minRating, maxHourlyPaise, topRatedOnly, featuredOnly);
}

final partnersProvider =
    FutureProvider.autoDispose.family<List<PartnerView>, PartnerQuery>((ref, q) {
  final loc = ref.watch(serviceLocationProvider);
  final b = ref.read(backendProvider);
  if (q.topRatedOnly) return b.topRated(loc.lat, loc.lng);
  if (q.featuredOnly) return b.featured(loc.lat, loc.lng);
  return b.listPartners(
    lat: loc.lat,
    lng: loc.lng,
    categoryId: q.categoryId,
    sort: q.sort,
    availableNow: q.availableNow,
    maxDistanceKm: q.maxDistanceKm,
    minRating: q.minRating,
    maxHourlyPaise: q.maxHourlyPaise,
  );
});

final partnerProvider =
    FutureProvider.autoDispose.family<PartnerView, String>((ref, id) {
  final loc = ref.watch(serviceLocationProvider);
  return ref.read(backendProvider).partner(id, loc.lat, loc.lng);
});

final reviewsProvider = FutureProvider.autoDispose.family<List<Review>, String>(
    (ref, id) => ref.read(backendProvider).reviews(id));

final searchProvider =
    FutureProvider.autoDispose.family<SearchResults, String>((ref, q) {
  final loc = ref.watch(serviceLocationProvider);
  return ref.read(backendProvider).search(q, loc.lat, loc.lng);
});

// ---------------------------------------------------------------------------
// Favourites (optimistic)
// ---------------------------------------------------------------------------

class FavoritesNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => ref.read(backendProvider).favoriteIds;

  /// Returns the new state; rolls back on failure.
  Future<bool> toggle(String partnerId) async {
    final on = !state.contains(partnerId);
    final prev = state;
    state = on ? {...state, partnerId} : (Set.of(state)..remove(partnerId));
    try {
      await ref.read(backendProvider).setFavorite(partnerId, on);
    } catch (_) {
      state = prev;
      rethrow;
    }
    return on;
  }
}

final favoritesProvider =
    NotifierProvider<FavoritesNotifier, Set<String>>(FavoritesNotifier.new);

final favoritePartnersProvider = FutureProvider.autoDispose<List<PartnerView>>((ref) async {
  ref.watch(favoritesProvider); // refresh when toggled
  final loc = ref.watch(serviceLocationProvider);
  final b = ref.read(backendProvider);
  final partners = await b.favoritePartners();
  final out = <PartnerView>[];
  for (final p in partners) {
    out.add(await b.partner(p.id, loc.lat, loc.lng));
  }
  return out;
});

// ---------------------------------------------------------------------------
// Addresses
// ---------------------------------------------------------------------------

class AddressesNotifier extends Notifier<List<Address>> {
  @override
  List<Address> build() {
    ref.watch(liveRevisionProvider);
    return ref.read(backendProvider).addressesSync();
  }

  void _refresh() => state = ref.read(backendProvider).addressesSync();

  Future<Address> add({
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
    final a = await ref.read(backendProvider).addAddress(
        label: label,
        flat: flat,
        street: street,
        area: area,
        pincode: pincode,
        landmark: landmark,
        lat: lat,
        lng: lng,
        ignoreDuplicate: ignoreDuplicate);
    _refresh();
    return a;
  }

  Future<void> setDefault(String id) async {
    await ref.read(backendProvider).setDefaultAddress(id);
    _refresh();
  }

  Future<void> remove(String id) async {
    await ref.read(backendProvider).deleteAddress(id);
    _refresh();
  }
}

final addressesProvider =
    NotifierProvider<AddressesNotifier, List<Address>>(AddressesNotifier.new);

// ---------------------------------------------------------------------------
// Booking draft + price
// ---------------------------------------------------------------------------

class BookingDraftNotifier extends Notifier<BookingDraft> {
  @override
  BookingDraft build() => const BookingDraft();

  void start(Partner p, {BookingMode mode = BookingMode.hourly}) {
    final loc = ref.read(serviceLocationProvider);
    final addrs = ref.read(addressesProvider);
    final addr = addrs.where((a) => a.id == loc.addressId).firstOrNull ??
        addrs.where((a) => a.isDefault).firstOrNull;
    state = BookingDraft(
        partnerId: p.id, categoryId: p.categoryId, mode: mode, address: addr);
  }

  void setMode(BookingMode m) => state = state.copyWith(
      mode: m, dates: const [], clearStart: true, dayPart: DayPart.full);
  void setDates(List<DateTime> d) => state = state.copyWith(dates: d);
  void setStart(int? h) =>
      state = h == null ? state.copyWith(clearStart: true) : state.copyWith(startHour: h);
  void setHours(int h) => state = state.copyWith(hours: h.clamp(1, 12));
  void setDayPart(DayPart p) => state = state.copyWith(dayPart: p);
  void setNotes(String n) => state = state.copyWith(notes: n);
  void setAddress(Address a) => state = state.copyWith(address: a);
  void setPromo(String? code) => state =
      code == null ? state.copyWith(clearPromo: true) : state.copyWith(promoCode: code);
  void setPay(PayMethod m) => state = state.copyWith(payMethod: m);
}

final bookingDraftProvider =
    NotifierProvider<BookingDraftNotifier, BookingDraft>(BookingDraftNotifier.new);

/// Instant, display-only price for the sticky bar (BR-PRICE-01: the server
/// recomputes on Continue / Confirm).
final localPriceProvider = Provider.autoDispose<PriceBreakdown?>((ref) {
  final d = ref.watch(bookingDraftProvider);
  final p = d.partnerId == null
      ? null
      : ref.read(backendProvider).partnerSync(d.partnerId!);
  if (p == null) return null;
  return PricingEngine.compute(p, d.copyWith(clearPromo: true));
});

/// Server-validated quote used on the Confirm screen.
final serverQuoteProvider = FutureProvider.autoDispose<PriceBreakdown>((ref) {
  final d = ref.watch(bookingDraftProvider);
  return ref.read(backendProvider).quote(d);
});

@immutable
class SlotKey {
  const SlotKey(this.partnerId, this.date, this.hours);
  final String partnerId;
  final DateTime date;
  final int hours;
  @override
  bool operator ==(Object other) =>
      other is SlotKey &&
      other.partnerId == partnerId &&
      other.hours == hours &&
      other.date.year == date.year &&
      other.date.month == date.month &&
      other.date.day == date.day;
  @override
  int get hashCode => Object.hash(partnerId, date.year, date.month, date.day, hours);
}

final slotsProvider = FutureProvider.autoDispose.family<Map<int, bool>, SlotKey>(
    (ref, k) => ref.read(backendProvider).slots(k.partnerId, k.date, k.hours));

// ---------------------------------------------------------------------------
// Orders / conversations / notifications (server mirrors)
// ---------------------------------------------------------------------------

final ordersProvider = Provider<List<Order>>((ref) {
  ref.watch(liveRevisionProvider);
  ref.watch(sessionProvider);
  return ref.read(backendProvider).ordersSync();
});

final orderProvider = Provider.family<Order?, String>((ref, id) {
  ref.watch(liveRevisionProvider);
  return ref.read(backendProvider).orderSync(id);
});

final activeOrderProvider = Provider<Order?>((ref) {
  final active = ref.watch(ordersProvider).where((o) => o.status.isActive).toList();
  return active.isEmpty ? null : active.first;
});

final conversationsProvider = Provider<List<Conversation>>((ref) {
  ref.watch(liveRevisionProvider);
  ref.watch(sessionProvider);
  return ref.read(backendProvider).conversationsSync();
});

final conversationProvider = Provider.family<Conversation?, String>((ref, id) {
  ref.watch(liveRevisionProvider);
  return ref.read(backendProvider).conversationSync(id);
});

final unreadMessagesProvider = Provider<int>((ref) {
  ref.watch(liveRevisionProvider);
  return ref.read(backendProvider).unreadCount;
});

final notificationsProvider = Provider<List<NotificationItem>>((ref) {
  ref.watch(liveRevisionProvider);
  return ref.read(backendProvider).notificationsSync();
});

final unreadNotificationsProvider = Provider<int>((ref) {
  ref.watch(liveRevisionProvider);
  return ref.read(backendProvider).unreadNotifications;
});

/// Thin command layer so widgets never call the backend directly and every
/// mutation refreshes the mirrors.
class Actions {
  Actions(this.ref);
  final Ref ref;
  MockBackend get _b => ref.read(backendProvider);
  void _bump() => ref.read(liveRevisionProvider.notifier).bump();

  Future<Order> createOrder(BookingDraft d, String key) async {
    final o = await _b.createOrder(d, idempotencyKey: key);
    _bump();
    return o;
  }

  Future<Order> settlePayment(String id, {required bool success}) async {
    try {
      final o = await _b.settlePayment(id, success: success);
      _bump();
      return o;
    } finally {
      _bump();
    }
  }

  Future<Order> changePayment(String id, PayMethod m) async {
    final o = await _b.changePaymentMethod(id, m);
    _bump();
    return o;
  }

  Future<Order> cancel(String id, String reason) async {
    final o = await _b.cancelOrder(id, reason);
    _bump();
    return o;
  }

  Future<Order> confirmCompletion(String id) async {
    final o = await _b.confirmCompletion(id);
    _bump();
    return o;
  }

  Future<Order> review(String id, int rating, String text) async {
    final o = await _b.review(id, rating, text);
    _bump();
    return o;
  }

  Future<Order> regenerateOtp(String id) async {
    final o = await _b.regenerateOtp(id);
    _bump();
    return o;
  }

  Future<void> send(String cid, String text, {MsgType type = MsgType.text}) async {
    await _b.sendMessage(cid, text, type: type);
    _bump();
  }

  void markRead(String cid) {
    _b.markRead(cid);
    _bump();
  }

  void markNotificationsRead() {
    _b.markNotificationsRead();
    _bump();
  }

  Conversation support() {
    final c = _b.supportConversation();
    _bump();
    return c;
  }
}

final actionsProvider = Provider<Actions>((ref) => Actions(ref));
