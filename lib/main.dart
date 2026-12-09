import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const ProviderScope(child: NewchisanApp()));
}

class NewchisanApp extends StatelessWidget {
  const NewchisanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: '뉴치산',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: appRouter,
    );
  }
}
