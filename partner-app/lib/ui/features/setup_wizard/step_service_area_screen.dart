import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/zervgo_theme.dart';
import '../../core/partner_state.dart';
import '../../core/widgets/zervgo_widgets.dart';

class StepServiceAreaScreen extends ConsumerStatefulWidget {
  const StepServiceAreaScreen({super.key});

  @override
  ConsumerState<StepServiceAreaScreen> createState() => _StepServiceAreaScreenState();
}

class _StepServiceAreaScreenState extends ConsumerState<StepServiceAreaScreen> {
  late String _address;
  late double _radiusKm;
  late bool _availableNow;

  @override
  void initState() {
    super.initState();
    final p = ref.read(partnerControllerProvider).profile;
    _address = p.baseAddress;
    _radiusKm = p.radiusKm.toDouble();
    _availableNow = p.isAvailableNow;
  }

  void _save({required bool next}) {
    ref.read(partnerControllerProvider.notifier).saveServiceArea(
          address: _address,
          radiusKm: _radiusKm.round(),
          availableNow: _availableNow,
        );
    if (next) {
      context.push('/setup/pricing');
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(partnerControllerProvider).profile;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final line = isDark ? ZervGoColors.lineDark : ZervGoColors.lineLight;

    return WizardStepScaffold(
      stepNumber: 3,
      completenessPercent: profile.completenessPercent,
      title: 'Where do you work?',
      subtitle: 'Pick your base location and how far you will travel for jobs.',
      primaryLabel: 'Continue',
      onPrimary: () => _save(next: true),
      onDoItLater: () => context.go('/home'),
      onBack: () => context.pop(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            child: SwitchListTile(
              title: const Text('Available for work now', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
              subtitle: const Text('Customers nearby can book you after approval', style: TextStyle(fontSize: 12)),
              activeThumbColor: Colors.white,
              activeTrackColor: ZervGoColors.red,
              value: _availableNow,
              onChanged: (v) => setState(() => _availableNow = v),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.location_on_outlined, color: ZervGoColors.red),
              title: Text(_address, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
              trailing: TextButton(
                onPressed: () {
                  setState(() {
                    _address = _address.contains('Indiranagar')
                        ? 'Koramangala 4th Block, Bengaluru'
                        : 'Indiranagar, Bengaluru';
                  });
                },
                child: const Text('Change', style: TextStyle(color: ZervGoColors.red, fontWeight: FontWeight.w800)),
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Real-time interactive radius preview circle
          Container(
            height: 220,
            width: double.infinity,
            decoration: BoxDecoration(
              color: isDark ? ZervGoColors.surfaceDark : const Color(0xFFEAF0FA),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: line),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  width: 60 + (_radiusKm / 25) * 140,
                  height: 60 + (_radiusKm / 25) * 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: ZervGoColors.red.withValues(alpha: 0.14),
                    border: Border.all(color: ZervGoColors.red, width: 1.8),
                  ),
                ),
                const Icon(Icons.location_on, color: ZervGoColors.red, size: 34),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('How far will you travel?', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
              Text(
                '${_radiusKm.round()} km',
                style: const TextStyle(color: ZervGoColors.red, fontWeight: FontWeight.w800, fontSize: 15),
              ),
            ],
          ),
          Slider(
            value: _radiusKm,
            min: 1,
            max: 25,
            divisions: 24,
            activeColor: ZervGoColors.red,
            onChanged: (v) => setState(() => _radiusKm = v),
          ),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('1 km', style: TextStyle(fontSize: 11.5, color: ZervGoColors.textMuted)),
              Text('25 km', style: TextStyle(fontSize: 11.5, color: ZervGoColors.textMuted)),
            ],
          ),
        ],
      ),
    );
  }
}
