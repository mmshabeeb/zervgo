import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/zervgo_theme.dart';
import '../../../domain/models/partner_models.dart';
import '../../core/partner_state.dart';
import '../../core/widgets/zervgo_widgets.dart';

class SetupIntroScreen extends ConsumerWidget {
  const SetupIntroScreen({super.key});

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
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(partnerControllerProvider);
    final profile = state.profile;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final line = isDark ? ZervGoColors.lineDark : ZervGoColors.lineLight;

    final nextStep = SetupStepKey.values.firstWhere(
      (s) => !profile.completedSteps.contains(s),
      orElse: () => SetupStepKey.categories,
    );

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            children: [
              Text(
                'Welcome, ${profile.name.split(' ').first}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 14),
              CompletenessRing(percent: profile.completenessPercent),
              const SizedBox(height: 16),
              Text(
                'Set up your partner profile',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 22),
              ),
              const SizedBox(height: 6),
              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: Theme.of(context).textTheme.bodySmall,
                  children: const [
                    TextSpan(text: 'Your profile must be '),
                    TextSpan(text: '100% complete', style: TextStyle(color: ZervGoColors.red, fontWeight: FontWeight.w700)),
                    TextSpan(text: ' before you can get your first job.'),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: Card(
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    itemCount: SetupStepKey.values.length,
                    separatorBuilder: (_, _) => Divider(height: 1, color: line),
                    itemBuilder: (context, idx) {
                      final step = SetupStepKey.values[idx];
                      final done = profile.completedSteps.contains(step);
                      return ListTile(
                        dense: true,
                        onTap: () => context.push(_routeForStep(step)),
                        leading: Icon(
                          done ? Icons.check_circle : Icons.radio_button_unchecked,
                          color: done
                              ? (isDark ? ZervGoColors.successDark : ZervGoColors.successLight)
                              : ZervGoColors.textMuted,
                          size: 20,
                        ),
                        title: Text(step.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                        trailing: Text(
                          '+${step.weight}%',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: done
                                ? (isDark ? ZervGoColors.successDark : ZervGoColors.successLight)
                                : ZervGoColors.textMuted,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: () => context.push(_routeForStep(nextStep)),
                child: Text(profile.completenessPercent > 0 ? 'Continue setup' : 'Start setup'),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => context.go('/home'),
                child: Text(
                  'Do it later',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isDark ? ZervGoColors.textSecondaryDark : ZervGoColors.navy,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
