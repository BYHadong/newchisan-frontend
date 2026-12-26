import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/api_client.dart';
import 'models/models.dart';
import 'router/app_router.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ko_KR');
  usePathUrlStrategy();

  AppUser? restoredUser;
  String? restoredAccess;
  String? restoredRefresh;

  if (ApiConfig.requireAuthOnStart) {
    try {
      final prefs = await SharedPreferences.getInstance();
      restoredAccess = prefs.getString('auth_access_token');
      restoredRefresh = prefs.getString('auth_refresh_token');
      final userJson = prefs.getString('auth_user_json');
      if (userJson != null &&
          userJson.isNotEmpty &&
          restoredAccess != null &&
          restoredAccess.isNotEmpty) {
        final decoded = jsonDecode(userJson);
        if (decoded is Map<String, dynamic>) {
          restoredUser = AppUser.fromJson(decoded);
        }
      }
    } catch (_) {}
  }

  runApp(
    ProviderScope(
      overrides: [
        initialSessionProvider.overrideWithValue((
          user: restoredUser,
          access: restoredAccess,
          refresh: restoredRefresh,
        )),
      ],
      child: const NewchisanApp(),
    ),
  );
}

class NewchisanApp extends StatelessWidget {
  const NewchisanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: '뉴치산 통합 관리 사이트',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ko', 'KR'),
      supportedLocales: const [
        Locale('ko', 'KR'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildAppTheme(),
      routerConfig: appRouter,
    );
  }
}
