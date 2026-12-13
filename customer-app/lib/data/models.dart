import 'package:flutter/foundation.dart';

import '../core/utils/format.dart';

enum BookingMode { hourly, singleDay, multiDay }

enum DayPart { full, half }

enum PayMethod { upi, card, payAfterService }

extension PayMethodX on PayMethod {
  String get code => switch (this) {
        PayMethod.upi => 'upi',
        PayMethod.card => 'card',
        PayMethod.payAfterService => 'pay_after_service',
      };
  String get title => switch (this) {
        PayMethod.upi => 'UPI',
        PayMethod.card => 'Debit or credit card',
        PayMethod.payAfterService => 'Pay after service',
      };
  String get subtitle => switch (this) {
        PayMethod.upi => 'Google Pay, PhonePe, Paytm',
        PayMethod.card => 'Visa, Mastercard, RuPay',
        PayMethod.payAfterService => 'Cash or UPI to the professional',
      };
}

/// Order status codes are identical to the Admin panel (`OrderStatus`).
enum OrderStatus {
  paymentPending,
  requested,
  confirmed,
  onTheWay,
  arrived,
  inProgress,
  completed,
  invoiced,
  declined,
  expired,
  cancelled,
}

extension OrderStatusX on OrderStatus {
  String get code => switch (this) {
        OrderStatus.paymentPending => 'payment_pending',
        OrderStatus.requested => 'requested',
        OrderStatus.confirmed => 'confirmed',
        OrderStatus.onTheWay => 'on_the_way',
        OrderStatus.arrived => 'arrived',
        OrderStatus.inProgress => 'in_progress',
        OrderStatus.completed => 'completed',
        OrderStatus.invoiced => 'invoiced',
        OrderStatus.declined => 'declined',
        OrderStatus.expired => 'expired',
        OrderStatus.cancelled => 'cancelled',
      };

  /// Customer-visible stage (0 = requested, 1..6 per Workflows §8).
  int get stage => switch (this) {
        OrderStatus.paymentPending => 0,
        OrderStatus.requested => 0,
        OrderStatus.confirmed => 1,
        OrderStatus.onTheWay => 2,
        OrderStatus.arrived => 3,
        OrderStatus.inProgress => 4,
        OrderStatus.completed => 5,
        OrderStatus.invoiced => 6,
        _ => 0,
      };

  bool get isTerminalFailure =>
      this == OrderStatus.declined ||
      this == OrderStatus.expired ||
      this == OrderStatus.cancelled;

  /// Home "active booking" card: shown while stage is between 1 and 5.
  bool get isActive => stage >= 1 && stage <= 5;

  /// Ongoing tab: anything not finished, failed or invoiced.
  bool get isOngoing =>
      this == OrderStatus.paymentPending ||
      this == OrderStatus.requested ||
      isActive;

  /// Cancel allowed until the professional starts the trip… and after
  /// the trip starts with a fee (BR-CAN-01/02); not once the work has begun.
  bool get canCancel =>
      this == OrderStatus.paymentPending ||
      this == OrderStatus.requested ||
      this == OrderStatus.confirmed ||
      this == OrderStatus.onTheWay;

  String get customerLabel => switch (this) {
        OrderStatus.paymentPending => 'Payment pending',
        OrderStatus.requested => 'Waiting for professional to accept',
        OrderStatus.confirmed => 'Booking confirmed',
        OrderStatus.onTheWay => 'Professional is on the way',
        OrderStatus.arrived => 'Professional has arrived',
        OrderStatus.inProgress => 'Work in progress',
        OrderStatus.completed => 'Work completed',
        OrderStatus.invoiced => 'Completed',
        OrderStatus.declined => 'Request declined',
        OrderStatus.expired => 'Request expired',
        OrderStatus.cancelled => 'Cancelled',
      };
}

@immutable
class ServiceCategory {
  const ServiceCategory({
    required this.id,
    required this.name,
    required this.icon,
    required this.minHourlyPaise,
    required this.maxHourlyPaise,
    required this.contractTypes,
    required this.isActive,
    required this.sortOrder,
    required this.description,
  });

  final String id;
  final String name;
  final String icon;
  final int minHourlyPaise;
  final int maxHourlyPaise;
  final List<String> contractTypes;
  final bool isActive;
  final int sortOrder;
  final String description;

