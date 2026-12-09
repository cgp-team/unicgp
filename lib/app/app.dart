import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unicgp/app/router.dart';
import 'package:unicgp/core/platform/harmony_intent_controller.dart';
import 'package:unicgp/core/settings/app_settings.dart';
import 'package:unicgp/core/theme/app_theme.dart';

class UniCgpApp extends ConsumerStatefulWidget {
  const UniCgpApp({super.key});

  @override
  ConsumerState<UniCgpApp> createState() => _UniCgpAppState();
}

class _UniCgpAppState extends ConsumerState<UniCgpApp> {
  @override
  void initState() {
    super.initState();
    ref.read(harmonyIntentControllerProvider);
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final settings = ref.watch(appSettingsProvider);
    final platformDark =
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final isDark = settings.themeMode == ThemeMode.dark ||
        (settings.themeMode == ThemeMode.system && platformDark);
    final overlay =
        isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor:
            isDark ? AppColors.darkSurface : AppColors.surface,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
      ),
      child: MaterialApp.router(
        title: '掌上客货邮',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: settings.themeMode,
        routerConfig: router,
        builder: (context, child) {
          if (!settings.largeText || child == null) {
            return child ?? const SizedBox.shrink();
          }
          final media = MediaQuery.of(context);
          final factor = media.textScaler.scale(14) / 14;
          return MediaQuery(
            data: media.copyWith(textScaler: TextScaler.linear(factor * 1.18)),
            child: child,
          );
        },
      ),
    );
  }
}
