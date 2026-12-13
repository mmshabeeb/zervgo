import 'package:flutter/material.dart';

enum PartnerVerificationStatus {
  draft,
  submitted,
  inReview,
  approved,
  reupload,
  rejected,
  suspended,
}

enum OrderStageStatus {
  requested,
  confirmed,
  onTheWay,
  arrived,
  inProgress,
  completed,
  invoiced,
  declined,
  cancelled,
}

enum SetupStepKey {
  categories('categories', 'Categories', 15),
  profile('profile', 'Profile and photos', 20),
  serviceArea('service_area', 'Service area and radius', 15),
  pricing('pricing', 'Pricing and contract', 15),
  preferences('preferences', 'Work preferences', 5),
  availability('availability', 'Availability', 10),
  kyc('kyc', 'Aadhaar KYC', 20);

  const SetupStepKey(this.key, this.title, this.weight);
  final String key;
  final String title;
  final int weight;
}

class ServiceCategory {
  const ServiceCategory({
    required this.id,
    required this.name,
    required this.icon,
    required this.minHourlyPaise,
    required this.maxHourlyPaise,
  });

  final String id;
  final String name;
  final IconData icon;
  final int minHourlyPaise;
  final int maxHourlyPaise;
}

class PartnerPricing {
  const PartnerPricing({
    required this.hourlyPaise,
    required this.halfDayPaise,
    required this.dailyPaise,
    required this.weeklyPaise,
    required this.contractTypes,
    required this.perSqftPaise,
  });

  final int hourlyPaise;
  final int halfDayPaise;
  final int dailyPaise;
  final int weeklyPaise;
  final Set<String> contractTypes; // fixed, per_hour, per_sqft, per_work
  final int perSqftPaise;

  PartnerPricing copyWith({
    int? hourlyPaise,
    int? halfDayPaise,
    int? dailyPaise,
    int? weeklyPaise,
    Set<String>? contractTypes,
    int? perSqftPaise,
  }) {
    return PartnerPricing(
      hourlyPaise: hourlyPaise ?? this.hourlyPaise,
      halfDayPaise: halfDayPaise ?? this.halfDayPaise,
      dailyPaise: dailyPaise ?? this.dailyPaise,
      weeklyPaise: weeklyPaise ?? this.weeklyPaise,
      contractTypes: contractTypes ?? this.contractTypes,
      perSqftPaise: perSqftPaise ?? this.perSqftPaise,
    );
  }
}

class PartnerProfile {
  const PartnerProfile({
    required this.id,
    required this.name,
    required this.phone,
    required this.yearsExperience,
    required this.about,
    required this.languages,
    required this.selectedCategoryIds,
    required this.workPhotoLabels,
    required this.baseAddress,
    required this.radiusKm,
    required this.pricing,
    required this.preferences,
    required this.workModes,
    required this.workingDays,
    required this.isAvailableNow,
    required this.aadhaarMasked,
    required this.kycFrontUploaded,
    required this.kycBackUploaded,
    required this.kycConsent,
    required this.verificationStatus,
    required this.completedSteps,
    required this.completenessPercent,
    required this.ratingAvg,
    required this.ratingCount,
    required this.jobsCompleted,
    required this.repeatRatePercent,
    required this.medianResponseMinutes,
    required this.bankAccountLabel,
    this.reuploadReason,
    this.rejectionReason,
  });

  final String id;
  final String name;
  final String phone;
  final int yearsExperience;
  final String about;
  final List<String> languages;
  final List<String> selectedCategoryIds;
  final List<String> workPhotoLabels;
  final String baseAddress;
  final int radiusKm;
  final PartnerPricing pricing;
  final Set<String> preferences;
  final Set<String> workModes;
  final Set<String> workingDays;
  final bool isAvailableNow;
  final String aadhaarMasked;
  final bool kycFrontUploaded;
  final bool kycBackUploaded;
  final bool kycConsent;
  final PartnerVerificationStatus verificationStatus;
  final Set<SetupStepKey> completedSteps;
  final int completenessPercent;
  final double ratingAvg;
  final int ratingCount;
  final int jobsCompleted;
  final int repeatRatePercent;
  final int medianResponseMinutes;
  final String bankAccountLabel;
  final String? reuploadReason;
  final String? rejectionReason;

  bool get canGoOnline =>
      completenessPercent == 100 &&
      verificationStatus == PartnerVerificationStatus.approved;

