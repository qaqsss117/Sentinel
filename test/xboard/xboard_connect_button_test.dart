import 'dart:async';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/xboard/domain/domain.dart';
import 'package:fl_clash/xboard/features/auth/models/auth_state.dart';
import 'package:fl_clash/xboard/features/auth/providers/xboard_user_provider.dart';
import 'package:fl_clash/xboard/features/profile/profile.dart';
import 'package:fl_clash/xboard/features/subscription/widgets/xboard_connect_button.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestProfileImportNotifier extends ProfileImportNotifier {
  _TestProfileImportNotifier(super.ref, ImportState initialState) {
    state = initialState;
  }
}

class _TestXBoardUserAuthNotifier extends XBoardUserAuthNotifier {
  _TestXBoardUserAuthNotifier(this.authenticated);
  final bool authenticated;

  @override
  UserAuthState build() => UserAuthState(
        isAuthenticated: authenticated,
        isInitialized: true,
        subscriptionInfo: authenticated ? _subscription : null,
      );
}

const _subscription = DomainSubscription(
  subscribeUrl: 'https://example.com/subscription',
  email: 'user@example.com',
  uuid: 'test-user',
  planId: 1,
  transferLimit: 1024,
  uploadedBytes: 0,
  downloadedBytes: 0,
);

const _importedProfile = Profile(
  id: 'subscription-profile',
  autoUpdateDuration: Duration(days: 1),
  subscriptionInfo: SubscriptionInfo(),
);

Future<void> _pumpButton(
  WidgetTester tester, {
  required DomainSubscription? subscription,
  required bool isImporting,
  Profile? currentProfile,
  ImportStatus status = ImportStatus.idle,
  int? runTime,
  Future<void> Function(bool)? onToggle,
  bool authenticated = false,
  GoRouter? router,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (authenticated)
          xboardUserProvider.overrideWith(
            () => _TestXBoardUserAuthNotifier(true),
          ),
        startButtonSelectorStateProvider.overrideWithValue(
          const StartButtonSelectorState(isInit: true, hasProfile: true),
        ),
        runTimeProvider.overrideWithValue(runTime),
        currentProfileProvider.overrideWithValue(currentProfile),
        subscriptionInfoProvider.overrideWith((ref) => subscription),
        profileImportProvider.overrideWith(
          (ref) => _TestProfileImportNotifier(
            ref,
            ImportState(status: status, isImporting: isImporting),
          ),
        ),
      ],
      child: router != null
          ? MaterialApp.router(
              localizationsDelegates: [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
              ],
              supportedLocales: const [Locale('zh', 'CN')],
              locale: const Locale('zh', 'CN'),
              routerConfig: router,
            )
          : MaterialApp(
              localizationsDelegates: [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
              ],
              supportedLocales: const [Locale('zh', 'CN')],
              locale: const Locale('zh', 'CN'),
              home: Scaffold(body: XBoardConnectButton(onToggle: onToggle)),
            ),
    ),
  );
  await tester.pump();
}

Profile _expiredProfile() => Profile(
      id: 'subscription-profile',
      autoUpdateDuration: const Duration(days: 1),
      subscriptionInfo: SubscriptionInfo(
        expire: DateTime.now()
                .subtract(const Duration(days: 2))
                .millisecondsSinceEpoch ~/
            1000,
      ),
    );

GoRouter _routerWithPlans({required Future<void> Function(bool) onToggle}) =>
    GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => XBoardConnectButton(onToggle: onToggle),
        ),
        GoRoute(
          path: '/plans',
          builder: (_, __) => const Text('plans-page'),
        ),
      ],
    );

