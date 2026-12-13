import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/zervgo_theme.dart';
import '../../../core/validation/validators.dart';
import '../../../data/repositories/partner_repository.dart';
import '../../../domain/models/partner_models.dart';
import '../../core/partner_state.dart';
import '../../core/widgets/zervgo_widgets.dart';

class HomeTabScreen extends ConsumerStatefulWidget {
  const HomeTabScreen({super.key});

  @override
  ConsumerState<HomeTabScreen> createState() => _HomeTabScreenState();
}

class _HomeTabScreenState extends ConsumerState<HomeTabScreen> {
  int _countdown = 150;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_countdown > 0) setState(() => _countdown--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _routeForStep(SetupStepKey step) {
    switch (step) {
      case SetupStepKey.categories:
        return '/setup/categories';
      case SetupStepKey.profile:
        return '/setup/profile';
      case SetupStepKey.serviceArea:
        return '/setup/area';
      case SetupStepKey.pricing:
        return '/setup/pricing';
      case SetupStepKey.preferences:
        return '/setup/preferences';
      case SetupStepKey.availability:
        return '/setup/availability';
      case SetupStepKey.kyc:
        return '/setup/kyc';
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(partnerControllerProvider);
    final profile = state.profile;
    final ctrl = ref.read(partnerControllerProvider.notifier);

    if (!profile.canGoOnline) {
      return _IncompleteHomeView(
        profile: profile,
        onContinueSetup: () {
          final next = SetupStepKey.values.firstWhere(
            (s) => !profile.completedSteps.contains(s),
            orElse: () => SetupStepKey.kyc,
          );
          context.push(_routeForStep(next));
        },
        onPreviewVerified: () {
          ctrl.approveForDemo();
        },
      );
    }

    final newRequests = state.jobs.where((j) => j.status == OrderStageStatus.requested).toList();
    final upcoming = state.jobs.where((j) => j.status == OrderStageStatus.confirmed).toList();
    final mins = (_countdown ~/ 60).toString().padLeft(2, '0');
    final secs = (_countdown % 60).toString().padLeft(2, '0');

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [ZervGoColors.navy, ZervGoColors.navy2],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Row(
                    children: [
                      const ZervGoLogo(height: 30, markOnly: true),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Good evening', style: TextStyle(color: Colors.white70, fontSize: 12)),
                            Text(
                              profile.name,
                              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              profile.isAvailableNow ? 'Online' : 'Offline',
                              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(width: 6),
                            SizedBox(
                              height: 26,
                              child: Switch(
                                value: profile.isAvailableNow,
                                activeThumbColor: Colors.white,
                                activeTrackColor: ZervGoColors.red,
                                onChanged: (v) {
                                  try {
                                    ctrl.toggleOnline(v);
                                  } on PartnerException catch (e) {
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const _HeroStatTile(label: 'Today', value: '₹1,850', sub: '2 jobs'),
                      const SizedBox(width: 8),
                      const _HeroStatTile(label: 'This week', value: '₹9,400', sub: '11 jobs'),
                      const SizedBox(width: 8),
                      _HeroStatTile(
                        label: 'Rating',
                        value: '${profile.ratingAvg}',
                        sub: '${profile.ratingCount} reviews',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverList.list(
            children: [
              if (newRequests.isNotEmpty) ...[
                _NewRequestCard(
                  job: newRequests.first,
                  timerText: '$mins:$secs',
                  onAccept: () {
                    ctrl.acceptRequest(newRequests.first.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Job accepted! Added to Upcoming jobs.')),
                    );
                  },
                  onDecline: () => ctrl.declineRequest(newRequests.first.id),
                ),
                const SizedBox(height: 18),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Upcoming jobs', style: Theme.of(context).textTheme.titleLarge),
                  TextButton(
                    onPressed: () => context.go('/jobs'),
                    child: const Text('See all', style: TextStyle(color: ZervGoColors.red, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...upcoming.map((j) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ListTile(
                        onTap: () => context.go('/jobs'),
                        leading: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: ZervGoColors.navy2,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            j.customerInitials,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                          ),
                        ),
                        title: Text('${j.categoryName} · ${j.customerName}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                        subtitle: Text('${j.scheduleLabel} · ${j.distanceKm} km', style: const TextStyle(fontSize: 12, color: ZervGoColors.textMuted)),
                        trailing: Text(
                          ZervGoValidators.formatInr(j.earningsPaise),
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                        ),
                      ),
                    ),
                  )),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: ZervGoColors.navy2.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.lock_outline, size: 18, color: ZervGoColors.navy2),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Ask the customer for the Service OTP when you arrive. Work starts after it is verified.',
                        style: TextStyle(fontSize: 12, height: 1.35),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeroStatTile extends StatelessWidget {
  const _HeroStatTile({required this.label, required this.value, required this.sub});
  final String label;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(sub, style: const TextStyle(color: Colors.white70, fontSize: 10.5)),
          ],
        ),
      ),
    );
  }
}

class _NewRequestCard extends StatelessWidget {
  const _NewRequestCard({
    required this.job,
    required this.timerText,
    required this.onAccept,
    required this.onDecline,
  });

  final PartnerJob job;
  final String timerText;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: ZervGoColors.red, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('New job request', style: TextStyle(color: ZervGoColors.red, fontWeight: FontWeight.w800, fontSize: 12)),
                Text('Expires in $timerText', style: const TextStyle(fontSize: 12, color: ZervGoColors.textMuted)),
              ],
            ),
            const SizedBox(height: 8),
            Text('${job.categoryName} · ${job.durationLabel}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('${job.scheduleLabel} · ${job.areaLabel}, ${job.distanceKm} km away', style: const TextStyle(fontSize: 12.5, color: ZervGoColors.textMuted)),
            const SizedBox(height: 2),
            Text(job.notes, style: const TextStyle(fontSize: 12.5, color: ZervGoColors.textMuted)),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('You earn', style: TextStyle(fontSize: 12.5, color: ZervGoColors.textMuted)),
                Text(
                  ZervGoValidators.formatInr(job.earningsPaise),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(onPressed: onDecline, child: const Text('Decline')),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(onPressed: onAccept, child: const Text('Accept')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _IncompleteHomeView extends StatelessWidget {
  const _IncompleteHomeView({
    required this.profile,
    required this.onContinueSetup,
    required this.onPreviewVerified,
  });

  final PartnerProfile profile;
  final VoidCallback onContinueSetup;
  final VoidCallback onPreviewVerified;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final line = isDark ? ZervGoColors.lineDark : ZervGoColors.lineLight;
    final remaining = SetupStepKey.values.where((s) => !profile.completedSteps.contains(s)).toList();

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [ZervGoColors.navy, ZervGoColors.navy2]),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
            ),
            child: SafeArea(
              bottom: false,
              child: Row(
                children: [
                  const ZervGoLogo(height: 28, markOnly: true),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Welcome', style: TextStyle(color: Colors.white70, fontSize: 12)),
                        Text(profile.name, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  Tooltip(
                    message: 'Complete 100% profile & KYC to go online',
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: const Row(
                        children: [
                          Text('Offline', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w700)),
                          SizedBox(width: 6),
                          Icon(Icons.lock_outline, size: 14, color: Colors.white70),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverList.list(
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          CompletenessRing(percent: profile.completenessPercent, size: 78, strokeWidth: 7, fontSize: 18),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Complete your profile', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                                const SizedBox(height: 4),
                                Text(
                                  '100% is required to get your first job.',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ...remaining.map((s) => Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(border: Border(top: BorderSide(color: line))),
                            child: Row(
                              children: [
                                const Icon(Icons.radio_button_unchecked, size: 18, color: ZervGoColors.textMuted),
                                const SizedBox(width: 10),
                                Expanded(child: Text(s.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5))),
                                Text('+${s.weight}%', style: const TextStyle(fontSize: 12.5, color: ZervGoColors.textMuted)),
                              ],
                            ),
                          )),
                      const SizedBox(height: 12),
                      ElevatedButton(onPressed: onContinueSetup, child: const Text('Continue setup')),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: line),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.lock_outline, color: ZervGoColors.textMuted),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Job requests are locked', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                          const SizedBox(height: 2),
                          Text(
                            'They unlock when your profile reaches 100% and KYC is approved.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: onPreviewVerified,
                child: const Text('Preview Verified Partner Home (QA Demo)'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
