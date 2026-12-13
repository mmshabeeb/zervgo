import 'dart:math' as math;

import 'package:intl/intl.dart';

/// All money is integer paise (BR-PRICE-03). Rupee display rounds half-up to
/// whole rupees only at display time.
class Money {
  Money._();
  static final _fmt = NumberFormat.decimalPattern('en_IN');

  static int toRupees(int paise) => (paise / 100).round(); // half away from zero

  /// `₹1,047`
  static String rupees(int paise) {
    final neg = paise < 0;
    final s = '₹${_fmt.format(toRupees(paise.abs()))}';
    return neg ? '−$s' : s;
  }
}

class Fmt {
  Fmt._();
  static final _day = DateFormat('EEE, d MMM');
  static final _dayShort = DateFormat('d MMM');
  static final _time = DateFormat('h:mm a');
  static final _full = DateFormat('d MMM yyyy');

  static String day(DateTime d) => _day.format(d);
  static String dayShort(DateTime d) => _dayShort.format(d);
  static String time(DateTime d) => _time.format(d);
  static String full(DateTime d) => _full.format(d);

  static String hourLabel(int hour24, [int minute = 0]) =>
      _time.format(DateTime(2000, 1, 1, hour24, minute));

  static String mmss(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  static String relative(DateTime t, [DateTime? now]) {
    final n = now ?? DateTime.now();
    final diff = n.difference(t);
    if (diff.inMinutes < 1) return 'Now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min';
    final sameDay = n.year == t.year && n.month == t.month && n.day == t.day;
    if (sameDay) return time(t);
    final yesterday = n.subtract(const Duration(days: 1));
    if (yesterday.year == t.year &&
        yesterday.month == t.month &&
        yesterday.day == t.day) {
      return 'Yesterday';
    }
    if (diff.inDays < 7) return DateFormat('EEE').format(t);
    return dayShort(t);
  }

  static String initials(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  static String maskPhone(String e164) => e164;
}

/// Validation catalogue (Platform Workflows §17).
class Validators {
  Validators._();

  static final _mobile = RegExp(r'^[6-9]\d{9}$');
  static final _name = RegExp(r"^[A-Za-z][A-Za-z .\-']{1,59}$");
  static final _email = RegExp(r"^[^\s@]+@[^\s@]+\.[^\s@]{2,}$");
  static final _pin = RegExp(r'^[1-9]\d{5}$');
  static final _promo = RegExp(r'^[A-Za-z0-9]{4,16}$');

  static bool isMobile(String v) => _mobile.hasMatch(v);
  static String? mobile(String v) {
    if (v.isEmpty) return 'Enter your mobile number';
    if (!_mobile.hasMatch(v)) return 'Enter a valid 10-digit mobile number';
    return null;
  }

  static String? name(String v) {
    final t = v.trim();
    if (t.length < 2 || t.length > 60) return 'Name must be 2 to 60 characters';
    if (!_name.hasMatch(t)) return 'Use letters, spaces, dots and hyphens only';
    return null;
  }

  static String? emailOptional(String v) {
    final t = v.trim();
    if (t.isEmpty) return null;
    return _email.hasMatch(t) ? null : 'Enter a valid email address';
  }

  static String? pincode(String v) =>
      _pin.hasMatch(v.trim()) ? null : 'Enter a valid 6-digit pincode';

  static bool promoShape(String v) => _promo.hasMatch(v.trim());

  /// Soft contact-sharing detector used in chat (phone numbers, links).
  static bool looksLikeContactInfo(String v) {
    final digits = v.replaceAll(RegExp(r'[^0-9]'), '');
    final hasPhone = RegExp(r'(\+?91[\s-]?)?[6-9]\d{9}').hasMatch(
            v.replaceAll(RegExp(r'[\s-]'), '')) ||
        digits.length >= 10;
    final hasLink = RegExp(r'(https?://|www\.|\b\w+\.(com|in|me|io)\b)',
            caseSensitive: false)
        .hasMatch(v);
    return hasPhone || hasLink;
  }

  static const _bad = ['fuck', 'shit', 'bastard', 'bitch', 'asshole'];
  static bool hasProfanity(String v) {
    final l = v.toLowerCase();
    return _bad.any(l.contains);
  }
}

class Geo {
  Geo._();

  /// Great-circle distance in km (haversine) — fallback for the Distance Matrix.
  static double haversineKm(double lat1, double lng1, double lat2, double lng2) {
    const r = 6371.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(lat2 - lat1);
    final dLng = rad(lng2 - lng1);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(lat1)) *
            math.cos(rad(lat2)) *
            math.pow(math.sin(dLng / 2), 2);
    return 2 * r * math.asin(math.min(1, math.sqrt(a)));
  }

  /// ETA fallback: 25 km/h average (Workflows §6).
  static int etaMinutes(double km) => math.max(3, (km / 25 * 60).round());
}
