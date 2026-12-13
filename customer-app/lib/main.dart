import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/mock_backend.dart';
import 'data/models.dart';
import 'state/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final prefs = await SharedPreferences.getInstance();

  // Categories come from the shared contract (`contracts/categories.json`),
  // the same file the Admin panel manages.
  final raw = await rootBundle.loadString('assets/data/categories.json');
  final categories = (jsonDecode(raw) as List)
      .cast<Map<String, dynamic>>()
      .map(ServiceCategory.fromJson)
      .toList();

  final backend = MockBackend(categories: categories);

  // Restore the session (stands in for token validation + GET /v1/me).
  final saved = prefs.getString(PrefKeys.user);
  if (saved != null) {
    try {
      final j = jsonDecode(saved) as Map<String, dynamic>;
      backend.restoreSession(AppUser(
        id: j['id'] as String,
        name: j['name'] as String,
        phone: j['phone'] as String,
        email: (j['email'] as String?) ?? '',
      ));
    } catch (_) {
      await prefs.remove(PrefKeys.user);
    }
  }

  runApp(ProviderScope(
    // A failed mock call should surface immediately instead of silently retrying.
    retry: (_, _) => null,
    overrides: [
      sharedPrefsProvider.overrideWithValue(prefs),
      backendProvider.overrideWithValue(backend),
    ],
    child: const ZervGoApp(),
  ));
}
