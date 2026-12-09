import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'routing/app_router.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/core/widgets/wide_screen_frame.dart';
import 'ui/favorites/view_models/price_alerts_view_model.dart';

class FeiraOnApp extends ConsumerWidget {
  const FeiraOnApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    // Liga o vigia dos alertas de preço dos favoritos (sem servidor).
    ref.watch(priceAlertWatcherProvider);

    return MaterialApp.router(
      title: 'FeiraOn',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
      // No computador o app ocupa a tela toda (ver WideScreenFrame).
      builder: (context, child) =>
          WideScreenFrame(child: child ?? const SizedBox.shrink()),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
