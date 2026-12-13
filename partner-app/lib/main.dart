import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/router/partner_router.dart';
import 'core/theme/zervgo_theme.dart';
import 'ui/core/partner_state.dart';

void main() {
  runApp(const ProviderScope(child: ZervGoPartnerApp()));
}

class ZervGoPartnerApp extends ConsumerWidget {
  const ZervGoPartnerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(partnerControllerProvider.select((s) => s.themeMode));
    final router = ref.watch(partnerRouterProvider);

    return MaterialApp.router(
      title: 'ZervGo Partner',
      debugShowCheckedModeBanner: false,
      theme: ZervGoTheme.light(),
      darkTheme: ZervGoTheme.dark(),
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
