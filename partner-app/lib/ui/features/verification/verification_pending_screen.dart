import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/zervgo_theme.dart';
import '../../core/partner_state.dart';

class VerificationPendingScreen extends ConsumerWidget {
  const VerificationPendingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final success = isDark ? ZervGoColors.successDark : ZervGoColors.successLight;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ZervGoColors.navy2.withValues(alpha: 0.12),
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: ZervGoColors.navy2,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.access_time, color: Colors.white, size: 28),
                ),
              ),
              const SizedBox(height: 20),
              Text('Verification in progress', style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text(
                'We are checking your Aadhaar and details. This usually takes under 24 hours. We will notify you as soon as you are approved.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13.5, height: 1.4),
              ),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _StepRow(
                        title: 'Profile and pricing saved',
                        subtitle: 'Categories, area and availability set',
                        color: success,
                        done: true,
                      ),
                      const SizedBox(height: 16),
                      _StepRow(
                        title: 'Aadhaar submitted',
                        subtitle: 'Front and back received',
                        color: success,
                        done: true,
                      ),
                      const SizedBox(height: 16),
                      const _StepRow(
                        title: 'Identity and background check',
                        subtitle: 'In review',
                        color: ZervGoColors.red,
                        done: false,
                        isCurrent: true,
                      ),
                      const SizedBox(height: 16),
                      const _StepRow(
                        title: 'Go live',
                        subtitle: 'Start receiving jobs',
                        color: ZervGoColors.textMuted,
                        done: false,
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () {
                  ref.read(partnerControllerProvider.notifier).approveForDemo();
                  context.go('/verification/approved');
                },
                child: const Text('Simulate Admin Approval (Demo)'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('ZervGo Support chat opened')),
                ),
                child: const Text('Contact support'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.title,
    required this.subtitle,
    required this.color,
    required this.done,
    this.isCurrent = false,
  });

  final String title;
  final String subtitle;
  final Color color;
  final bool done;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done || isCurrent ? color : color.withValues(alpha: 0.2),
          ),
          child: done ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
              Text(subtitle, style: const TextStyle(fontSize: 12, color: ZervGoColors.textMuted)),
            ],
          ),
        ),
      ],
    );
  }
}
