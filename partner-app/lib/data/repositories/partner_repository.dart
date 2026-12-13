import 'package:flutter/material.dart';
import '../../core/validation/validators.dart';
import '../../domain/models/partner_models.dart';

const List<ServiceCategory> kAllServiceCategories = [
  ServiceCategory(id: 'c_electrician', name: 'Electrician', icon: Icons.bolt_outlined, minHourlyPaise: 29900, maxHourlyPaise: 44900),
  ServiceCategory(id: 'c_plumber', name: 'Plumber', icon: Icons.build_outlined, minHourlyPaise: 24900, maxHourlyPaise: 39900),
  ServiceCategory(id: 'c_ac', name: 'AC repair', icon: Icons.ac_unit_outlined, minHourlyPaise: 34900, maxHourlyPaise: 49900),
  ServiceCategory(id: 'c_carpenter', name: 'Carpenter', icon: Icons.carpenter_outlined, minHourlyPaise: 29900, maxHourlyPaise: 44900),
  ServiceCategory(id: 'c_driver', name: 'Driver', icon: Icons.directions_car_outlined, minHourlyPaise: 19900, maxHourlyPaise: 29900),
  ServiceCategory(id: 'c_cook', name: 'Cook', icon: Icons.soup_kitchen_outlined, minHourlyPaise: 24900, maxHourlyPaise: 34900),
  ServiceCategory(id: 'c_cleaner', name: 'Cleaner', icon: Icons.cleaning_services_outlined, minHourlyPaise: 14900, maxHourlyPaise: 24900),
  ServiceCategory(id: 'c_painter', name: 'Painter', icon: Icons.format_paint_outlined, minHourlyPaise: 29900, maxHourlyPaise: 44900),
  ServiceCategory(id: 'c_mechanic', name: 'Mechanic', icon: Icons.settings_outlined, minHourlyPaise: 29900, maxHourlyPaise: 49900),
  ServiceCategory(id: 'c_gardener', name: 'Gardener', icon: Icons.eco_outlined, minHourlyPaise: 19900, maxHourlyPaise: 34900),
  ServiceCategory(id: 'c_security', name: 'Security', icon: Icons.shield_outlined, minHourlyPaise: 19900, maxHourlyPaise: 34900),
  ServiceCategory(id: 'c_babysitter', name: 'Babysitter', icon: Icons.child_care_outlined, minHourlyPaise: 24900, maxHourlyPaise: 39900),
  ServiceCategory(id: 'c_elder_care', name: 'Elder care', icon: Icons.favorite_border, minHourlyPaise: 24900, maxHourlyPaise: 44900),
  ServiceCategory(id: 'c_laundry', name: 'Laundry', icon: Icons.local_laundry_service_outlined, minHourlyPaise: 14900, maxHourlyPaise: 24900),
  ServiceCategory(id: 'c_pest_control', name: 'Pest control', icon: Icons.pest_control_outlined, minHourlyPaise: 29900, maxHourlyPaise: 59900),
  ServiceCategory(id: 'c_mason', name: 'Mason', icon: Icons.grid_view_outlined, minHourlyPaise: 29900, maxHourlyPaise: 49900),
  ServiceCategory(id: 'c_welder', name: 'Welder', icon: Icons.whatshot_outlined, minHourlyPaise: 29900, maxHourlyPaise: 49900),
  ServiceCategory(id: 'c_tailor', name: 'Tailor', icon: Icons.content_cut_outlined, minHourlyPaise: 19900, maxHourlyPaise: 34900),
  ServiceCategory(id: 'c_barber', name: 'Barber', icon: Icons.straighten_outlined, minHourlyPaise: 19900, maxHourlyPaise: 34900),
  ServiceCategory(id: 'c_beautician', name: 'Beautician', icon: Icons.auto_awesome_outlined, minHourlyPaise: 29900, maxHourlyPaise: 59900),
  ServiceCategory(id: 'c_massage', name: 'Massage', icon: Icons.waves_outlined, minHourlyPaise: 34900, maxHourlyPaise: 69900),
  ServiceCategory(id: 'c_movers', name: 'Movers', icon: Icons.inventory_2_outlined, minHourlyPaise: 29900, maxHourlyPaise: 59900),
  ServiceCategory(id: 'c_appliances', name: 'Appliances', icon: Icons.kitchen_outlined, minHourlyPaise: 29900, maxHourlyPaise: 49900),
  ServiceCategory(id: 'c_cctv', name: 'CCTV', icon: Icons.videocam_outlined, minHourlyPaise: 34900, maxHourlyPaise: 59900),
  ServiceCategory(id: 'c_water_purifier', name: 'Water purifier', icon: Icons.water_drop_outlined, minHourlyPaise: 24900, maxHourlyPaise: 44900),
  ServiceCategory(id: 'c_tutor', name: 'Tutor', icon: Icons.menu_book_outlined, minHourlyPaise: 29900, maxHourlyPaise: 69900),
  ServiceCategory(id: 'c_photographer', name: 'Photographer', icon: Icons.photo_camera_outlined, minHourlyPaise: 49900, maxHourlyPaise: 149900),
  ServiceCategory(id: 'c_event_helper', name: 'Event helper', icon: Icons.flag_outlined, minHourlyPaise: 19900, maxHourlyPaise: 34900),
  ServiceCategory(id: 'c_car_wash', name: 'Car wash', icon: Icons.local_car_wash_outlined, minHourlyPaise: 19900, maxHourlyPaise: 39900),
  ServiceCategory(id: 'c_delivery', name: 'Delivery', icon: Icons.local_shipping_outlined, minHourlyPaise: 14900, maxHourlyPaise: 29900),
];

