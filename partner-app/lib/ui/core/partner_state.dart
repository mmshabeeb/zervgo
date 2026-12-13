import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/validation/validators.dart';
import '../../data/repositories/partner_repository.dart';
import '../../domain/models/partner_models.dart';

class PartnerAppState {
  const PartnerAppState({
    required this.isAuthenticated,
    required this.onboardingSeen,
    required this.seenApprovedCelebration,
    required this.themeMode,
    required this.pendingPhone,
    required this.profile,
    required this.jobs,
    required this.gallery,
    required this.reviews,
    required this.transactions,
  });

  final bool isAuthenticated;
  final bool onboardingSeen;
  final bool seenApprovedCelebration;
  final ThemeMode themeMode;
  final String pendingPhone;
  final PartnerProfile profile;
  final List<PartnerJob> jobs;
  final List<PortfolioWorkItem> gallery;
  final List<PartnerReview> reviews;
  final List<PayoutTransaction> transactions;

  PartnerAppState copyWith({
    bool? isAuthenticated,
    bool? onboardingSeen,
    bool? seenApprovedCelebration,
    ThemeMode? themeMode,
    String? pendingPhone,
    PartnerProfile? profile,
    List<PartnerJob>? jobs,
    List<PortfolioWorkItem>? gallery,
    List<PartnerReview>? reviews,
  }) {
    return PartnerAppState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      onboardingSeen: onboardingSeen ?? this.onboardingSeen,
      seenApprovedCelebration: seenApprovedCelebration ?? this.seenApprovedCelebration,
      themeMode: themeMode ?? this.themeMode,
      pendingPhone: pendingPhone ?? this.pendingPhone,
      profile: profile ?? this.profile,
      jobs: jobs ?? this.jobs,
      gallery: gallery ?? this.gallery,
      reviews: reviews ?? this.reviews,
      transactions: transactions,
    );
  }
}

class PartnerController extends Notifier<PartnerAppState> {
  late final MockPartnerStore _store;

  @override
  PartnerAppState build() {
    _store = MockPartnerStore();
    return PartnerAppState(
      isAuthenticated: false,
      onboardingSeen: false,
      seenApprovedCelebration: false,
      themeMode: ThemeMode.system,
      pendingPhone: '9876543210',
      profile: _store.profile,
      jobs: List.unmodifiable(_store.jobs),
      gallery: List.unmodifiable(_store.gallery),
      reviews: List.unmodifiable(_store.reviews),
      transactions: List.unmodifiable(_store.transactions),
    );
  }

  void _syncStore() {
    state = state.copyWith(
      profile: _store.profile,
      jobs: List.unmodifiable(_store.jobs),
      gallery: List.unmodifiable(_store.gallery),
      reviews: List.unmodifiable(_store.reviews),
    );
  }

  void markOnboardingSeen() {
    state = state.copyWith(onboardingSeen: true);
  }

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
  }

  void requestOtp(String tenDigitPhone) {
    if (!ZervGoValidators.isValidIndianMobile(tenDigitPhone)) {
      throw PartnerException('Enter a valid 10-digit Indian mobile number starting 6–9');
    }
    state = state.copyWith(pendingPhone: tenDigitPhone.replaceAll(RegExp(r'\s+'), ''));
  }

  void verifyLoginOtp(String code) {
    if (code.trim().length != 4) {
      throw PartnerException('Enter the 4-digit OTP');
    }
    if (_store.otpWrongAttempts >= 5) {
      throw PartnerException('Too many wrong attempts. Locked for 15 minutes (BR-AUTH-02).');
    }
    // Accept 4827 or any 4-digit code except 0000 for demo testing
    if (code.trim() == '0000') {
      _store.otpWrongAttempts++;
      throw PartnerException('Incorrect code');
    }
    _store.otpWrongAttempts = 0;
    state = state.copyWith(
      isAuthenticated: true,
      onboardingSeen: true,
      profile: _store.profile.copyWith(phone: '+91 ${state.pendingPhone}'),
    );
  }

  void signInWithGoogleDemo() {
    state = state.copyWith(isAuthenticated: true, onboardingSeen: true);
  }

  void logout() {
    state = state.copyWith(isAuthenticated: false);
  }

  void saveCategories(List<String> ids) {
    _store.saveCategories(ids);
    _syncStore();
  }

  void saveProfile({
    required String name,
    required int yearsExperience,
    required String about,
    required List<String> languages,
    required List<String> workPhotos,
  }) {
    _store.saveProfile(
      name: name,
      yearsExperience: yearsExperience,
      about: about,
      languages: languages,
      workPhotos: workPhotos,
    );
    _syncStore();
  }

  void saveServiceArea({required String address, required int radiusKm, required bool availableNow}) {
    _store.saveServiceArea(address: address, radiusKm: radiusKm, availableNow: availableNow);
    _syncStore();
  }

  void savePricing(PartnerPricing pricing) {
    _store.savePricing(pricing);
    _syncStore();
  }

  void savePreferences({required Set<String> preferences, required Set<String> workModes}) {
    _store.savePreferences(preferences: preferences, workModes: workModes);
    _syncStore();
  }

  void saveAvailability({required Set<String> workingDays, required bool availableNow}) {
    _store.saveAvailability(workingDays: workingDays, availableNow: availableNow);
    _syncStore();
  }

  void submitKyc({
    required String aadhaarNumber,
    required bool frontUploaded,
    required bool backUploaded,
    required bool consent,
  }) {
    _store.submitKyc(
      aadhaarNumber: aadhaarNumber,
      frontUploaded: frontUploaded,
      backUploaded: backUploaded,
      consent: consent,
    );
    _syncStore();
  }

  void approveForDemo() {
    _store.approveForDemo();
    _syncStore();
  }

  void markApprovedSeen() {
    state = state.copyWith(seenApprovedCelebration: true);
  }

  void toggleOnline(bool nextOnline) {
    _store.toggleOnline(nextOnline);
    _syncStore();
  }

  void acceptRequest(String jobId) {
    _store.acceptRequest(jobId);
    _syncStore();
  }

  void declineRequest(String jobId) {
    _store.declineRequest(jobId);
    _syncStore();
  }

  void startTrip(String jobId) {
    _store.startTrip(jobId);
    _syncStore();
  }

  void markArrived(String jobId) {
    _store.markArrived(jobId);
    _syncStore();
  }

  void verifyServiceOtp(String jobId, String otp) {
    _store.verifyServiceOtp(jobId, otp);
    _syncStore();
  }

  void completeJob(String jobId) {
    _store.completeJob(jobId);
    _syncStore();
  }

  void replyToReview(String reviewId, String reply) {
    _store.replyToReview(reviewId, reply);
    _syncStore();
  }

  void reportReview(String reviewId) {
    _store.reportReview(reviewId);
    _syncStore();
  }

  void updateBankAccount(String label) {
    _store.profile = _store.profile.copyWith(bankAccountLabel: label);
    _syncStore();
  }
}

final partnerControllerProvider =
    NotifierProvider<PartnerController, PartnerAppState>(PartnerController.new);