  factory ServiceCategory.fromJson(Map<String, dynamic> j) => ServiceCategory(
        id: j['id'] as String,
        name: j['name'] as String,
        icon: j['icon'] as String,
        minHourlyPaise: j['minHourlyPaise'] as int,
        maxHourlyPaise: j['maxHourlyPaise'] as int,
        contractTypes:
            (j['contractTypesAllowed'] as List).cast<String>().toList(),
        isActive: j['isActive'] as bool? ?? true,
        sortOrder: j['sortOrder'] as int? ?? 0,
        description: j['description'] as String? ?? '',
      );
}

@immutable
class Review {
  const Review({
    required this.id,
    required this.author,
    required this.rating,
    required this.text,
    required this.at,
    this.hasPhotos = false,
    this.partnerReply,
  });
  final String id;
  final String author;
  final int rating;
  final String text;
  final DateTime at;
  final bool hasPhotos;
  final String? partnerReply;
}

@immutable
class Partner {
  const Partner({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.skillLabel,
    required this.rating,
    required this.reviewCount,
    required this.jobs,
    required this.years,
    required this.lat,
    required this.lng,
    required this.radiusKm,
    required this.hourlyPaise,
    required this.halfDayPaise,
    required this.dailyPaise,
    required this.weeklyPaise,
    required this.about,
    required this.skills,
    required this.languages,
    required this.workingDays,
    required this.isAvailableNow,
    required this.isFeatured,
    required this.city,
    this.workStartHour = 8,
    this.workEndHour = 20,
    this.verified = true,
    this.backgroundChecked = true,
    this.suspended = false,
    this.completionRate = .96,
    this.medianResponseSec = 40,
    this.galleryCount = 6,
  });

  final String id;
  final String name;
  final String categoryId;
  final String skillLabel;
  final double rating;
  final int reviewCount;
  final int jobs;
  final int years;
  final double lat;
  final double lng;
  final int radiusKm;
  final int hourlyPaise;
  final int halfDayPaise;
  final int dailyPaise;
  final int weeklyPaise;
  final String about;
  final List<String> skills;
  final List<String> languages;

  /// DateTime.weekday values (1 = Monday … 7 = Sunday).
  final Set<int> workingDays;
  final bool isAvailableNow;
  final bool isFeatured;
  final String city;
  final int workStartHour;
  final int workEndHour;
  final bool verified;
  final bool backgroundChecked;
  final bool suspended;
  final double completionRate;
  final int medianResponseSec;
  final int galleryCount;

  String get initials => Fmt.initials(name);

  /// BR-DISC-04 — Bayesian rating so new partners do not jump to the top.
  double get bayesianRating =>
      (10 * 4.0 + rating * reviewCount) / (10 + reviewCount);
}

/// A partner enriched with customer-relative values (distance / ETA).
@immutable
class PartnerView {
  const PartnerView({
    required this.partner,
    required this.distanceKm,
    required this.etaMin,
    required this.inRange,
    this.score = 0,
  });
  final Partner partner;
  final double distanceKm;
  final int etaMin;
  final bool inRange;
  final double score;
}

@immutable
class Address {
  const Address({
    required this.id,
    required this.label,
    required this.flat,
    required this.street,
    required this.area,
    required this.pincode,
    required this.lat,
    required this.lng,
    this.landmark = '',
    this.isDefault = false,
  });

  final String id;
  final String label; // Home | Work | Other
  final String flat;
  final String street;
  final String area; // "Bengaluru" etc.
  final String pincode;
  final String landmark;
  final double lat;
  final double lng;
  final bool isDefault;

  String get oneLine => [flat, street, if (area.isNotEmpty) area]
      .where((e) => e.trim().isNotEmpty)
      .join(', ');
  String get short {
    final parts = [street, area].where((e) => e.trim().isNotEmpty);
    return parts.join(', ');
  }

  Address copyWith({String? label, bool? isDefault}) => Address(
        id: id,
        label: label ?? this.label,
        flat: flat,
        street: street,
        area: area,
        pincode: pincode,
        lat: lat,
        lng: lng,
        landmark: landmark,
        isDefault: isDefault ?? this.isDefault,
      );
}

@immutable
class PriceBreakdown {
  const PriceBreakdown({
    required this.label,
    required this.unitPaise,
    required this.units,
    required this.subtotalPaise,
    this.promoCode,
    this.promoPaise = 0,
  });

  final String label; // e.g. "3 hrs × ₹349 (service charges included)"
  final int unitPaise;
  final int units;
  final int subtotalPaise;
  final String? promoCode;
  final int promoPaise;