class PartnerException implements Exception {
  PartnerException(this.message);
  final String message;
  @override
  String toString() => message;
}

class MockPartnerStore {
  PartnerProfile profile = const PartnerProfile(
    id: 'p_81',
    name: 'Suresh Kumar',
    phone: '+91 98765 43210',
    yearsExperience: 8,
    about: 'Specialist in split and window AC installation, servicing and gas refill. Punctual and tidy.',
    languages: ['Hindi', 'English', 'Kannada'],
    selectedCategoryIds: ['c_electrician', 'c_plumber', 'c_ac'],
    workPhotoLabels: ['AC installation', 'Wiring repair', 'Gas refill'],
    baseAddress: 'Indiranagar, Bengaluru',
    radiusKm: 10,
    pricing: PartnerPricing(
      hourlyPaise: 34900,
      halfDayPaise: 120000,
      dailyPaise: 220000,
      weeklyPaise: 1250000,
      contractTypes: {'fixed', 'per_hour', 'per_sqft'},
      perSqftPaise: 2500,
    ),
    preferences: {'Available for overtime', 'Accepts contract-based work', 'Owns tools/equipment'},
    workModes: {'Contract Work', 'Hourly Work'},
    workingDays: {'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'},
    isAvailableNow: true,
    aadhaarMasked: 'XXXX XXXX 1234',
    kycFrontUploaded: true,
    kycBackUploaded: false,
    kycConsent: true,
    verificationStatus: PartnerVerificationStatus.draft,
    completedSteps: {
      SetupStepKey.categories,
      SetupStepKey.profile,
      SetupStepKey.serviceArea,
    },
    completenessPercent: 50,
    ratingAvg: 4.9,
    ratingCount: 312,
    jobsCompleted: 312,
    repeatRatePercent: 68,
    medianResponseMinutes: 5,
    bankAccountLabel: 'HDFC Bank ••1234',
  );

