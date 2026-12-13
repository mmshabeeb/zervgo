import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models.dart';
import '../../state/providers.dart';
import '../theme/tokens.dart';

/// Bottom navigation: Home, Works, Bookings, Messages, Profile.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Home'),
    (Icons.grid_view_outlined, Icons.grid_view_rounded, 'Works'),
    (Icons.receipt_long_outlined, Icons.receipt_long_rounded, 'Bookings'),
    (Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded, 'Messages'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final z = context.z;
    final unread = ref.watch(unreadMessagesProvider);
    final ongoing = ref.watch(ordersProvider).where((o) => o.status.isOngoing).length;
    return Scaffold(
      body: shell,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
            color: z.surface, border: Border(top: BorderSide(color: z.line))),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: _NavItem(
                    icon: shell.currentIndex == i ? _items[i].$2 : _items[i].$1,
                    label: _items[i].$3,
                    active: shell.currentIndex == i,
                    badge: i == 3 ? unread : (i == 2 ? ongoing : 0),
                    onTap: () => shell.goBranch(i,
                        initialLocation: i == shell.currentIndex),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem(
      {required this.icon,
      required this.label,
      required this.active,
      required this.onTap,
      this.badge = 0});
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final color = active ? z.accent : z.textMuted;
    return Semantics(
      button: true,
      selected: active,
      label: badge > 0 ? '$label, $badge new' : label,
      child: InkWell(
        onTap: onTap,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Stack(clipBehavior: Clip.none, children: [
            Icon(icon, size: 24, color: color),
            if (badge > 0)
              Positioned(
                right: -8,
                top: -5,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  constraints: const BoxConstraints(minWidth: 16),
                  decoration: BoxDecoration(
                      color: ZColors.red, borderRadius: BorderRadius.circular(8)),
                  child: Text(badge > 9 ? '9+' : '$badge',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
                ),
              ),
          ]),
          const SizedBox(height: 3),
          Text(label,
              style: TextStyle(
                  fontSize: 11, fontWeight: active ? FontWeight.w800 : FontWeight.w600, color: color)),
        ]),
      ),
    );
  }
}