  /// BR-PRICE-02: total never below 0.
  int get totalPaise => (subtotalPaise - promoPaise).clamp(0, 1 << 40);
}

@immutable
class BookingDraft {
  const BookingDraft({
    this.partnerId,
    this.categoryId,
    this.mode = BookingMode.hourly,
    this.dates = const [],
    this.startHour,
    this.hours = 3,
    this.dayPart = DayPart.full,
    this.notes = '',
    this.address,
    this.promoCode,
    this.payMethod = PayMethod.upi,
  });

  final String? partnerId;
  final String? categoryId;
  final BookingMode mode;
  final List<DateTime> dates; // date-only values
  final int? startHour;
  final int hours;
  final DayPart dayPart;
  final String notes;
  final Address? address;
  final String? promoCode;
  final PayMethod payMethod;

  DateTime? get firstDate => dates.isEmpty ? null : dates.first;

  BookingDraft copyWith({
    String? partnerId,
    String? categoryId,
    BookingMode? mode,
    List<DateTime>? dates,
    int? startHour,
    bool clearStart = false,
    int? hours,
    DayPart? dayPart,
    String? notes,
    Address? address,
    String? promoCode,
    bool clearPromo = false,
    PayMethod? payMethod,
  }) =>
      BookingDraft(
        partnerId: partnerId ?? this.partnerId,
        categoryId: categoryId ?? this.categoryId,
        mode: mode ?? this.mode,
        dates: dates ?? this.dates,
        startHour: clearStart ? null : (startHour ?? this.startHour),
        hours: hours ?? this.hours,
        dayPart: dayPart ?? this.dayPart,
        notes: notes ?? this.notes,
        address: address ?? this.address,
        promoCode: clearPromo ? null : (promoCode ?? this.promoCode),
        payMethod: payMethod ?? this.payMethod,
      );
}

@immutable
class OrderEvent {
  const OrderEvent(this.status, this.at);
  final OrderStatus status;
  final DateTime at;
}

@immutable
class Order {
  const Order({
    required this.id,
    required this.partnerId,
    required this.partnerName,
    required this.categoryId,
    required this.serviceName,
    required this.mode,
    required this.dates,
    required this.startHour,
    required this.hours,
    required this.notes,
    required this.address,
    required this.price,
    required this.payMethod,
    required this.status,
    required this.events,
    required this.createdAt,
    this.etaMin,
    this.serviceOtp,
    this.paymentPaid = false,
    this.refundPaise = 0,
    this.cancelledBy,
    this.cancelReason,
    this.cancelFeePaise = 0,
    this.reviewRating,
    this.reviewText,
    this.completionConfirmed = false,
    this.partnerRating,
    this.requestDeadline,
  });

  final String id;
  final String partnerId;
  final String partnerName;
  final String categoryId;
  final String serviceName;
  final BookingMode mode;
  final List<DateTime> dates;
  final int startHour;
  final int hours;
  final String notes;
  final Address address; // immutable snapshot
  final PriceBreakdown price;
  final PayMethod payMethod;
  final OrderStatus status;
  final List<OrderEvent> events;
  final DateTime createdAt;
  final int? etaMin;

  /// Present only when stage >= 3 (BR-OTP-01); the server hides it otherwise.
  final String? serviceOtp;
  final bool paymentPaid;
  final int refundPaise;
  final String? cancelledBy;
  final String? cancelReason;
  final int cancelFeePaise;
  final int? reviewRating;
  final String? reviewText;
  final bool completionConfirmed;
  final double? partnerRating;
  final DateTime? requestDeadline;

  int get stage => status.stage;
  DateTime get start =>
      DateTime(dates.first.year, dates.first.month, dates.first.day, startHour);

  String get scheduleLabel {
    final d = dates.first;
    final today = DateTime.now();
    final isToday =
        d.year == today.year && d.month == today.month && d.day == today.day;
    final day = isToday ? 'Today' : Fmt.day(d);
    return '$day, ${Fmt.hourLabel(startHour)}';
  }

  String get durationLabel => switch (mode) {
        BookingMode.hourly => '$hours hour${hours == 1 ? '' : 's'}',
        BookingMode.singleDay => hours <= 4 ? 'Half day' : 'Full day',
        BookingMode.multiDay => '${dates.length} days',
      };

  DateTime? timeOf(OrderStatus s) {
    for (final e in events.reversed) {
      if (e.status == s) return e.at;
    }
    return null;
  }

  bool get needsReview =>
      status == OrderStatus.invoiced && reviewRating == null;

