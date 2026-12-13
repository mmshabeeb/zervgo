import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/zervgo_theme.dart';
import '../../core/partner_state.dart';
import '../../core/widgets/zervgo_widgets.dart';

class ApprovedScreen extends ConsumerWidget {
  const ApprovedScreen({super.key});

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
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: success.withValues(alpha: 0.14),
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: success,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(Icons.verified_user_outlined, color: Colors.white, size: 30),
                ),
              ),
              const SizedBox(height: 22),
              Text('You are verified!', style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text(
                'Your profile is now live. Customers nearby can see and book you.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13.5),
              ),
              const SizedBox(height: 18),
              const Wrap(
                spacing: 10,
                children: [
                  VerifiedBadgeChip(label: 'ID Verified'),
                  VerifiedBadgeChip(label: 'Background Checked'),
                ],
              ),
              const SizedBox(height: 22),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: ZervGoColors.navy2.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          '0%',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Zero commission', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                            SizedBox(height: 2),
                            Text(
                              'Keep 100% of your earnings. Weekly bank payouts.',
                              style: TextStyle(fontSize: 12, color: ZervGoColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () {
                  ref.read(partnerControllerProvider.notifier).markApprovedSeen();
                  context.go('/home');
                },
                child: const Text('Go to my dashboard'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
