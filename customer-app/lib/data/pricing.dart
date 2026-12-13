import '../core/utils/format.dart';
import 'models.dart';

/// Pricing rules (Platform Workflows §7.1). The *server* is the source of
/// truth (BR-PRICE-01); this pure function is what the mock server runs and
/// what the client uses for instant, display-only price bars.
class PricingEngine {
  PricingEngine._();

  static const maxHours = 12;
  static const maxDays = 30;
  static const halfDayHours = 4;
  static const fullDayHours = 8;

  static PriceBreakdown compute(
    Partner p,
    BookingDraft d, {
    PromoCode? promo,
    bool validatePromo = false,
    int priorOrders = 0,
    DateTime? now,
  }) {
    final String label;
    final int unit;
    final int units;
    switch (d.mode) {
      case BookingMode.hourly:
        final h = d.hours.clamp(1, maxHours);
        unit = p.hourlyPaise;
        units = h;
        label = '$h ${h == 1 ? 'hr' : 'hrs'} × ${Money.rupees(unit)}';
      case BookingMode.singleDay:
        if (d.dayPart == DayPart.half) {
          unit = p.halfDayPaise;
          units = 1;
          label = 'Half day (4 hrs) × ${Money.rupees(unit)}';
        } else {
          unit = p.dailyPaise;
          units = 1;
          label = '1 day (8 hrs) × ${Money.rupees(unit)}';
        }
      case BookingMode.multiDay:
        final n = d.dates.length.clamp(0, maxDays);
        unit = p.dailyPaise;
        units = n;
        label = '$n ${n == 1 ? 'day' : 'days'} × ${Money.rupees(unit)}';
    }
    final subtotal = unit * units;
    var discount = 0;
    String? code;
    if (promo != null) {
      discount = validatePromo
          ? promoDiscount(promo, subtotal,
              categoryId: d.categoryId, priorOrders: priorOrders, now: now)
          : _rawDiscount(promo, subtotal);
      code = promo.code;
    }
    return PriceBreakdown(
      label: '$label (service charges included)',
      unitPaise: unit,
      units: units,
      subtotalPaise: subtotal,
      promoCode: code,
      promoPaise: discount,
    );
  }

  static int _rawDiscount(PromoCode promo, int subtotal) {
    final raw = promo.isPercent
        ? (subtotal * promo.value / 100).floor()
        : promo.value;
    final capped = promo.capPaise == null
        ? raw
        : (raw > promo.capPaise! ? promo.capPaise! : raw);
    return capped > subtotal ? subtotal : capped;
  }

  /// BR-PRICE-02 promo validation: active, not expired, min order,
  /// applicable category, first-booking restriction.
  static int promoDiscount(
    PromoCode promo,
    int subtotal, {
    String? categoryId,
    int priorOrders = 0,
    DateTime? now,
  }) {
    final n = now ?? DateTime.now();
    if (!promo.isActive) {
      throw const ApiException('promo_inactive', 'This promo code is not active.');
    }
    if (n.isAfter(promo.validUntil)) {
      throw const ApiException('promo_expired', 'This promo code has expired.');
    }
    if (subtotal < promo.minOrderPaise) {
      throw ApiException('promo_min_order',
          'Add ${Money.rupees(promo.minOrderPaise - subtotal)} more to use this code (minimum order ${Money.rupees(promo.minOrderPaise)}).');
    }
    if (promo.categoryId != null &&
        categoryId != null &&
        promo.categoryId != categoryId) {
      throw const ApiException(
          'promo_category', 'This code is not valid for this service.');
    }
    if (promo.appliesToFirstOnly && priorOrders > 0) {
      throw const ApiException(
          'promo_first_only', 'This code is valid on your first booking only.');
    }
    return _rawDiscount(promo, subtotal);
  }

  /// Cancellation rules (BR-CAN-01/02): free before the trip starts, 20% of
  /// the order value to the partner after the trip has started.
  static int cancellationFee(Order o) {
    switch (o.status) {
      case OrderStatus.onTheWay:
        return (o.price.totalPaise * 0.20).round();
      default:
        return 0;
    }
  }
}

/// Slot logic (BR-DISC-02): working hours minus booked windows minus a
/// 30-minute travel buffer. Hourly bookings must fit fully in a free window.
class SlotEngine {
  SlotEngine._();

  static const bufferMinutes = 30;

  /// Returns start hours (24h) that are bookable for [hours] on [date].
  static Map<int, bool> startHours({
    required Partner partner,
    required DateTime date,
    required int hours,
    required List<(int, int)> busy, // (startMinute, endMinute) in minutes of day
    DateTime? now,
  }) {
    final n = now ?? DateTime.now();
    final result = <int, bool>{};
    final isToday = date.year == n.year && date.month == n.month && date.day == n.day;
    // Earliest start for today: at least 60 min lead time, rounded up.
    final earliestToday =
        isToday ? ((n.hour * 60 + n.minute + 60) / 60).ceil() : 0;
    for (var h = partner.workStartHour; h < partner.workEndHour; h++) {
      var ok = h + hours <= partner.workEndHour;
      if (ok && isToday && h < earliestToday) ok = false;
      if (ok && isToday && !partner.isAvailableNow) ok = false;
      if (ok) {
        final s = h * 60;
        final e = (h + hours) * 60;
        for (final b in busy) {
          if (s < b.$2 + bufferMinutes && e > b.$1 - bufferMinutes) {
            ok = false;
            break;
          }
        }
      }
      result[h] = ok;
    }
    return result;
  }
}
