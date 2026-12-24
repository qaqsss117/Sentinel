import 'dart:convert';
import 'package:fl_clash/common/window.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/xboard/features/connection/providers/servers.dart';
import 'package:fl_clash/xboard/widgets/navigation/desktop_navigation_rail.dart';
import 'package:fl_clash/xboard/widgets/navigation/mobile_navigation_bar.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/common/constant.dart';
import 'package:fl_clash/xboard/features/connection/widgets/service_page_theme.dart';
import 'package:fl_clash/xboard/router/shell_layout.dart';
import 'package:fl_clash/xboard/router/auth_redirect.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  test('desktop uses available space and can resize from restored bounds', () {
    final options = desktopWindowOptions(
      const WindowProps(),
      const Size(1536, 912),
    );
    expect(options.size, const Size(1200, 800));
    expect(options.maximumSize, isNull);
    expect(options.minimumSize!.width, lessThan(834));
    final restored = desktopWindowOptions(
      const WindowProps(width: 834, height: 585, left: 50, top: 50),
      const Size(1366, 728),
    );
    expect(restored.size, const Size(834, 585));
    final moved = desktopWindowOptions(
      const WindowProps(left: 50, top: 50),
      const Size(1536, 912),
    );
    expect(moved.size, options.size);
    final small = desktopWindowOptions(
      const WindowProps(),
      const Size(1024, 680),
    );
    expect(small.size, const Size(1024, 680));
  });
  group('Server navigation', () {
    const group = Group(name: 'routes', type: GroupType.Selector);
    Server node(String name, int? delay) =>
        Server(group, Proxy(name: name, type: 'WireGuard'), false, delay);
    test(
      'recommendations prefer favorites then measured latency and skip duplicate names',
      () {
        final fast = node('Tokyo', 24);
        final favorite = node('Osaka', 42);
        final slow = node('Berlin', 120);
        final catalog = ServerCatalog([
          node('Pending', null),
          node('Timeout', -1),
          slow,
          favorite,
          fast,
          node('Tokyo', 64),
        ], fast);
        expect(catalog.recommendations({favorite.id}), [favorite, fast, slow]);
      },
    );
    test(
      'history is bounded, unique and persisted per profile even during initialization',
      () async {
        SharedPreferences.setMockInitialValues({});
        ProviderContainer open(String id) {
          final container = ProviderContainer(
            overrides: [
              currentProfileProvider.overrideWithValue(
                Profile(id: id, autoUpdateDuration: const Duration(days: 1)),
              ),
            ],
          );
          addTearDown(container.dispose);
          return container;
        }

        final a = open('one');
        final history = a.read(serverHistoryProvider.notifier);
        final first = node('A', 33);
        await history.toggle(first);
        for (var i = 0; i < 12; i++) {
          await history.record(node('Server $i', 50));
        }
        await history.record(node('Server 7', 40));
        final saved = a.read(serverHistoryProvider);
        expect(saved.recent, hasLength(10));
        expect(saved.recent.toSet(), hasLength(10));
        expect(saved.recent.first, node('Server 7', 40).id);
        final b = open('two');
        await b.read(serverHistoryProvider.notifier).record(first);
        expect(b.read(serverHistoryProvider).favorites, isEmpty);
        expect(b.read(serverHistoryProvider).recent, [first.id]);
        final again = open('one');
        final loaded = again.read(serverHistoryProvider.notifier);
        await loaded.toggle(first);
        expect(again.read(serverHistoryProvider).favorites, isEmpty);
        expect(again.read(serverHistoryProvider).recent, saved.recent);
        await loaded.record(null);
        expect(again.read(serverHistoryProvider).recent, isEmpty);
      },
    );
  });

  testWidgets('saved session exits loading and refresh keeps the active page', (
    tester,
  ) async {
    final auth = ValueNotifier((initialized: false, authenticated: false));
    final router = GoRouter(
      refreshListenable: auth,
      redirect: (_, state) => redirectForAuth(
        path: state.uri.path,
        isInitialized: auth.value.initialized,
        isAuthenticated: auth.value.authenticated,
      ),
      routes: [
        for (final path in ['/', '/loading', '/login', '/plans'])
          GoRoute(
            path: path,
            builder: (_, _) => Scaffold(body: Text(path)),
          ),
      ],
    );
    addTearDown(router.dispose);
    addTearDown(auth.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('/loading'), findsOneWidget);
    auth.value = (initialized: true, authenticated: true);
    await tester.pumpAndSettle();
    expect(find.text('/'), findsOneWidget);
    router.go('/plans');
    await tester.pumpAndSettle();
    router.refresh();
    await tester.pumpAndSettle();
    expect(find.text('/plans'), findsOneWidget);
    auth.value = (initialized: true, authenticated: false);
    await tester.pumpAndSettle();
    expect(find.text('/login'), findsOneWidget);
    auth.value = (initialized: true, authenticated: true);
    await tester.pumpAndSettle();
    expect(find.text('/'), findsOneWidget);
  });

  test('fresh install is dark; saved appearance and custom accent survive', () {
    expect(defaultThemeProps.themeMode, ThemeMode.dark);
    for (final mode in ThemeMode.values) {
      final original = ThemeProps(
        themeMode: mode,
        primaryColor: 0xFF12806F,
        pureBlack: true,
        textScale: const TextScale(enable: true, scale: 1.5),
      );
      expect(
        ThemeProps.safeFromJson(jsonDecode(jsonEncode(original))),
        original,
      );
    }
    final legacy = ThemeProps.safeFromJson({
      'primaryColor': 0xFFD8C0C3,
      'themeMode': 'light',
    });
    expect(legacy.primaryColor, defaultPrimaryColor);
    expect(legacy.themeMode, ThemeMode.light);
    expect(ThemeProps.safeFromJson({}).themeMode, ThemeMode.system);
    final black = ServicePageTheme.data(
      brightness: Brightness.dark,
      pureBlack: true,
    );
    expect(black.colorScheme.surface, Colors.black);
  });

  for (final platform in [TargetPlatform.android, TargetPlatform.windows]) {
    testWidgets(
      '$platform keeps five branches, drafts, detail return and back',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = platform == TargetPlatform.android
            ? const Size(390, 844)
            : const Size(1440, 900);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final paths = ['/', '/servers', '/details', '/plans', '/settings'];
        final router = GoRouter(
          routes: [
            StatefulShellRoute.indexedStack(
              builder: (_, _, shell) => AdaptiveShellLayout(child: shell),
              branches: [
                for (var i = 0; i < paths.length; i++)
                  StatefulShellBranch(
                    routes: [
                      GoRoute(
                        path: paths[i],
                        builder: (_, _) => _DraftPage(index: i),
                      ),
                    ],
                  ),
              ],
            ),
            GoRoute(
              path: '/detail',
              builder: (_, _) =>
                  Scaffold(appBar: AppBar(title: const Text('Detail'))),
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              runTimeProvider.overrideWithValue(null),
              serverCatalogProvider.overrideWithValue(
                const ServerCatalog([], null),
              ),
            ],
            child: MaterialApp.router(
              routerConfig: router,
              theme: ServicePageTheme.data(
                brightness: Brightness.dark,
              ).copyWith(platform: platform),
              locale: const Locale('en'),
              supportedLocales: AppLocalizations.delegate.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'preserve my draft');
        for (var i = 1; i < paths.length; i++) {
          final labels = platform == TargetPlatform.android
              ? ['Home', 'Servers', 'Details', 'Purchase subscription', 'Settings']
              : [
                  'Home',
                  'Server selection',
                  'Details',
                  'Purchase subscription',
                  'Privacy & settings',
                ];
          await tester.tap(find.text(labels[i]));
          await tester.pumpAndSettle();
          expect(find.text('Branch $i'), findsOneWidget);
        }
        router.push('/detail');
        await tester.pumpAndSettle();
        expect(find.byType(MobileNavigationBar), findsNothing);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Branch 4'), findsOneWidget);
        if (platform == TargetPlatform.android) {
          await tester.binding.handlePopRoute();
        } else {
          tester
              .widget<DesktopNavigationRail>(find.byType(DesktopNavigationRail))
              .onDestinationSelected(0);
        }
        await tester.pumpAndSettle();
        expect(find.text('preserve my draft'), findsOneWidget);
        if (platform == TargetPlatform.windows) {
          tester.view.physicalSize = const Size(850, 600);
          await tester.pumpAndSettle();
          expect(find.text('Server selection'), findsOneWidget);
          tester.view.physicalSize = const Size(740, 540);
          await tester.pumpAndSettle();
          expect(
            tester
                .widget<DesktopNavigationRail>(
                  find.byType(DesktopNavigationRail),
                )
                .extended,
            isFalse,
          );
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}

class _DraftPage extends StatefulWidget {
  const _DraftPage({required this.index});
  final int index;
  @override
  State<_DraftPage> createState() => _DraftPageState();
}

class _DraftPageState extends State<_DraftPage> {
  final controller = TextEditingController();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Text('Branch ${widget.index}'),
          TextField(controller: controller),
        ],
      ),
    ),
  );
}
