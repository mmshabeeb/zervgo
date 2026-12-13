import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/zervgo_theme.dart';
import '../../../core/validation/validators.dart';
import '../../../data/repositories/partner_repository.dart';
import '../../../domain/models/partner_models.dart';
import '../../core/partner_state.dart';
import '../../core/widgets/zervgo_widgets.dart';

class JobsTabScreen extends ConsumerStatefulWidget {
  const JobsTabScreen({super.key});

  @override
  ConsumerState<JobsTabScreen> createState() => _JobsTabScreenState();
}

class _JobsTabScreenState extends ConsumerState<JobsTabScreen> {
  String _tab = 'new';

  Future<void> _showOtpDialog(PartnerJob job) async {
    final otpCtrl = TextEditingController();
    String? error;
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Enter Service OTP', style: TextStyle(fontWeight: FontWeight.w800)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Ask ${job.customerName} for the 4-digit Service OTP (demo: ${job.expectedOtp}).'),
                  const SizedBox(height: 12),
                  TextField(
                    controller: otpCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    decoration: const InputDecoration(counterText: '', hintText: '4-digit OTP'),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: ZervGoColors.red, fontSize: 12.5, fontWeight: FontWeight.w600)),
                  ],
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: () {
                    try {
                      ref.read(partnerControllerProvider.notifier).verifyServiceOtp(job.id, otpCtrl.text);
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Service OTP verified. Work started!')),
                      );
                    } on PartnerException catch (e) {
                      setDialogState(() => error = e.message);
                    }
                  },
                  child: const Text('Verify & Start'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(partnerControllerProvider);
    final ctrl = ref.read(partnerControllerProvider.notifier);

    final newJobs = state.jobs.where((j) => j.status == OrderStageStatus.requested).toList();
    final upcomingJobs = state.jobs.where((j) => j.status == OrderStageStatus.confirmed).toList();
    final ongoingJobs = state.jobs
        .where((j) =>
            j.status == OrderStageStatus.onTheWay ||
            j.status == OrderStageStatus.arrived ||
            j.status == OrderStageStatus.inProgress)
        .toList();
    final completedJobs = state.jobs
        .where((j) => j.status == OrderStageStatus.completed || j.status == OrderStageStatus.invoiced)
        .toList();

    final tabs = [
      ('new', 'New', newJobs.length),
      ('upcoming', 'Upcoming', upcomingJobs.length),
      ('ongoing', 'Ongoing', ongoingJobs.length),
      ('completed', 'Completed', completedJobs.length),
    ];

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final line = isDark ? ZervGoColors.lineDark : ZervGoColors.lineLight;

    return Scaffold(
      appBar: AppBar(title: const Text('Jobs')),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: line))),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: tabs.map((t) {
                final (key, label, count) = t;
                final active = _tab == key;
                return InkWell(
                  onTap: () => setState(() => _tab = key),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: active ? ZervGoColors.red : Colors.transparent, width: 2.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                            color: active ? Theme.of(context).colorScheme.onSurface : ZervGoColors.textMuted,
                          ),
                        ),
                        if ((key == 'new' || key == 'ongoing') && count > 0) ...[
                          const SizedBox(width: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: ZervGoColors.red,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '$count',
                              style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: ListView(
                key: ValueKey(_tab),
                padding: const EdgeInsets.all(16),
                children: [
                  if (_tab == 'new') ...[
                    ...newJobs.map((j) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _RequestTile(
                            job: j,
                            onAccept: () => ctrl.acceptRequest(j.id),
                            onDecline: () => ctrl.declineRequest(j.id),
                          ),
                        )),
                    if (ongoingJobs.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text('Ongoing job', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 10),
                      ...ongoingJobs.map((j) => _OngoingJobCard(
                            job: j,
                            onStartTrip: () => ctrl.startTrip(j.id),
                            onArrived: () => ctrl.markArrived(j.id),
                            onEnterOtp: () => _showOtpDialog(j),
                            onComplete: () => ctrl.completeJob(j.id),
                          )),
                    ],
                  ],
                  if (_tab == 'upcoming')
                    ...upcomingJobs.map((j) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _OngoingJobCard(
                            job: j,
                            onStartTrip: () {
                              ctrl.startTrip(j.id);
                              setState(() => _tab = 'ongoing');
                            },
                            onArrived: () => ctrl.markArrived(j.id),
                            onEnterOtp: () => _showOtpDialog(j),
                            onComplete: () => ctrl.completeJob(j.id),
                          ),
                        )),
                  if (_tab == 'ongoing')
                    ...ongoingJobs.map((j) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _OngoingJobCard(
                            job: j,
                            onStartTrip: () => ctrl.startTrip(j.id),
                            onArrived: () => ctrl.markArrived(j.id),
                            onEnterOtp: () => _showOtpDialog(j),
                            onComplete: () => ctrl.completeJob(j.id),
                          ),
                        )),
                  if (_tab == 'completed')
                    ...completedJobs.map((j) => Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            title: Text('${j.categoryName} · ${j.customerName}', style: const TextStyle(fontWeight: FontWeight.w800)),
                            subtitle: Text('${j.scheduleLabel} · ${j.areaLabel}', style: const TextStyle(fontSize: 12, color: ZervGoColors.textMuted)),
                            trailing: Text(
                              ZervGoValidators.formatInr(j.earningsPaise),
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                            ),
                          ),
                        )),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RequestTile extends StatelessWidget {
  const _RequestTile({required this.job, required this.onAccept, required this.onDecline});
  final PartnerJob job;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('NEW REQUEST', style: TextStyle(color: ZervGoColors.red, fontWeight: FontWeight.w800, fontSize: 11)),
                const Text('Expires in 02:30', style: TextStyle(fontSize: 11.5, color: ZervGoColors.textMuted)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: ZervGoColors.navy2, borderRadius: BorderRadius.circular(12)),
                  alignment: Alignment.center,
                  child: Text(job.customerInitials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${job.categoryName} · ${job.durationLabel}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                      Text('${job.scheduleLabel} · ${job.distanceKm} km', style: const TextStyle(fontSize: 12, color: ZervGoColors.textMuted)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('You earn', style: TextStyle(fontSize: 10.5, color: ZervGoColors.textMuted)),
                    Text(ZervGoValidators.formatInr(job.earningsPaise), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: OutlinedButton(onPressed: onDecline, child: const Text('Decline'))),
                const SizedBox(width: 10),
                Expanded(child: ElevatedButton(onPressed: onAccept, child: const Text('Accept'))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _OngoingJobCard extends StatelessWidget {
  const _OngoingJobCard({
    required this.job,
    required this.onStartTrip,
    required this.onArrived,
    required this.onEnterOtp,
    required this.onComplete,
  });

  final PartnerJob job;
  final VoidCallback onStartTrip;
  final VoidCallback onArrived;
  final VoidCallback onEnterOtp;
  final VoidCallback onComplete;

  String get _stageSubtitle {
    switch (job.status) {
      case OrderStageStatus.confirmed:
        return 'Confirmed · ready to start trip';
      case OrderStageStatus.onTheWay:
        return 'On the way · sharing live location';
      case OrderStageStatus.arrived:
        return 'Arrived · waiting for Service OTP';
      case OrderStageStatus.inProgress:
        return 'Work in progress';
      default:
        return 'Completed';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final success = isDark ? ZervGoColors.successDark : ZervGoColors.successLight;

    String actionLabel = 'Start trip';
    VoidCallback actionFn = onStartTrip;
    if (job.status == OrderStageStatus.onTheWay) {
      actionLabel = 'I have arrived';
      actionFn = onArrived;
    } else if (job.status == OrderStageStatus.arrived) {
      actionLabel = 'Enter OTP to start';
      actionFn = onEnterOtp;
    } else if (job.status == OrderStageStatus.inProgress) {
      actionLabel = 'Mark complete';
      actionFn = onComplete;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${job.categoryName} · ${job.customerName}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                Text('Stage ${job.stage} of 6', style: TextStyle(color: success, fontSize: 12, fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 4),
            Text(_stageSubtitle, style: const TextStyle(fontSize: 12, color: ZervGoColors.textMuted)),
            const SizedBox(height: 10),
            StageProgressBar(stage: job.stage),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: ElevatedButton(onPressed: actionFn, child: Text(actionLabel)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Masked call started to ${job.customerName}')),
                    ),
                    child: const Text('Call'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
