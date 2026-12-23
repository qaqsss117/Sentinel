import 'dart:io';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/manager/window_manager.dart' show WindowHeader;
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/theme/sentinel_theme.dart';
import 'package:fl_clash/xboard/features/connection/widgets/service_page_theme.dart';
import 'package:fl_clash/xboard/features/connection/widgets/style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// Saved preferences needed to draw the first page. Unreadable data falls back
/// to the defaults here and is reported by the regular initialization.
Future<Config> loadStartupConfig() async {
  Config? config;
  try {
    config = await preferences.getConfig();
  } catch (_) {}
  return config ?? Config(themeProps: defaultThemeProps);
}

/// Background of the main interface for the saved theme.
Color startupBackground(ThemeProps theme) {
  final dark = switch (theme.themeMode) {
    ThemeMode.dark => true,
    ThemeMode.light => false,
    ThemeMode.system =>
      WidgetsBinding.instance.platformDispatcher.platformBrightness ==
          Brightness.dark,
  };
  return VpnPalette(dark, dark && theme.pureBlack).base;
}

/// Hosts the pages shown before [Application] and its providers can run, in
/// the same window frame, theme and language as the main interface.
class StartupApp extends StatelessWidget {
  const StartupApp({
    super.key,
    required this.config,
    required this.windowHeader,
    required this.home,
  });

  final Config config;
  final bool windowHeader;
  final Widget home;

  @override
  Widget build(BuildContext context) {
    final theme = config.themeProps;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: appName,
      locale: utils.getLocaleForString(config.appSetting.locale),
      supportedLocales: AppLocalizations.delegate.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      themeMode: theme.themeMode,
      theme: SentinelTheme.build(brightness: Brightness.light),
      darkTheme: SentinelTheme.build(
        brightness: Brightness.dark,
        pureBlack: theme.pureBlack,
      ),
      builder: (_, child) => ServicePageTheme(
        child: windowHeader
            ? Column(
                children: [
                  WindowHeader(onClose: () => exit(0)),
                  Expanded(child: child!),
                ],
              )
            : child!,
      ),
      home: home,
    );
  }
}
