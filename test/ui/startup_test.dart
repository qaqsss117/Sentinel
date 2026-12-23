import 'dart:io';

import 'package:fl_clash/common/constant.dart';
import 'package:fl_clash/legal/legal_pages.dart';
import 'package:fl_clash/manager/window_manager.dart' show WindowHeader;
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/startup.dart';
import 'package:fl_clash/xboard/features/connection/widgets/entry_page.dart';
import 'package:fl_clash/xboard/features/connection/widgets/style.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Config _config(ThemeMode mode, {bool pureBlack = false}) => Config(
  themeProps: ThemeProps(themeMode: mode, pureBlack: pureBlack),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('native window opens at the size Dart restores by default', () {
    final runner = File('windows/runner/main.cpp').readAsStringSync();
    expect(runner, contains('kDefaultWidth = 1200;'));
    expect(runner, contains('kDefaultHeight = 800;'));
  });

  testWidgets('unreadable preferences fall back to the default look', (
    tester,
  ) async {
    final config = await loadStartupConfig();
    expect(config.themeProps, defaultThemeProps);
    expect(config.windowProps, const WindowProps());
    expect(config.appSetting.silentLaunch, isFalse);
  });

  for (final (mode, black) in [
    (ThemeMode.dark, false),
    (ThemeMode.dark, true),
    (ThemeMode.light, false),
  ]) {
    testWidgets('startup window follows the saved theme: $mode $black', (
      tester,
    ) async {
      const channel = MethodChannel('window_manager');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (_) async => false);
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1200, 800);
      addTearDown(tester.view.reset);

      final config = _config(mode, pureBlack: black);
      Future<void> present(Widget page) async {
        await tester.pumpWidget(
          StartupApp(
            key: ValueKey(page.runtimeType),
            config: config,
            windowHeader: true,
            home: page,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
      }

      var accepted = false;
      await present(LegalConsentPage(onAccepted: () => accepted = true));
      final base = startupBackground(config.themeProps);
      void expectFrame() {
        final context = tester.element(find.byType(Scaffold));
        expect(context.palette.base, base);
        expect(Theme.of(context).scaffoldBackgroundColor, base);
        expect(Theme.of(context).colorScheme.primary, context.palette.accent);
        expect(find.byType(WindowHeader), findsOneWidget);
        expect(
          tester.getTopLeft(find.byType(EntryPage)).dy,
          tester.getSize(find.byType(WindowHeader)).height,
        );
        expect(tester.takeException(), isNull);
      }

      expectFrame();
      final brand = tester.getRect(find.byType(BrandMark));
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      await tester.tap(find.byKey(const Key('legal-consent-accept')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(accepted, isTrue);

      await present(const StartupView());
      expectFrame();
      expect(find.byType(LegalConsentPage), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text(appName), findsNWidgets(2));
      expect(tester.getRect(find.byType(BrandMark)), brand);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