  PartnerProfile copyWith({
    String? name,
    String? phone,
    int? yearsExperience,
    String? about,
    List<String>? languages,
    List<String>? selectedCategoryIds,
    List<String>? workPhotoLabels,
    String? baseAddress,
    int? radiusKm,
    PartnerPricing? pricing,
    Set<String>? preferences,
    Set<String>? workModes,
    Set<String>? workingDays,
    bool? isAvailableNow,
    String? aadhaarMasked,
    bool? kycFrontUploaded,
    bool? kycBackUploaded,
    bool? kycConsent,
    PartnerVerificationStatus? verificationStatus,
    Set<SetupStepKey>? completedSteps,
    int? completenessPercent,
    String? bankAccountLabel,
    String? reuploadReason,
    String? rejectionReason,
  }) {
    return PartnerProfile(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      yearsExperience: yearsExperience ?? this.yearsExperience,
      about: about ?? this.about,
      languages: languages ?? this.languages,
      selectedCategoryIds: selectedCategoryIds ?? this.selectedCategoryIds,
      workPhotoLabels: workPhotoLabels ?? this.workPhotoLabels,
      baseAddress: baseAddress ?? this.baseAddress,
      radiusKm: radiusKm ?? this.radiusKm,
      pricing: pricing ?? this.pricing,
      preferences: preferences ?? this.preferences,
      workModes: workModes ?? this.workModes,
      workingDays: workingDays ?? this.workingDays,
      isAvailableNow: isAvailableNow ?? this.isAvailableNow,
      aadhaarMasked: aadhaarMasked ?? this.aadhaarMasked,
      kycFrontUploaded: kycFrontUploaded ?? this.kycFrontUploaded,
      kycBackUploaded: kycBackUploaded ?? this.kycBackUploaded,
      kycConsent: kycConsent ?? this.kycConsent,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      completedSteps: completedSteps ?? this.completedSteps,
      completenessPercent: completenessPercent ?? this.completenessPercent,
      ratingAvg: ratingAvg,
      ratingCount: ratingCount,
      jobsCompleted: jobsCompleted,
      repeatRatePercent: repeatRatePercent,
      medianResponseMinutes: medianResponseMinutes,
      bankAccountLabel: bankAccountLabel ?? this.bankAccountLabel,
      reuploadReason: reuploadReason ?? this.reuploadReason,
      rejectionReason: rejectionReason ?? this.rejectionReason,
    );
  }
}

class PartnerJob {
  const PartnerJob({
    required this.id,
    required this.categoryName,
    required this.durationLabel,
    required this.scheduleLabel,
    required this.areaLabel,
    required this.distanceKm,
    required this.notes,
    required this.customerName,
    required this.customerInitials,
    required this.earningsPaise,
    required this.status,
    required this.stage,
    required this.secondsRemaining,
    required this.expectedOtp,
    this.paymentMethodLabel = 'UPI',
    this.addedToPortfolio = false,
  });

  final String id;
  final String categoryName;
  final String durationLabel;
  final String scheduleLabel;
  final String areaLabel;
  final double distanceKm;
  final String notes;
  final String customerName;
  final String customerInitials;
  final int earningsPaise;
  final OrderStageStatus status;
  final int stage;
  final int secondsRemaining;
  final String expectedOtp;
  final String paymentMethodLabel;
  final bool addedToPortfolio;

  PartnerJob copyWith({
    OrderStageStatus? status,
    int? stage,
    int? secondsRemaining,
    bool? addedToPortfolio,
  }) {
    return PartnerJob(
      id: id,
      categoryName: categoryName,
      durationLabel: durationLabel,
      scheduleLabel: scheduleLabel,
      areaLabel: areaLabel,
      distanceKm: distanceKm,
      notes: notes,
      customerName: customerName,
      customerInitials: customerInitials,
      earningsPaise: earningsPaise,
      status: status ?? this.status,
      stage: stage ?? this.stage,
      secondsRemaining: secondsRemaining ?? this.secondsRemaining,
      expectedOtp: expectedOtp,
      paymentMethodLabel: paymentMethodLabel,
      addedToPortfolio: addedToPortfolio ?? this.addedToPortfolio,
    );
  }
}

class PayoutTransaction {
  const PayoutTransaction({
    required this.title,
    required this.subtitle,
    required this.amountPaise,
    required this.isPayoutOutflow,
  });

  final String title;
  final String subtitle;
  final int amountPaise;
  final bool isPayoutOutflow;
}

class PortfolioWorkItem {
  const PortfolioWorkItem({
    required this.id,
    required this.title,
    required this.areaAndDate,
    required this.rating,
    required this.colorHex,
  });

  final String id;
  final String title;
  final String areaAndDate;
  final double rating;
  final int colorHex;
}

class PartnerReview {
  const PartnerReview({
    required this.id,
    required this.customerName,
    required this.customerInitials,
    required this.dateLabel,
    required this.rating,
    required this.text,
    this.hasPhotos = false,
    this.partnerReply,
    this.reported = false,
  });

  final String id;
  final String customerName;
  final String customerInitials;
  final String dateLabel;
  final double rating;
  final String text;
  final bool hasPhotos;
  final String? partnerReply;
  final bool reported;

  PartnerReview copyWith({
    String? partnerReply,
    bool? reported,
  }) {
    return PartnerReview(
      id: id,
      customerName: customerName,
      customerInitials: customerInitials,
      dateLabel: dateLabel,
      rating: rating,
      text: text,
      hasPhotos: hasPhotos,
      partnerReply: partnerReply ?? this.partnerReply,
      reported: reported ?? this.reported,
    );
  }
}
