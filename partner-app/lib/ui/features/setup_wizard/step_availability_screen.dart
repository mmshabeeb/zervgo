import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/zervgo_theme.dart';
import '../../../data/repositories/partner_repository.dart';
import '../../core/partner_state.dart';
import '../../core/widgets/zervgo_widgets.dart';

const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

class StepAvailabilityScreen extends ConsumerStatefulWidget {
  const StepAvailabilityScreen({super.key});

  @override
  ConsumerState<StepAvailabilityScreen> createState() => _StepAvailabilityScreenState();
}

class _StepAvailabilityScreenState extends ConsumerState<StepAvailabilityScreen> {
  late Set<String> _workingDays;
  late bool _availableNow;

  @override
  void initState() {
    super.initState();
    final p = ref.read(partnerControllerProvider).profile;
    _workingDays = Set.of(p.workingDays);
    _availableNow = p.isAvailableNow;
  }

  void _save({required bool next}) {
    try {
      ref.read(partnerControllerProvider.notifier).saveAvailability(
            workingDays: _workingDays,
            availableNow: _availableNow,
          );
      if (next) {
        context.push('/setup/kyc');
      } else {
        context.go('/home');
      }
    } on PartnerException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(partnerControllerProvider).profile;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final line = isDark ? ZervGoColors.lineDark : ZervGoColors.lineLight;

    return WizardStepScaffold(
      stepNumber: 6,
      completenessPercent: profile.completenessPercent,
      title: 'When are you available?',
      subtitle: 'Set your working days and current availability status.',
      primaryLabel: 'Continue',
      onPrimary: () => _save(next: true),
      onDoItLater: () => context.go('/home'),
      onBack: () => context.pop(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Available for work now', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            activeThumbColor: Colors.white,
            activeTrackColor: ZervGoColors.red,
            value: _availableNow,
            onChanged: (v) => setState(() => _availableNow = v),
          ),
          const SizedBox(height: 12),
          Center(child: Text('Working days', style: Theme.of(context).textTheme.titleMedium)),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 3.1,
            children: _days.sublist(0, 6).map((day) {
              final active = _workingDays.contains(day);
              return _DayCard(
                day: day,
                active: active,
                line: line,
                onTap: () => setState(() => active ? _workingDays.remove(day) : _workingDays.add(day)),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          _DayCard(
            day: 'Sunday',
            active: _workingDays.contains('Sunday'),
            line: line,
            onTap: () => setState(
              () => _workingDays.contains('Sunday')
                  ? _workingDays.remove('Sunday')
                  : _workingDays.add('Sunday'),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({required this.day, required this.active, required this.line, required this.onTap});
  final String day;
  final bool active;
  final Color line;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: active ? ZervGoColors.red : line, width: active ? 1.5 : 1),
        ),
        child: Row(
          children: [
            Icon(
              active ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              size: 18,
              color: active ? ZervGoColors.red : ZervGoColors.textMuted,
            ),
            const SizedBox(width: 10),
            Text(day, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
          ],
        ),
      ),
    );
  }
}