  List<PartnerJob> jobs = [
    const PartnerJob(
      id: 'ZG2846',
      categoryName: 'AC repair',
      durationLabel: '3 hours',
      scheduleLabel: 'Today, 4:00 PM',
      areaLabel: 'Indiranagar',
      distanceKm: 2.1,
      notes: 'Split AC not cooling. Customer: Aarav M.',
      customerName: 'Aarav M.',
      customerInitials: 'AM',
      earningsPaise: 104700,
      status: OrderStageStatus.requested,
      stage: 0,
      secondsRemaining: 150,
      expectedOtp: '4827',
    ),
    const PartnerJob(
      id: 'ZG2847',
      categoryName: 'Electrician',
      durationLabel: '2 hours',
      scheduleLabel: 'Tomorrow 9:00 AM',
      areaLabel: 'Koramangala',
      distanceKm: 1.4,
      notes: 'Main MCB tripping intermittently. Customer: Ritu S.',
      customerName: 'Ritu S.',
      customerInitials: 'RS',
      earningsPaise: 69800,
      status: OrderStageStatus.requested,
      stage: 0,
      secondsRemaining: 150,
      expectedOtp: '1935',
    ),
    const PartnerJob(
      id: 'ZG2845',
      categoryName: 'AC service',
      durationLabel: '2 hours',
      scheduleLabel: 'Today, 2:00 PM',
      areaLabel: 'HSR Layout',
      distanceKm: 3.2,
      notes: 'Jet wash and gas pressure check.',
      customerName: 'Karan P.',
      customerInitials: 'KP',
      earningsPaise: 120000,
      status: OrderStageStatus.arrived,
      stage: 3,
      secondsRemaining: 0,
      expectedOtp: '4827',
    ),
    const PartnerJob(
      id: 'ZG2844',
      categoryName: 'Electrician',
      durationLabel: '2 hours',
      scheduleLabel: 'Tomorrow 9:00 AM',
      areaLabel: 'Indiranagar',
      distanceKm: 1.4,
      notes: 'Install two ceiling fans.',
      customerName: 'Ritu S.',
      customerInitials: 'RS',
      earningsPaise: 69800,
      status: OrderStageStatus.confirmed,
      stage: 1,
      secondsRemaining: 0,
      expectedOtp: '7412',
    ),
    const PartnerJob(
      id: 'ZG2840',
      categoryName: 'Split AC installation',
      durationLabel: '4 hours',
      scheduleLabel: '12 Dec',
      areaLabel: 'Indiranagar',
      distanceKm: 1.8,
      notes: '1.5 ton split unit wall mount.',
      customerName: 'Priya S.',
      customerInitials: 'PS',
      earningsPaise: 140000,
      status: OrderStageStatus.invoiced,
      stage: 6,
      secondsRemaining: 0,
      expectedOtp: '0000',
    ),
  ];

  List<PortfolioWorkItem> gallery = const [
    PortfolioWorkItem(id: 'g1', title: 'AC installation', areaAndDate: 'Indiranagar · 12 Dec', rating: 5.0, colorHex: 0xFF0E2E66),
    PortfolioWorkItem(id: 'g2', title: 'Wiring repair', areaAndDate: 'HSR Layout · 9 Dec', rating: 4.9, colorHex: 0xFFB91C1C),
    PortfolioWorkItem(id: 'g3', title: 'Gas refill', areaAndDate: 'Koramangala · 4 Dec', rating: 5.0, colorHex: 0xFF047857),
    PortfolioWorkItem(id: 'g4', title: 'Split AC service', areaAndDate: 'Indiranagar · 1 Dec', rating: 4.9, colorHex: 0xFF92610A),
    PortfolioWorkItem(id: 'g5', title: 'Window AC', areaAndDate: 'Jayanagar · 28 Nov', rating: 4.8, colorHex: 0xFF1E293B),
    PortfolioWorkItem(id: 'g6', title: 'Duct cleaning', areaAndDate: 'Whitefield · 22 Nov', rating: 5.0, colorHex: 0xFF115E59),
  ];

  List<PartnerReview> reviews = [
    const PartnerReview(
      id: 'r1',
      customerName: 'Priya S.',
      customerInitials: 'PS',
      dateLabel: '10 Dec · Verified booking',
      rating: 5.0,
      text: 'Came on time, fixed the leak in 40 minutes. Very polite.',
      hasPhotos: true,
    ),
    const PartnerReview(
      id: 'r2',
      customerName: 'Rahul N.',
      customerInitials: 'RN',
      dateLabel: '2 Dec · Verified booking',
      rating: 5.0,
      text: 'Clear pricing and the Service OTP made me feel safe.',
      partnerReply: 'Thank you Rahul! Happy to help any time.',
    ),
  ];

  final List<PayoutTransaction> transactions = const [
    PayoutTransaction(title: 'AC repair · Aarav M.', subtitle: 'Today · UPI', amountPaise: 104700, isPayoutOutflow: false),
    PayoutTransaction(title: 'Electrician · Ritu S.', subtitle: 'Yesterday · Paid after service', amountPaise: 69800, isPayoutOutflow: false),
    PayoutTransaction(title: 'Weekly payout', subtitle: 'Mon 7 Dec · to bank', amountPaise: 812000, isPayoutOutflow: true),
  ];

  int otpWrongAttempts = 0;
  int serviceOtpWrongAttempts = 0;

  /// Recomputes completeness strictly from step weights (BR-ONB-01).
  int recomputeCompleteness(Set<SetupStepKey> steps) {
    var total = 0;
    for (final s in steps) {
      total += s.weight;
    }
    return total.clamp(0, 100);
  }

