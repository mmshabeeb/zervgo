import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/zervgo_theme.dart';
import '../../../data/repositories/partner_repository.dart';
import '../../core/partner_state.dart';
import '../../core/widgets/zervgo_widgets.dart';

const _allPrefs = [
  'Available for overtime',
  'Willing to take risk-based work',
  'Available for night work',
  'Accepts contract-based work',
  'Available for holiday work',
  'Has insurance coverage',
  'Owns tools/equipment',
  'Can bring a support team',
];

const _allWorkModes = [
  'Contract Work',
  'Daily Work (8 Hours)',
  'Hourly Work',
  'Weekly Work',
  'Half Day Work',
];

class StepPreferencesScreen extends ConsumerStatefulWidget {
  const StepPreferencesScreen({super.key});

  @override
  ConsumerState<StepPreferencesScreen> createState() => _StepPreferencesScreenState();
}

class _StepPreferencesScreenState extends ConsumerState<StepPreferencesScreen> {
  late Set<String> _prefs;
  late Set<String> _modes;

  @override
  void initState() {
    super.initState();
    final p = ref.read(partnerControllerProvider).profile;
    _prefs = Set.of(p.preferences);
    _modes = Set.of(p.workModes);
  }

  void _save({required bool next}) {
    try {
      ref.read(partnerControllerProvider.notifier).savePreferences(preferences: _prefs, workModes: _modes);
      if (next) {
        context.push('/setup/availability');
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
      stepNumber: 5,
      completenessPercent: profile.completenessPercent,
      title: 'Your work preferences',
      subtitle: 'Let customers know what kind of work and support you offer.',
      primaryLabel: 'Continue',
      onPrimary: () => _save(next: true),
      onDoItLater: () => context.go('/home'),
      onBack: () => context.pop(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _allPrefs.length,
              separatorBuilder: (_, _) => Divider(height: 1, color: line),
              itemBuilder: (context, idx) {
                final item = _allPrefs[idx];
                final active = _prefs.contains(item);
                return ListTile(
                  dense: true,
                  onTap: () {
                    setState(() {
                      if (active) {
                        _prefs.remove(item);
                      } else {
                        _prefs.add(item);
                      }
                    });
                  },
                  title: Text(item, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                  trailing: Icon(
                    active ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                    color: active ? ZervGoColors.red : ZervGoColors.textMuted,
                    size: 20,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 18),
          Center(child: Text('Work modes', style: Theme.of(context).textTheme.titleMedium)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _allWorkModes.map((mode) {
              final active = _modes.contains(mode);
              return ChoiceChip(
                label: Text(mode),
                selected: active,
                selectedColor: ZervGoColors.red,
                labelStyle: TextStyle(
                  color: active ? Colors.white : Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                onSelected: (_) {
                  setState(() {
                    if (active) {
                      _modes.remove(mode);
                    } else {
                      _modes.add(mode);
                    }
                  });
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
