import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/zervgo_theme.dart';
import '../../../data/repositories/partner_repository.dart';
import '../../../domain/models/partner_models.dart';
import '../../core/partner_state.dart';
import '../../core/widgets/zervgo_widgets.dart';

class StepPricingScreen extends ConsumerStatefulWidget {
  const StepPricingScreen({super.key});

  @override
  ConsumerState<StepPricingScreen> createState() => _StepPricingScreenState();
}

class _StepPricingScreenState extends ConsumerState<StepPricingScreen> {
  late final TextEditingController _hourlyCtrl;
  late final TextEditingController _halfCtrl;
  late final TextEditingController _dailyCtrl;
  late final TextEditingController _weeklyCtrl;
  late final TextEditingController _sqftCtrl;
  late Set<String> _contracts;

  @override
  void initState() {
    super.initState();
    final pr = ref.read(partnerControllerProvider).profile.pricing;
    _hourlyCtrl = TextEditingController(text: '${pr.hourlyPaise ~/ 100}');
    _halfCtrl = TextEditingController(text: '${pr.halfDayPaise ~/ 100}');
    _dailyCtrl = TextEditingController(text: '${pr.dailyPaise ~/ 100}');
    _weeklyCtrl = TextEditingController(text: '${pr.weeklyPaise ~/ 100}');
    _sqftCtrl = TextEditingController(text: '${pr.perSqftPaise ~/ 100}');
    _contracts = Set.of(pr.contractTypes);
  }

  @override
  void dispose() {
    _hourlyCtrl.dispose();
    _halfCtrl.dispose();
    _dailyCtrl.dispose();
    _weeklyCtrl.dispose();
    _sqftCtrl.dispose();
    super.dispose();
  }

  void _save({required bool next}) {
    try {
      final pricing = PartnerPricing(
        hourlyPaise: (int.tryParse(_hourlyCtrl.text.trim()) ?? 0) * 100,
        halfDayPaise: (int.tryParse(_halfCtrl.text.trim()) ?? 0) * 100,
        dailyPaise: (int.tryParse(_dailyCtrl.text.trim()) ?? 0) * 100,
        weeklyPaise: (int.tryParse(_weeklyCtrl.text.trim()) ?? 0) * 100,
        contractTypes: _contracts,
        perSqftPaise: (int.tryParse(_sqftCtrl.text.trim()) ?? 0) * 100,
      );
      ref.read(partnerControllerProvider.notifier).savePricing(pricing);
      if (next) {
        context.push('/setup/preferences');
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

    final contractCards = const [
      ('fixed', 'Fixed price', 'One agreed amount'),
      ('per_hour', 'Per hour', 'Uses your hourly rate'),
      ('per_sqft', 'Per sq.ft', 'For painting, tiling'),
      ('per_work', 'Per work', 'Price for each task'),
    ];

    return WizardStepScaffold(
      stepNumber: 4,
      completenessPercent: profile.completenessPercent,
      title: 'Set your pricing',
      subtitle: 'Customers see these rates upfront. You keep 100% of what you earn.',
      primaryLabel: 'Continue',
      onPrimary: () => _save(next: true),
      onDoItLater: () => context.go('/home'),
      onBack: () => context.pop(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _RateRow(label: 'Hourly', hint: 'per hour', suffix: '/hr', controller: _hourlyCtrl),
          const SizedBox(height: 10),
          _RateRow(label: 'Half day', hint: 'up to 4 hours', suffix: '/half day', controller: _halfCtrl),
          const SizedBox(height: 10),
          _RateRow(label: 'Daily', hint: 'up to 8 hours', suffix: '/day', controller: _dailyCtrl),
          const SizedBox(height: 10),
          _RateRow(label: 'Weekly', hint: '6 working days', suffix: '/week', controller: _weeklyCtrl),
          const SizedBox(height: 20),
          Text('Contract type', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.25,
            children: contractCards.map((item) {
              final (key, title, desc) = item;
              final active = _contracts.contains(key);
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  setState(() {
                    if (active) {
                      _contracts.remove(key);
                    } else {
                      _contracts.add(key);
                    }
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardTheme.color,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: active ? ZervGoColors.red : line,
                      width: active ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                          if (active) const Icon(Icons.check, size: 15, color: ZervGoColors.red),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(desc, style: const TextStyle(fontSize: 11, color: ZervGoColors.textMuted)),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          if (_contracts.contains('per_sqft')) ...[
            const SizedBox(height: 14),
            _RateRow(label: 'Per sq.ft rate', hint: 'for area-based jobs', suffix: '/sq.ft', controller: _sqftCtrl),
          ],
        ],
      ),
    );
  }
}

class _RateRow extends StatelessWidget {
  const _RateRow({
    required this.label,
    required this.hint,
    required this.suffix,
    required this.controller,
  });

  final String label;
  final String hint;
  final String suffix;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
              Text(hint, style: const TextStyle(fontSize: 11.5, color: ZervGoColors.textMuted)),
            ],
          ),
        ),
        SizedBox(
          width: 170,
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(prefixText: '₹ ', suffixText: suffix),
          ),
        ),
      ],
    );
  }
}
