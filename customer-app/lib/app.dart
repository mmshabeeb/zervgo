import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router.dart';
import 'core/theme/app_theme.dart';
import 'state/providers.dart';

class ZervGoApp extends ConsumerWidget {
  const ZervGoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final mode = ref.watch(themeModeProvider);
    return MaterialApp.router(
      title: 'ZervGo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: mode,
      routerConfig: router,
      builder: (context, child) {
        // Support dynamic type up to 130% (spec accessibility requirement).
        final mq = MediaQuery.of(context);
        final scale = mq.textScaler.clamp(minScaleFactor: 1, maxScaleFactor: 1.3);
        return MediaQuery(data: mq.copyWith(textScaler: scale), child: child!);
      },
    );
  }
}