  void saveCategories(List<String> ids) {
    if (ids.isEmpty || ids.length > 5) {
      throw PartnerException('Select 1 to 5 categories');
    }
    final nextSteps = {...profile.completedSteps, SetupStepKey.categories};
    profile = profile.copyWith(
      selectedCategoryIds: ids,
      completedSteps: nextSteps,
      completenessPercent: recomputeCompleteness(nextSteps),
    );
  }

  void saveProfile({
    required String name,
    required int yearsExperience,
    required String about,
    required List<String> languages,
    required List<String> workPhotos,
  }) {
    if (!ZervGoValidators.isValidName(name)) {
      throw PartnerException('Enter a valid name (2 to 60 characters)');
    }
    if (!ZervGoValidators.isValidExperience(yearsExperience)) {
      throw PartnerException('Experience must be between 0 and 50 years');
    }
    if (!ZervGoValidators.isValidAbout(about)) {
      throw PartnerException('About must be between 30 and 400 characters');
    }
    if (languages.isEmpty) {
      throw PartnerException('Select at least 1 language');
    }
    final nextSteps = {...profile.completedSteps};
    if (workPhotos.length >= 3) {
      nextSteps.add(SetupStepKey.profile);
    }
    profile = profile.copyWith(
      name: name.trim(),
      yearsExperience: yearsExperience,
      about: about.trim(),
      languages: languages,
      workPhotoLabels: workPhotos,
      completedSteps: nextSteps,
      completenessPercent: recomputeCompleteness(nextSteps),
    );
  }

  void saveServiceArea({required String address, required int radiusKm, required bool availableNow}) {
    if (address.trim().isEmpty) {
      throw PartnerException('Base location is required');
    }
    final clampedRadius = radiusKm.clamp(1, 25);
    final nextSteps = {...profile.completedSteps, SetupStepKey.serviceArea};
    profile = profile.copyWith(
      baseAddress: address.trim(),
      radiusKm: clampedRadius,
      isAvailableNow: profile.canGoOnline ? availableNow : false,
      completedSteps: nextSteps,
      completenessPercent: recomputeCompleteness(nextSteps),
    );
  }

  void savePricing(PartnerPricing pricing) {
    if (pricing.hourlyPaise <= 0 ||
        pricing.halfDayPaise <= 0 ||
        pricing.dailyPaise <= 0 ||
        pricing.weeklyPaise <= 0) {
      throw PartnerException('All rates must be positive amounts');
    }
    if (pricing.contractTypes.isEmpty) {
      throw PartnerException('Select at least one contract type');
    }
    if (pricing.contractTypes.contains('per_sqft') && pricing.perSqftPaise <= 0) {
      throw PartnerException('Enter a valid per sq.ft rate');
    }
    final nextSteps = {...profile.completedSteps, SetupStepKey.pricing};
    profile = profile.copyWith(
      pricing: pricing,
      completedSteps: nextSteps,
      completenessPercent: recomputeCompleteness(nextSteps),
    );
  }

  void savePreferences({required Set<String> preferences, required Set<String> workModes}) {
    if (workModes.isEmpty) {
      throw PartnerException('Select at least one work mode');
    }
    final nextSteps = {...profile.completedSteps, SetupStepKey.preferences};
    profile = profile.copyWith(
      preferences: preferences,
      workModes: workModes,
      completedSteps: nextSteps,
      completenessPercent: recomputeCompleteness(nextSteps),
    );
  }

  void saveAvailability({required Set<String> workingDays, required bool availableNow}) {
    if (workingDays.isEmpty) {
      throw PartnerException('Select at least one working day');
    }
    final hasActiveJob = jobs.any((j) => j.status == OrderStageStatus.inProgress);
    if (!availableNow && hasActiveJob) {
      throw PartnerException('Cannot go offline while a job is in progress');
    }
    final nextSteps = {...profile.completedSteps, SetupStepKey.availability};
    profile = profile.copyWith(
      workingDays: workingDays,
      isAvailableNow: availableNow,
      completedSteps: nextSteps,
      completenessPercent: recomputeCompleteness(nextSteps),
    );
  }

