import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/zervgo_theme.dart';

class PartnerShell extends StatelessWidget {
  const PartnerShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final line = isDark ? ZervGoColors.lineDark : ZervGoColors.lineLight;

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: line))),
        child: NavigationBar(
          height: 68,
          backgroundColor: Theme.of(context).cardTheme.color,
          indicatorColor: Colors.transparent,
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: (idx) => navigationShell.goBranch(
            idx,
            initialLocation: idx == navigationShell.currentIndex,
          ),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_outlined, color: ZervGoColors.red),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.work_outline),
              selectedIcon: Icon(Icons.work_outline, color: ZervGoColors.red),
              label: 'Jobs',
            ),
            NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_outlined),
              selectedIcon: Icon(Icons.account_balance_wallet_outlined, color: ZervGoColors.red),
              label: 'Earnings',
            ),
            NavigationDestination(
              icon: Icon(Icons.photo_library_outlined),
              selectedIcon: Icon(Icons.photo_library_outlined, color: ZervGoColors.red),
              label: 'Portfolio',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person_outline, color: ZervGoColors.red),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
