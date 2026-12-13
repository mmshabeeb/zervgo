import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/zervgo_theme.dart';
import '../../../core/validation/validators.dart';
import '../../core/partner_state.dart';

class EarningsTabScreen extends ConsumerWidget {
  const EarningsTabScreen({super.key});

  Future<void> _editBank(BuildContext context, WidgetRef ref, String current) async {
    final ctrl = TextEditingController(text: current);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Verified bank account', style: TextStyle(fontWeight: FontWeight.w800)),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'Bank name & masked account'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (ctrl.text.trim().isNotEmpty) {
                ref.read(partnerControllerProvider.notifier).updateBankAccount(ctrl.text.trim());
              }
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(partnerControllerProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final success = isDark ? ZervGoColors.successDark : ZervGoColors.successLight;

    const dailyBars = [
      ('Mon', 0.35, false),
      ('Tue', 0.55, false),
      ('Wed', 0.45, false),
      ('Thu', 0.72, false),
      ('Fri', 0.58, false),
      ('Sat', 0.96, true),
      ('Sun', 0.62, false),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Earnings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Navy hero card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [ZervGoColors.navy, ZervGoColors.navy2]),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                const Text('This week', style: TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 4),
                const Text('₹9,400', style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text(
                  '11 jobs · 0% commission, you keep 100%',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const _SubTile(label: 'Today', value: '₹1,850'),
                    const SizedBox(width: 8),
                    const _SubTile(label: 'This month', value: '₹36,200'),
                    const SizedBox(width: 8),
                    _SubTile(label: 'Total jobs', value: '${state.profile.jobsCompleted}'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text('Daily earnings', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: dailyBars.map((b) {
                  final (day, ratio, highlight) = b;
                  return Column(
                    children: [
                      Container(
                        width: 26,
                        height: 110 * ratio,
                        decoration: BoxDecoration(
                          color: highlight ? ZervGoColors.red : ZervGoColors.textMuted.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(day, style: const TextStyle(fontSize: 11, color: ZervGoColors.textMuted)),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: ListTile(
              leading: const Icon(Icons.account_balance_outlined),
              title: const Text('Next payout · Monday', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
              subtitle: Text('₹9,400 to ${state.profile.bankAccountLabel}', style: const TextStyle(fontSize: 12, color: ZervGoColors.textMuted)),
              trailing: TextButton(
                onPressed: () => _editBank(context, ref, state.profile.bankAccountLabel),
                child: const Text('Edit', style: TextStyle(color: ZervGoColors.red, fontWeight: FontWeight.w800)),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text('Recent payments', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: state.transactions.map((tx) {
                return ListTile(
                  leading: Icon(
                    tx.isPayoutOutflow ? Icons.arrow_upward : Icons.arrow_downward,
                    color: tx.isPayoutOutflow ? ZervGoColors.red : success,
                    size: 18,
                  ),
                  title: Text(tx.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                  subtitle: Text(tx.subtitle, style: const TextStyle(fontSize: 12, color: ZervGoColors.textMuted)),
                  trailing: Text(
                    '${tx.isPayoutOutflow ? '' : '+'}${ZervGoValidators.formatInr(tx.amountPaise)}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: tx.isPayoutOutflow ? Theme.of(context).colorScheme.onSurface : success,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubTile extends StatelessWidget {
  const _SubTile({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10.5)),
            const SizedBox(height: 2),
            Text(value, style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}