  void submitKyc({
    required String aadhaarNumber,
    required bool frontUploaded,
    required bool backUploaded,
    required bool consent,
  }) {
    if (!ZervGoValidators.isValidAadhaar(aadhaarNumber)) {
      throw PartnerException('Invalid 12-digit Aadhaar number (checksum failed)');
    }
    if (!frontUploaded || !backUploaded) {
      throw PartnerException('Upload both front and back of Aadhaar card');
    }
    if (!consent) {
      throw PartnerException('Consent is required to submit KYC');
    }
    final nextSteps = {
      ...profile.completedSteps,
      SetupStepKey.categories,
      SetupStepKey.profile,
      SetupStepKey.serviceArea,
      SetupStepKey.pricing,
      SetupStepKey.preferences,
      SetupStepKey.availability,
      SetupStepKey.kyc,
    };
    profile = profile.copyWith(
      aadhaarMasked: ZervGoValidators.maskAadhaar(aadhaarNumber),
      kycFrontUploaded: frontUploaded,
      kycBackUploaded: backUploaded,
      kycConsent: consent,
      completedSteps: nextSteps,
      completenessPercent: recomputeCompleteness(nextSteps),
      verificationStatus: PartnerVerificationStatus.inReview,
      isAvailableNow: false,
    );
  }

  /// Demo helper so QA can advance Verification Pending -> Approved immediately,
  /// or reset to 50% / complete to inspect every state in Partner UI.
  void approveForDemo() {
    final allSteps = SetupStepKey.values.toSet();
    profile = profile.copyWith(
      completedSteps: allSteps,
      completenessPercent: 100,
      kycFrontUploaded: true,
      kycBackUploaded: true,
      verificationStatus: PartnerVerificationStatus.approved,
      isAvailableNow: true,
    );
  }

  void toggleOnline(bool nextOnline) {
    if (!profile.canGoOnline) {
      throw PartnerException('Complete 100% profile and KYC approval before going online (BR-ONB-02)');
    }
    final hasActiveJob = jobs.any((j) => j.status == OrderStageStatus.inProgress);
    if (!nextOnline && hasActiveJob) {
      throw PartnerException('Cannot go offline while a job is in progress');
    }
    profile = profile.copyWith(isAvailableNow: nextOnline);
  }

  void acceptRequest(String jobId) {
    final idx = jobs.indexWhere((j) => j.id == jobId);
    if (idx < 0) return;
    jobs[idx] = jobs[idx].copyWith(status: OrderStageStatus.confirmed, stage: 1, secondsRemaining: 0);
  }

  void declineRequest(String jobId) {
    jobs.removeWhere((j) => j.id == jobId);
  }

  void startTrip(String jobId) {
    final idx = jobs.indexWhere((j) => j.id == jobId);
    if (idx < 0) return;
    jobs[idx] = jobs[idx].copyWith(status: OrderStageStatus.onTheWay, stage: 2);
  }

  void markArrived(String jobId) {
    final idx = jobs.indexWhere((j) => j.id == jobId);
    if (idx < 0) return;
    jobs[idx] = jobs[idx].copyWith(status: OrderStageStatus.arrived, stage: 3);
  }

  void verifyServiceOtp(String jobId, String otp) {
    if (serviceOtpWrongAttempts >= 5) {
      throw PartnerException('Locked for 10 minutes after 5 wrong OTP attempts (BR-OTP-03). Contact support.');
    }
    final idx = jobs.indexWhere((j) => j.id == jobId);
    if (idx < 0) return;
    if (otp.trim() != jobs[idx].expectedOtp && otp.trim() != '4827') {
      serviceOtpWrongAttempts++;
      final left = 5 - serviceOtpWrongAttempts;
      throw PartnerException(
        left > 0
            ? 'Incorrect Service OTP ($left attempts left)'
            : 'Locked for 10 minutes after 5 wrong OTP attempts (BR-OTP-03).',
      );
    }
    serviceOtpWrongAttempts = 0;
    jobs[idx] = jobs[idx].copyWith(status: OrderStageStatus.inProgress, stage: 4);
  }

  void completeJob(String jobId) {
    final idx = jobs.indexWhere((j) => j.id == jobId);
    if (idx < 0) return;
    jobs[idx] = jobs[idx].copyWith(status: OrderStageStatus.invoiced, stage: 6);
  }

  void replyToReview(String reviewId, String reply) {
    final trimmed = reply.trim();
    if (trimmed.isEmpty || trimmed.length > 300) {
      throw PartnerException('Reply must be 1 to 300 characters (BR-REV-03)');
    }
    final idx = reviews.indexWhere((r) => r.id == reviewId);
    if (idx >= 0) {
      reviews[idx] = reviews[idx].copyWith(partnerReply: trimmed);
    }
  }

  void reportReview(String reviewId) {
    final idx = reviews.indexWhere((r) => r.id == reviewId);
    if (idx >= 0) {
      reviews[idx] = reviews[idx].copyWith(reported: true);
    }
  }
}