  Order copyWith({
    OrderStatus? status,
    List<OrderEvent>? events,
    int? etaMin,
    bool clearEta = false,
    String? serviceOtp,
    bool clearOtp = false,
    bool? paymentPaid,
    int? refundPaise,
    String? cancelledBy,
    String? cancelReason,
    int? cancelFeePaise,
    int? reviewRating,
    String? reviewText,
    bool? completionConfirmed,
    DateTime? requestDeadline,
  }) =>
      Order(
        id: id,
        partnerId: partnerId,
        partnerName: partnerName,
        categoryId: categoryId,
        serviceName: serviceName,
        mode: mode,
        dates: dates,
        startHour: startHour,
        hours: hours,
        notes: notes,
        address: address,
        price: price,
        payMethod: payMethod,
        status: status ?? this.status,
        events: events ?? this.events,
        createdAt: createdAt,
        etaMin: clearEta ? null : (etaMin ?? this.etaMin),
        serviceOtp: clearOtp ? null : (serviceOtp ?? this.serviceOtp),
        paymentPaid: paymentPaid ?? this.paymentPaid,
        refundPaise: refundPaise ?? this.refundPaise,
        cancelledBy: cancelledBy ?? this.cancelledBy,
        cancelReason: cancelReason ?? this.cancelReason,
        cancelFeePaise: cancelFeePaise ?? this.cancelFeePaise,
        reviewRating: reviewRating ?? this.reviewRating,
        reviewText: reviewText ?? this.reviewText,
        completionConfirmed: completionConfirmed ?? this.completionConfirmed,
        partnerRating: partnerRating,
        requestDeadline: requestDeadline ?? this.requestDeadline,
      );
}

enum MsgType { text, location, system }

@immutable
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.fromMe,
    required this.text,
    required this.at,
    this.type = MsgType.text,
  });
  final String id;
  final bool fromMe;
  final String text;
  final DateTime at;
  final MsgType type;
}

@immutable
class Conversation {
  const Conversation({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.messages,
    this.isSupport = false,
    this.orderId,
    this.partnerId,
    this.unread = 0,
    this.readOnly = false,
  });

  final String id;
  final String title;
  final String subtitle; // service
  final List<ChatMessage> messages;
  final bool isSupport;
  final String? orderId;
  final String? partnerId;
  final int unread;
  final bool readOnly;

  ChatMessage? get last => messages.isEmpty ? null : messages.last;

  Conversation copyWith({
    List<ChatMessage>? messages,
    int? unread,
    bool? readOnly,
  }) =>
      Conversation(
        id: id,
        title: title,
        subtitle: subtitle,
        messages: messages ?? this.messages,
        isSupport: isSupport,
        orderId: orderId,
        partnerId: partnerId,
        unread: unread ?? this.unread,
        readOnly: readOnly ?? this.readOnly,
      );
}

@immutable
class PromoCode {
  const PromoCode({
    required this.code,
    required this.isPercent,
    required this.value,
    required this.minOrderPaise,
    required this.validUntil,
    this.capPaise,
    this.appliesToFirstOnly = false,
    this.categoryId,
    this.isActive = true,
  });
  final String code;
  final bool isPercent;
  final int value; // flat: paise, percent: 1..100
  final int? capPaise;
  final int minOrderPaise;
  final DateTime validUntil;
  final bool appliesToFirstOnly;
  final String? categoryId;
  final bool isActive;
}

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.phone,
    this.email = '',
    this.status = 'active',
  });
  final String id;
  final String name;
  final String phone; // E.164
  final String email;
  final String status;

  AppUser copyWith({String? name, String? email}) => AppUser(
      id: id,
      name: name ?? this.name,
      phone: phone,
      email: email ?? this.email,
      status: status);

  String get displayPhone {
    final d = phone.replaceFirst('+91', '');
    return d.length == 10 ? '+91 ${d.substring(0, 5)} ${d.substring(5)}' : phone;
  }
}

@immutable
class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.at,
    this.deepLink,
    this.read = false,
  });
  final String id;
  final String title;
  final String body;
  final DateTime at;
  final String? deepLink;
  final bool read;
}

/// Domain failure surfaced to the UI. Mirrors the API error envelope:
/// `{error:{code,message}}` with HTTP-ish codes (400, 409, 422, 429…).
class ApiException implements Exception {
  const ApiException(this.code, this.message, {this.status = 422});
  final String code;
  final String message;
  final int status;
  @override
  String toString() => message;
}
