import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/zervgo_theme.dart';
import '../../core/partner_state.dart';
import '../../core/widgets/zervgo_widgets.dart';

class ProfileTabScreen extends ConsumerWidget {
  const ProfileTabScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(partnerControllerProvider);
    final profile = state.profile;
    final ctrl = ref.read(partnerControllerProvider.notifier);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final line = isDark ? ZervGoColors.lineDark : ZervGoColors.lineLight;

    final menuItems = [
      (Icons.grid_view_outlined, 'Categories and services', '/setup/categories'),
      (Icons.sell_outlined, 'Pricing and contract type', '/setup/pricing'),
      (Icons.location_on_outlined, 'Service area and availability', '/setup/area'),
      (Icons.description_outlined, 'KYC and documents', '/setup/kyc'),
    ];

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 22),
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [ZervGoColors.navy, ZervGoColors.navy2]),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
            ),
            child: SafeArea(
              bottom: false,
              child: Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.center,
                    child: const Text('SK', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(profile.name, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                        Text('${profile.phone} · Partner', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                      ],
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () => context.push('/setup/profile'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      minimumSize: const Size(64, 34),
                      side: const BorderSide(color: Colors.white38),
                    ),
                    child: const Text('Edit'),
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
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      CompletenessRing(percent: profile.completenessPercent, size: 54, strokeWidth: 5, fontSize: 13),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              profile.completenessPercent == 100 ? 'Profile complete' : 'Setup in progress',
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                            ),
                            Text(
                              profile.canGoOnline
                                  ? 'You are eligible for job requests'
                                  : 'Complete setup & verification to receive jobs',
                              style: const TextStyle(fontSize: 12, color: ZervGoColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Appearance', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                          Text(
                            state.themeMode == ThemeMode.dark
                                ? 'Dark theme'
                                : state.themeMode == ThemeMode.light
                                    ? 'Light theme'
                                    : 'System',
                            style: const TextStyle(fontSize: 12, color: ZervGoColors.textMuted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          (ThemeMode.light, Icons.wb_sunny_outlined, 'Light'),
                          (ThemeMode.dark, Icons.nightlight_outlined, 'Dark'),
                          (ThemeMode.system, Icons.devices_outlined, 'System'),
                        ].map((item) {
                          final (mode, icon, label) = item;
                          final active = state.themeMode == mode;
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 3),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () => ctrl.setThemeMode(mode),
                                child: Container(
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: active ? ZervGoColors.red : Colors.transparent,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: active ? ZervGoColors.red : line),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(icon, size: 15, color: active ? Colors.white : ZervGoColors.textMuted),
                                      const SizedBox(width: 5),
                                      Text(
                                        label,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: active ? Colors.white : Theme.of(context).colorScheme.onSurface,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Column(
                  children: [
                    ...menuItems.map((m) {
                      final (icon, label, route) = m;
                      return Column(
                        children: [
                          ListTile(
                            leading: Icon(icon, size: 20),
                            title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                            trailing: const Icon(Icons.chevron_right, size: 20),
                            onTap: () => context.push(route),
                          ),
                          Divider(height: 1, color: line),
                        ],
                      );
                    }),
                    ListTile(
                      leading: const Icon(Icons.account_balance_outlined, size: 20),
                      title: const Text('Bank and payouts', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                      trailing: const Icon(Icons.chevron_right, size: 20),
                      onTap: () => context.go('/earnings'),
                    ),
                    Divider(height: 1, color: line),
                    ListTile(
                      leading: const Icon(Icons.headset_mic_outlined, size: 20),
                      title: const Text('24/7 help and support', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                      trailing: const Icon(Icons.chevron_right, size: 20),
                      onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('ZervGo 24/7 Partner Support chat opened')),
                      ),
                    ),
                    Divider(height: 1, color: line),
                    ListTile(
                      leading: const Icon(Icons.logout, size: 20, color: ZervGoColors.red),
                      title: const Text('Log out', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: ZervGoColors.red)),
                      onTap: () {
                        ctrl.logout();
                        context.go('/auth/login');
                      },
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