void main() {
  testWidgets(
    'waits for the command, prevents repeats and does not claim success',
    (tester) async {
      final completion = Completer<void>();
      var calls = 0;
      await _pumpButton(
        tester,
        subscription: _subscription,
        isImporting: false,
        currentProfile: _importedProfile,
        onToggle: (start) {
          expect(start, isTrue);
          calls++;
          return completion.future;
        },
      );
      await tester.tap(find.byType(InkWell));
      await tester.pump();
      expect(tester.widget<InkWell>(find.byType(InkWell)).onTap, isNull);
      expect(calls, 1);
      completion.complete();
      await tester.pump();
      expect(
        find.text(AppLocalizations.current.xboardStartProxy),
        findsOneWidget,
      );
      expect(find.text(AppLocalizations.current.xboardStopProxy), findsNothing);
    },
  );

  testWidgets('failed command restores retry without changing runtime', (
    tester,
  ) async {
    await _pumpButton(
      tester,
      subscription: _subscription,
      isImporting: false,
      currentProfile: _importedProfile,
      onToggle: (_) async => throw StateError('offline'),
    );
    await tester.tap(find.byType(InkWell));
    await tester.pump();
    expect(tester.widget<InkWell>(find.byType(InkWell)).onTap, isNotNull);
    expect(
      find.text(AppLocalizations.current.xboardOperationFailed),
      findsOneWidget,
    );
  });

  testWidgets(
    'can stop a running connection even if subscription is unavailable',
    (tester) async {
      bool? requested;
      await _pumpButton(
        tester,
        subscription: null,
        isImporting: true,
        runTime: 120000,
        onToggle: (start) async {
          requested = start;
        },
      );
      await tester.tap(find.byType(InkWell));
      await tester.pump();
      expect(requested, isFalse);
    },
  );

  testWidgets('disables connection before subscription is delivered', (
    tester,
  ) async {
    await _pumpButton(tester, subscription: null, isImporting: false);

    final button = tester.widget<InkWell>(find.byType(InkWell));
    expect(button.onTap, isNull);
  });

  testWidgets('disables connection while subscription is importing', (
    tester,
  ) async {
    await _pumpButton(tester, subscription: _subscription, isImporting: true);

    final button = tester.widget<InkWell>(find.byType(InkWell));
    expect(button.onTap, isNull);
  });

  testWidgets('enables connection after subscription import completes', (
    tester,
  ) async {
    await _pumpButton(
      tester,
      subscription: _subscription,
      isImporting: false,
      currentProfile: _importedProfile,
    );

    final button = tester.widget<InkWell>(find.byType(InkWell));
    expect(button.onTap, isNotNull);
  });

  testWidgets('keeps connection disabled after subscription import fails', (
    tester,
  ) async {
    await _pumpButton(
      tester,
      subscription: _subscription,
      isImporting: false,
      status: ImportStatus.failed,
    );

    final button = tester.widget<InkWell>(find.byType(InkWell));
    expect(button.onTap, isNull);
  });

  testWidgets('allows an existing subscription after refresh fails', (
    tester,
  ) async {
    await _pumpButton(
      tester,
      subscription: _subscription,
      currentProfile: _importedProfile,
      isImporting: false,
      status: ImportStatus.failed,
    );

    final button = tester.widget<InkWell>(find.byType(InkWell));
    expect(button.onTap, isNotNull);
  });

  testWidgets('expired subscription locks connection and opens plan purchase', (
    tester,
  ) async {
    var calls = 0;
    final router = _routerWithPlans(
      onToggle: (_) async {
        calls++;
      },
    );
    await _pumpButton(
      tester,
      subscription: _subscription,
      currentProfile: _expiredProfile(),
      isImporting: false,
      authenticated: true,
      router: router,
    );

    final t = AppLocalizations.current;
    expect(find.text(t.xboardSubscriptionExpired), findsWidgets);
    expect(find.textContaining('过期'), findsWidgets);
    expect(find.text(t.xboardConnectGlobalQualityNodes), findsNothing);

    await tester.tap(find.byType(InkWell));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(find.text('plans-page'), findsOneWidget);
    expect(
      router.routeInformationProvider.value.uri.queryParameters['planId'],
      '1',
    );
  });

  testWidgets('expired subscription still allows stopping a running connection', (
    tester,
  ) async {
    bool? requested;
    await _pumpButton(
      tester,
      subscription: _subscription,
      currentProfile: _expiredProfile(),
      isImporting: false,
      authenticated: true,
      runTime: 120000,
      onToggle: (start) async {
        requested = start;
      },
    );

    await tester.tap(find.byType(InkWell));
    await tester.pump();
    expect(requested, isFalse);
  });

  testWidgets('exhausted traffic also locks connection and opens plans', (
    tester,
  ) async {
    var calls = 0;
    final router = _routerWithPlans(
      onToggle: (_) async {
        calls++;
      },
    );
    await _pumpButton(
      tester,
      subscription: _subscription,
      currentProfile: Profile(
        id: 'subscription-profile',
        autoUpdateDuration: const Duration(days: 1),
        subscriptionInfo: const SubscriptionInfo(
          upload: 500,
          download: 500,
          total: 1000,
        ),
      ),
      isImporting: false,
      authenticated: true,
      router: router,
    );

    final t = AppLocalizations.current;
    expect(find.text(t.xboardTrafficExhausted), findsWidgets);
    await tester.tap(find.byType(InkWell));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(find.text('plans-page'), findsOneWidget);
  });

  testWidgets('server expiredAt locks connection even with stale profile header', (
    tester,
  ) async {
    var calls = 0;
    final router = _routerWithPlans(
      onToggle: (_) async {
        calls++;
      },
    );
    // Profile 订阅头没有过期信息（后台停用后配置下载失败，客户端仍持有旧配置）。
    await _pumpButton(
      tester,
      subscription: _subscription.copyWith(
        expiredAt: DateTime.now().subtract(const Duration(days: 2)),
      ),
      currentProfile: _importedProfile,
      isImporting: false,
      authenticated: true,
      router: router,
    );

    final t = AppLocalizations.current;
    expect(find.text(t.xboardSubscriptionExpired), findsWidgets);
    expect(find.text(t.xboardConnectGlobalQualityNodes), findsNothing);
    await tester.tap(find.byType(InkWell));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(find.text('plans-page'), findsOneWidget);
    expect(
      router.routeInformationProvider.value.uri.queryParameters['planId'],
      '1',
    );
  });
}
