import 'package:fl_clash/common/fixed.dart';
import 'package:fl_clash/manager/window_manager.dart'
    show WindowHeaderContainer, WindowHeader;
import 'package:fl_clash/xboard/features/connection/pages/servers_page.dart';
import 'package:fl_clash/xboard/features/connection/pages/details_page.dart';
import 'package:fl_clash/xboard/features/connection/pages/privacy_page.dart';
import 'package:fl_clash/legal/legal_pages.dart';
import 'package:fl_clash/xboard/features/connection/widgets/entry_page.dart';
import 'package:fl_clash/xboard/features/connection/widgets/frame.dart';
import 'package:fl_clash/xboard/features/connection/widgets/style.dart';
import 'package:fl_clash/xboard/features/connection/widgets/service_page_theme.dart';
import 'package:fl_clash/xboard/features/connection/widgets/traffic.dart';
import 'package:fl_clash/xboard/features/shared/widgets/notice_banner.dart';
import 'package:fl_clash/xboard/features/shared/widgets/xboard_outbound_mode.dart';
import 'package:fl_clash/xboard/features/payment/widgets/payment_waiting_overlay.dart';
import 'package:fl_clash/xboard/features/payment/models/payment_step.dart';
import 'package:fl_clash/xboard/features/payment/pages/payment_gateway_page.dart';
import 'package:fl_clash/xboard/features/payment/widgets/payment_method_selector_dialog.dart';
import 'package:fl_clash/xboard/features/invite/dialogs/theme_dialog.dart';
import 'package:fl_clash/xboard/features/update_check/widgets/update_dialog.dart';
import 'package:fl_clash/xboard/features/update_check/models/update_check_state.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/xboard/config/utils/config_file_loader.dart';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/xboard/domain/domain.dart';
import 'package:fl_clash/xboard/features/auth/auth.dart';
import 'package:fl_clash/xboard/features/initialization/initialization.dart';
import 'package:fl_clash/xboard/features/invite/pages/invite_page.dart';
import 'package:fl_clash/xboard/features/invite/providers/invite_provider.dart';
import 'package:fl_clash/xboard/features/latency/services/auto_latency_service.dart';
import 'package:fl_clash/xboard/features/notice/providers/notice_provider.dart';
import 'package:fl_clash/xboard/features/payment/pages/plans.dart';
import 'package:fl_clash/xboard/features/payment/pages/plan_purchase_page.dart';
import 'package:fl_clash/xboard/features/payment/providers/xboard_payment_provider.dart';
import 'package:fl_clash/xboard/features/profile/profile.dart';
import 'package:fl_clash/xboard/features/subscription/pages/xboard_home_page.dart';
import 'package:fl_clash/xboard/features/subscription/widgets/subscription_usage_card.dart';
import 'package:fl_clash/xboard/features/subscription/widgets/xboard_connect_button.dart';
import 'package:fl_clash/xboard/features/subscription/providers/xboard_subscription_provider.dart';
import 'package:fl_clash/xboard/features/ticket_support/pages/ticket_support_page.dart';
import 'package:fl_clash/xboard/infrastructure/storage/shared_prefs_storage.dart';
import 'package:fl_clash/xboard/router/shell_layout.dart';
import 'package:fl_clash/xboard/widgets/navigation/desktop_navigation_rail.dart';
import 'package:fl_clash/xboard/services/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_xboard_sdk/flutter_xboard_sdk.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _capture = bool.fromEnvironment('CAPTURE_UI');
const _refundMessage = '所有退款24小时内处理，如果无法原路退回，会使用支付宝口令红包';
const _plan = DomainPlan(
  id: 1,
  name: '星际畅游',
  groupId: 1,
  transferQuota: 200,
  monthlyPrice: 29,
  quarterlyPrice: 79,
  yearlyPrice: 279,
  speedLimit: 500,
  description: '全球优选线路 · 多设备连接\n高清流媒体与日常工作',
);
const _subscription = DomainSubscription(
  subscribeUrl: 'https://example.invalid/sub',
  email: 'preview@example.invalid',
  uuid: 'preview',
  planId: 1,
  planName: '星际畅游',
  transferLimit: 214748364800,
  uploadedBytes: 1073741824,
  downloadedBytes: 12884901888,
);
const _profile = Profile(
  id: 'preview',
  autoUpdateDuration: Duration(days: 1),
  subscriptionInfo: SubscriptionInfo(
    total: 214748364800,
    upload: 1073741824,
    download: 12884901888,
    expire: 1893456000,
  ),
);

class _ThemeSettings extends ThemeSetting {
  @override
  ThemeProps build() => defaultThemeProps;
}

class _AppSettings extends AppSetting {
  @override
  AppSettingProps build() => const AppSettingProps(locale: 'zh_CN');
}

class _Patch extends PatchClashConfig {
  @override
  ClashConfig build() => const ClashConfig();
}

class _Auth extends XBoardUserAuthNotifier {
  @override
  UserAuthState build() => const UserAuthState(isInitialized: true);
}

class _Plans extends XBoardSubscriptionNotifier {
  _Plans({this.empty = false});
  final bool empty;
  @override
  List<DomainPlan> build() => empty
      ? []
      : [
          _plan,
          _plan.copyWith(
            id: 2,
            name: '寰宇探索',
            monthlyPrice: 49,
            transferQuota: 500,
          ),
        ];
  @override
  Future<void> autoRefreshIfNeeded() async {}
  @override
  Future<void> refreshPlans() async {}
}

class _Payment extends XBoardPaymentNotifier {
  @override
  void build() {}
}

class _Invite extends InviteNotifier {
  _Invite({this.fail = false});
  final bool fail;
  @override
  InviteState build() => fail
      ? const InviteState(errorMessage: 'Connection unavailable')
      : const InviteState(
          inviteData: DomainInvite(
            codes: [DomainInviteCode(code: 'SENTINEL')],
            stats: InviteStats(
              invitedCount: 12,
              commissionRate: 20,
              totalCommission: 128,
              availableCommission: 96,
              pendingCommission: 32,
            ),
          ),
        );
  @override
  Future<void> refresh() async {}
  @override
  Future<DomainInviteCode?> generateInviteCode() async => null;
}

class _Notice extends NoticeNotifier {
  _Notice(super.ref, {bool includeRefund = false}) {
    state = NoticeState(
      notices: [
        DomainNotice(
          id: 1,
          title: '欢迎使用哨兵，随时随地畅享连接',
          content: '此页面使用固定模拟数据进行 UI 验证。',
          createdAt: DateTime(2026, 9, 21),
        ),
        if (includeRefund) ...[
          DomainNotice(
            id: 2,
            title: '已隐藏的退款规则',
            content: '已失效',
            isVisible: false,
            createdAt: DateTime(2026, 9, 22),
          ),
          DomainNotice(
            id: 3,
            title: '订单售后说明',
            content: '测试订单公告',
            tags: const ['退款'],
            createdAt: DateTime(2026, 9, 23),
          ),
        ],
      ],
    );
  }
  @override
  Future<void> fetchNotices() async {}
}

class _Import extends ProfileImportNotifier {
  _Import(super.ref) {
    state = const ImportState();
  }
}

class _Initialization extends XBoardInitializationNotifier {
  _Initialization(super.ref) {
    state = const InitializationState(status: InitializationStatus.ready);
  }
  @override
  Future<void> initialize() async {}
}

class _Tickets extends Fake implements TicketApi {
  _Tickets({this.fail = false, this.empty = false});
  final bool empty;
  final bool fail;
  final date = DateTime(2026, 9, 21, 10, 30);
  @override
  Future<List<TicketModel>> getTickets({
    int page = 1,
    int pageSize = 10,
  }) async {
    if (fail) throw StateError('Connection unavailable');
    if (empty) return [];
    return [
      TicketModel(
        id: 1,
        level: 1,
        replyStatus: 1,
        status: 0,
        subject: '连接使用帮助',
        createdAt: date,
        updatedAt: date,
        userId: 1,
      ),
    ];
  }

  @override
  Future<TicketDetailModel> getTicket(int id) async => TicketDetailModel(
    id: 1,
    level: 1,
    replyStatus: 1,
    status: 0,
    subject: '连接使用帮助',
    createdAt: date,
    updatedAt: date,
    userId: 1,
    messages: [
      TicketMessageModel(
        id: 1,
        ticketId: 1,
        isMe: true,
        message: '你好，请问如何切换连接线路？',
        createdAt: date,
        updatedAt: date,
      ),
      TicketMessageModel(
        id: 2,
        ticketId: 1,
        isMe: false,
        message: '您好，在首页点击当前节点，即可选择线路并查看延迟。我们随时为您提供帮助。',
        createdAt: date,
        updatedAt: date,
      ),
    ],
  );
}

class _Orders extends Fake implements OrderApi {
  _Orders(this.status);
  final int status;
  @override
  Future<List<OrderModel>> getOrders({int page = 1, int pageSize = 10}) async =>
      [OrderModel(tradeNo: 'SENTINEL-20260921-001', status: status)];
}

Future<void> _pumpScreen(
  WidgetTester tester,
  String route,
  Size size,
  Brightness brightness, {
  double textScale = 1,
  String language = 'zh',
  bool error = false,
  bool empty = false,
  bool windowFrame = false,
  bool includeRefund = false,
  int paymentStatus = 0,
  int? runTime,
}) async {
  if (_capture) {
    debugDisableShadows = false;
  }
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  if (windowFrame) {
    const channel = MethodChannel('window_manager');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async => false);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  }
  SharedPreferences.setMockInitialValues({
    if (runTime != null) ...{
      'server-list.v1.preview.recent': [
        '["日本 · JP","大阪 OS-03"]',
        '["新加坡 · SG","新加坡 S-02"]',
      ],
      'server-list.v1.preview.favorites': [
        '["日本 · JP","东京 A-01"]',
        '["新加坡 · SG","新加坡 S-02"]',
      ],
    },
  });
  final storage = await SharedPrefsStorage.create();
  final router = GoRouter(
    initialLocation: route,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AdaptiveShellLayout(child: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/', builder: (_, _) => const XBoardHomePage()),
            ],
          ),
          for (final branch in const [
            ('/servers', ServersPage()),
            ('/details', DetailsPage()),
          ])
            StatefulShellBranch(
              routes: [GoRoute(path: branch.$1, builder: (_, _) => branch.$2)],
            ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/plans', builder: (_, _) => const PlansView()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/settings', builder: (_, _) => const PrivacyPage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/invite', builder: (_, _) => const InvitePage()),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/support',
        builder: (_, _) => ServicePageTheme(
          child: TicketSupportPage(
            ticketApi: _Tickets(fail: error, empty: empty),
          ),
        ),
      ),
      for (final page in <(String, Widget)>[
        ('/loading', const StartupView()),
        ('/consent', LegalConsentPage(onAccepted: () {})),
        ('/login', const LoginPage()),
        ('/register', const RegisterPage()),
        ('/reset', const ForgotPasswordPage()),
      ])
        GoRoute(
          path: page.$1,
          builder: (_, _) => ServicePageTheme(child: page.$2),
        ),
      GoRoute(
        path: '/gateway',
        builder: (_, _) => ServicePageTheme(
          child: PaymentGatewayPage(
            paymentUrl: 'https://example.invalid/pay/preview',
            tradeNo: 'SENTINEL-20260921-001',
            orderApi: _Orders(paymentStatus),
            launchPayment: (_) async => !error,
          ),
        ),
      ),
      GoRoute(
        path: '/theme',
        builder: (_, _) =>
            const ServicePageTheme(child: Scaffold(body: ThemeDialog())),
      ),
      GoRoute(
        path: '/update',
        builder: (_, _) => const Scaffold(
          body: UpdateDialog(
            state: UpdateCheckState(
              hasUpdate: true,
              currentVersion: '1.0.0',
              latestVersion: '1.1.0',
              releaseNotes: '优化连接体验与页面布局。',
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/methods',
        builder: (_, _) => const Scaffold(
          body: PaymentMethodSelectorDialog(
            paymentMethods: [
              DomainPaymentMethod(id: 1, name: '支付宝'),
              DomainPaymentMethod(id: 2, name: '微信支付', feePercentage: 1.5),
            ],
          ),
        ),
      ),
      GoRoute(
        path: '/purchase',
        builder: (_, _) =>
            const ServicePageTheme(child: PlanPurchasePage(plan: _plan)),
      ),
      GoRoute(
        path: '/plans/purchase',
        builder: (_, state) => ServicePageTheme(
          child: PlanPurchasePage(plan: state.extra! as DomainPlan),
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        storageServiceProvider.overrideWithValue(XBoardStorageService(storage)),
        initializationProvider.overrideWith(_Initialization.new),
        appSettingProvider.overrideWith(_AppSettings.new),
        themeSettingProvider.overrideWith(_ThemeSettings.new),
        patchClashConfigProvider.overrideWith(_Patch.new),
        xboardUserAuthProvider.overrideWith(_Auth.new),
        xboardSubscriptionProvider.overrideWith(() => _Plans(empty: empty)),
        xboardPaymentProvider.overrideWith(_Payment.new),
        inviteProvider.overrideWith(() => _Invite(fail: error)),
        configProvider.overrideWith(
          (ref) async => const ConfigModel(appUrl: 'https://example.invalid'),
        ),
        noticeProvider.overrideWith(
          (ref) => _Notice(ref, includeRefund: includeRefund),
        ),
        userUIStateProvider.overrideWith(
          (ref) => error
              ? const UIState(errorMessage: 'Connection unavailable')
              : const UIState(),
        ),
        subscriptionInfoProvider.overrideWith(
          (ref) => empty ? null : _subscription,
        ),
        currentProfileProvider.overrideWithValue(_profile),
        startButtonSelectorStateProvider.overrideWithValue(
          const StartButtonSelectorState(isInit: true, hasProfile: true),
        ),
        runTimeProvider.overrideWithValue(runTime),
        if (windowFrame) versionProvider.overrideWithValue(11),
        overrideDnsProvider.overrideWithValue(true),
        trafficsProvider.overrideWithValue(
          FixedList(
            30,
            list: [
              if (!windowFrame || runTime != null)
                for (final (index, x) in [
                  380,
                  480,
                  540,
                  750,
                  440,
                  320,
                  510,
                  1050,
                ].indexed)
                  Traffic(down: x * 1000, up: x * 250)
                    ..id = DateTime(
                      2026,
                      12,
                      20,
                      14,
                      32,
                      index,
                    ).millisecondsSinceEpoch,
            ],
          ),
        ),
        totalTrafficProvider.overrideWithValue(
          Traffic(down: 1954210119, up: 276824064),
        ),
        localIpProvider.overrideWithValue('192.0.2.2'),
        logsProvider.overrideWithValue(
          FixedList(
            20,
            list: [
              const Log(
                dateTime: '2026-12-20 14:22:10',
                payload: '已连接到东京 A-01',
                logLevel: LogLevel.info,
              ),
              const Log(
                dateTime: '2026-12-20 14:32:08',
                payload: '延迟测试完成',
                logLevel: LogLevel.info,
              ),
            ],
          ),
        ),
        groupsProvider.overrideWithValue(
          empty || (windowFrame && runTime == null)
              ? const []
              : const [
                  Group(
                    type: GroupType.Selector,
                    name: '日本 · JP',
                    now: '东京 A-01',
                    all: [
                      Proxy(name: '东京 A-01', type: 'WireGuard'),
                      Proxy(name: '大阪 OS-03', type: 'WireGuard'),
                    ],
                  ),
                  Group(
                    type: GroupType.Selector,
                    name: '新加坡 · SG',
                    now: 'DIRECT',
                    all: [
                      Proxy(name: '新加坡 S-02', type: 'Shadowsocks'),
                      Proxy(name: 'DIRECT', type: 'Direct'),
                    ],
                  ),
                ],
        ),
        for (final (node, delay) in [
          ('东京 A-01', 24),
          ('大阪 OS-03', 38),
          ('新加坡 S-02', 71),
        ])
          getDelayProvider(
            proxyName: node,
            testUrl: const AppSettingProps().testUrl,
          ).overrideWithValue(delay),
        selectedMapProvider.overrideWithValue(const {}),
        profileImportProvider.overrideWith((ref) => _Import(ref)),
      ],
      child: RepaintBoundary(
        key: const ValueKey('screen'),
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          routerConfig: router,
          theme:
              ServicePageTheme.data(
                brightness: brightness,
                fontFamily: _capture ? 'UiTestFont' : null,
              ).copyWith(
                platform: size.width < 600
                    ? TargetPlatform.android
                    : TargetPlatform.windows,
                textTheme: ServicePageTheme.data(
                  brightness: brightness,
                  fontFamily: _capture ? 'UiTestFont' : null,
                ).textTheme.apply(fontFamily: _capture ? 'UiTestFont' : null),
              ),
          locale: language == 'zh'
              ? const Locale('zh', 'CN')
              : const Locale('en'),
          supportedLocales: AppLocalizations.delegate.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              padding: size.width == 390
                  ? const EdgeInsets.only(top: 44)
                  : EdgeInsets.zero,
              disableAnimations: true,
            ),
            child: windowFrame
                ? WindowHeaderContainer(
                    child: ColoredBox(
                      color: context.palette.base,
                      child: child!,
                    ),
                  )
                : ColoredBox(color: context.palette.base, child: child!),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  if (_capture) {
    await tester.runAsync(() async {
      final context = tester.element(find.byType(Scaffold).first);
      await Future.wait([
        for (final asset in [
          'assets/images/pixso/img-d1c3b023.png',
          'assets/images/pixso/img-219f13c4.png',
          'assets/images/pixso/img-3dec8a8a.png',
        ])
          precacheImage(AssetImage(asset), context),
      ]);
    });
    await tester.pump();
  }
}

Future<void> _captureScreen(WidgetTester tester, String name) async {
  if (!_capture) return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('screen')),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1.5);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/layout-previews/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
    image.dispose();
  });
}

Future<void> _disposeScreen(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  autoLatencyService.dispose();
  await tester.pump(const Duration(seconds: 7));
  if (_capture) debugDisableShadows = true;
  tester.view.resetPhysicalSize();
  tester.view.resetDevicePixelRatio();
}

void main() {
  setUpAll(() async {
    if (_capture) {
      final mono = FontLoader('JetBrainsMono')
        ..addFont(rootBundle.load('assets/fonts/JetBrainsMono-Regular.ttf'));
      await mono.load();
      await ConfigFileLoaderHelper.getAppTitle();
      expect(
        await ConfigFileLoaderHelper.getAppWebsite(),
        'https://xn--zqs52kiwdf55am3ngt2a.xn--55qx5d',
      );
      final file = File('C:/Windows/Fonts/msyh.ttc');
      if (file.existsSync()) {
        final loader = FontLoader('UiTestFont')
          ..addFont(file.readAsBytes().then(ByteData.sublistView));
        await loader.load();
        final icons = FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
        await icons.load();
      }
    }
  });
  testWidgets(
    'refund and message input remain accessible with the keyboard open',
    (tester) async {
      await _pumpScreen(
        tester,
        '/support',
        const Size(360, 640),
        Brightness.dark,
        textScale: 2,
        language: 'en',
      );
      addTearDown(tester.view.resetViewInsets);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.enterText(find.byType(TextField), 'a\nb\nc\nd\ne');
      await tester.pumpAndSettle();
      expect(
        find
            .text(AppLocalizations.current.ticketRefundNoticeTitle)
            .hitTestable(),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.send).hitTestable(), findsOneWidget);
      await _disposeScreen(tester);
    },
  );
  testWidgets(
    'refund details stay accessible on empty and failed ticket lists',
    (tester) async {
      for (final failed in [false, true]) {
        await _pumpScreen(
          tester,
          '/support',
          const Size(390, 844),
          Brightness.light,
          empty: !failed,
          error: failed,
        );
        final title = find.text(
          AppLocalizations.current.ticketRefundNoticeTitle,
        );
        expect(title, findsOneWidget);
        expect(find.text(_refundMessage), findsOneWidget);
        await tester.tap(title);
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text(_refundMessage),
          ),
          findsOneWidget,
        );
        await _disposeScreen(tester);
      }
    },
  );
  testWidgets(
    'refund message stays fixed even when a refund announcement exists',
    (tester) async {
      await _pumpScreen(
        tester,
        '/support',
        const Size(834, 585),
        Brightness.dark,
        includeRefund: true,
        windowFrame: true,
      );
      expect(find.text('订单售后说明'), findsNothing);
      expect(find.text(_refundMessage), findsOneWidget);
      await tester.tap(find.text(_refundMessage));
      await tester.pumpAndSettle();
      expect(find.byType(NoticeDetailDialog), findsNothing);
      expect(find.text(_refundMessage), findsNWidgets(2));
      await _disposeScreen(tester);
    },
  );
  for (final (width, height, mode, time) in [
    (834, 585, Brightness.light, null),
    (834, 585, Brightness.dark, null),
    (834, 585, Brightness.light, 2538000),
    (834, 585, Brightness.dark, 2538000),
    (834, 792, Brightness.light, null),
    (780, 585, Brightness.dark, 2538000),
    (900, 585, Brightness.light, null),
    (1200, 800, Brightness.dark, 2538000),
  ]) {
    testWidgets(
      'desktop ${width}x$height ${mode.name} $time preserves labeled rail and side-by-side speed',
      (tester) async {
        await _pumpScreen(
          tester,
          '/',
          Size(width.toDouble(), height.toDouble()),
          mode,
          runTime: time,
          windowFrame: true,
        );
        await _captureScreen(
          tester,
          'desktop-${width}x$height-${mode.name}-${time == null ? "off" : "on"}',
        );
        final hero = tester.getRect(find.byType(XBoardConnectButton));
        final speed = tester.getRect(find.byType(SpeedPanel));
        expect(find.byType(WindowHeader), findsOneWidget);
        expect(find.text(AppLocalizations.current.vpnServers), findsOneWidget);
        expect(speed.left, greaterThan(hero.right));
        expect(speed.top, hero.top);
        expect(hero.height, closeTo(height < 720 ? 226 : 292, 2));
        final subscription = tester.element(find.byType(SubscriptionUsageCard));
        expect(
          Theme.of(subscription).colorScheme.primary,
          subscription.palette.accent,
        );
        expect(
          tester.getRect(find.byType(DurationPanel)).bottom,
          closeTo(hero.bottom, 2),
        );
        expect(find.byType(NoticeBanner), findsOneWidget);
        expect(
          tester.getTopLeft(find.byType(NoticeBanner)).dy,
          lessThan(hero.top),
        );
        expect(find.text('最近使用'), findsNothing);
        await _disposeScreen(tester);
      },
    );
  }
  testWidgets('desktop rail opens plan purchase directly', (tester) async {
    await _pumpScreen(
      tester,
      '/',
      const Size(1440, 900),
      Brightness.light,
      windowFrame: true,
    );
    final t = AppLocalizations.current;
    expect(find.text(t.xboardPurchaseSubscription), findsOneWidget);
    await tester.tap(find.text(t.vpnPrivacy));
    await tester.pumpAndSettle();
    expect(find.byType(PrivacyPage), findsOneWidget);
    expect(find.text(t.xboardPlans), findsNothing);
    await tester.tap(find.text(t.xboardPurchaseSubscription));
    await tester.pumpAndSettle();
    expect(find.byType(PlansView), findsOneWidget);
    expect(
      tester
          .widget<DesktopNavigationRail>(find.byType(DesktopNavigationRail))
          .selectedIndex,
      3,
    );
    await _disposeScreen(tester);
    expect(tester.takeException(), isNull);
  });
  for (final (size, brightness) in [
    (const Size(390, 844), Brightness.light),
    (const Size(390, 844), Brightness.dark),
    (const Size(834, 585), Brightness.light),
    (const Size(834, 585), Brightness.dark),
    (const Size(1200, 800), Brightness.dark),
    (const Size(360, 640), Brightness.dark),
  ]) {
    for (final route in ['/', '/servers', '/details', '/settings']) {
      final name =
          'pixso-${route == '/' ? 'home' : route.substring(1)}-${brightness.name}-${size.width.toInt()}';
      testWidgets(name, (tester) async {
        final small = size.width == 360;
        await _pumpScreen(
          tester,
          route,
          size,
          brightness,
          runTime: 2538000,
          windowFrame: size.width >= 780,
          textScale: small ? 2 : 1,
          language: small ? 'en' : 'zh',
        );
        expect(tester.takeException(), isNull);
        await _captureScreen(tester, name);
        if (route == '/' && !small) {
          expect(find.text('大阪 OS-03'), findsOneWidget);
          expect(
            find.descendant(
              of: find.byType(SubscriptionUsageCard),
              matching: find.text('星际畅游'),
            ),
            findsOneWidget,
          );
          expect(find.text('最近使用'), findsNothing);
          expect(find.text('清空记录'), findsNothing);
          expect(find.byType(NoticeBanner), findsOneWidget);
          expect(
            tester.getTopLeft(find.byType(NoticeBanner)).dy,
            lessThan(tester.getTopLeft(find.byType(XBoardConnectButton)).dy),
          );
        }
        if (route == '/servers' && !small) {
          await tester.enterText(find.byType(TextField), 'OS-03');
          await tester.pump();
          expect(find.text('大阪 OS-03'), findsOneWidget);
          expect(find.text('新加坡 S-02'), findsNothing);
          await tester.tap(find.byTooltip(AppLocalizations.current.vpnStar));
          await tester.pump();
          expect(
            tester
                .widget<Touch>(
                  find.byWidgetPredicate(
                    (widget) =>
                        widget is Touch &&
                        widget.hint == AppLocalizations.current.vpnStar,
                  ),
                )
                .selected,
            isTrue,
          );
        }
        await _disposeScreen(tester);
        expect(tester.takeException(), isNull);
      });
    }
  }
  for (final brightness in Brightness.values) {
    for (final size in [const Size(390, 844), const Size(834, 585)]) {
      final key = '${brightness.name}-${size.width.toInt()}';
      testWidgets('settings dialogs and support $key', (tester) async {
        await _pumpScreen(
          tester,
          '/settings',
          size,
          brightness,
          windowFrame: size.width == 834,
        );
        final t = AppLocalizations.current;
        final accounts = find.byType(AccountEntry);
        expect(accounts, findsNWidgets(size.width == 834 ? 2 : 1));
        expect(
          find.descendant(of: accounts, matching: find.byType(Touch)),
          findsNothing,
        );
        for (final (button, target, name) in [
          (find.text(t.xboardProxyMode), XBoardOutboundMode, 'mode'),
          (find.textContaining(t.vpnAbout), AboutDialog, 'about'),
          (find.text(t.switchTheme), ThemeDialog, 'theme-dialog'),
          (find.text(t.onlineSupport), TicketSupportPage, 'support-page'),
        ]) {
          await tester.ensureVisible(button);
          await tester.pumpAndSettle();
          await tester.tap(button);
          await tester.pumpAndSettle();
          final context = tester.element(find.byType(target));
          expect(Theme.of(context).colorScheme.primary, context.palette.accent);
          if (target == TicketSupportPage) {
            expect(find.text(t.ticketRefundNoticeTitle), findsOneWidget);
            expect(find.byType(BackButton), findsOneWidget);
          }
          await _captureScreen(tester, '$name-$key');
          Navigator.pop(context);
          await tester.pumpAndSettle();
          expect(find.byType(PrivacyPage), findsOneWidget);
        }
        expect(find.text(t.xboardPlans), findsNothing);
        expect(find.text(t.xboardPurchaseSubscription), findsOneWidget);
        await tester.tap(find.text(t.xboardPurchaseSubscription));
        await tester.pumpAndSettle();
        final buy = find.text(t.xboardBuyNow).first;
        await tester.ensureVisible(buy);
        await tester.pumpAndSettle();
        await tester.tap(buy);
        await tester.pumpAndSettle();
        expect(find.byType(PlanPurchasePage), findsOneWidget);
        await _captureScreen(tester, 'purchase-page-$key');
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(find.byType(PlansView), findsOneWidget);
        await _disposeScreen(tester);
      });
    }
    for (final size in [
      const Size(390, 844),
      const Size(834, 585),
      const Size(1440, 900),
    ]) {
      for (final route in [
        '/',
        '/loading',
        '/consent',
        '/login',
        '/register',
        '/reset',
        '/plans',
        '/purchase',
        '/invite',
        '/support',
        '/gateway',
        '/theme',
        '/update',
        '/methods',
      ]) {
        final name =
            '${route == '/' ? 'home' : route.substring(1)}-${brightness.name}-${size.width.toInt()}';
        testWidgets(name, (tester) async {
          await _pumpScreen(
            tester,
            route,
            size,
            brightness,
            windowFrame: size.width == 834,
          );
          expect(tester.takeException(), isNull);
          if (route == '/support') {
            expect(
              find.text(AppLocalizations.current.ticketRefundNoticeTitle),
              findsOneWidget,
            );
            expect(find.text(_refundMessage), findsOneWidget);
          }
          if (const [
            '/plans',
            '/invite',
            '/support',
            '/gateway',
            '/theme',
            '/purchase',
            '/loading',
            '/consent',
            '/login',
            '/register',
            '/reset',
          ].contains(route)) {
            expect(find.byType(ServicePageTheme), findsOneWidget);
            final context = tester.element(
              find
                  .descendant(
                    of: find.byType(ServicePageTheme),
                    matching: find.byType(Scaffold),
                  )
                  .first,
            );
            expect(
              Theme.of(context).colorScheme.primary,
              context.palette.accent,
            );
            expect(
              Theme.of(context).scaffoldBackgroundColor,
              context.palette.base,
            );
          }
          if (route == '/update' || route == '/methods') {
            final dialogContext = tester.element(find.byType(AlertDialog));
            expect(
              Theme.of(dialogContext).colorScheme.primary,
              dialogContext.palette.accent,
            );
            expect(
              Theme.of(dialogContext).dialogTheme.backgroundColor,
              dialogContext.palette.card,
            );
          }
          if (route == '/') {
            expect(
              tester.getTopLeft(find.byType(SubscriptionUsageCard)).dy,
              greaterThan(
                tester.getTopLeft(find.byType(XBoardConnectButton)).dy,
              ),
            );
            expect(find.byIcon(Icons.support_agent_outlined), findsOneWidget);
          }
          await _captureScreen(tester, name);
          await _disposeScreen(tester);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
  for (final route in [
    '/',
    '/loading',
    '/consent',
    '/login',
    '/register',
    '/reset',
    '/plans',
    '/purchase',
    '/invite',
    '/support',
    '/gateway',
    '/theme',
    '/update',
    '/methods',
  ]) {
    testWidgets('large English text on small viewport: $route', (tester) async {
      await _pumpScreen(
        tester,
        route,
        const Size(360, 640),
        Brightness.dark,
        textScale: 2,
        language: 'en',
      );
      expect(tester.takeException(), isNull);
      await _disposeScreen(tester);
    });
  }
  for (final size in [const Size(360, 800), const Size(850, 600)]) {
    for (final route in [
      '/',
      '/login',
      '/plans',
      '/purchase',
      '/invite',
      '/support',
      '/gateway',
      '/theme',
      '/update',
      '/methods',
    ]) {
      testWidgets('additional viewport ${size.width}: $route', (tester) async {
        await _pumpScreen(tester, route, size, Brightness.dark);
        expect(tester.takeException(), isNull);
        await _disposeScreen(tester);
      });
    }
  }
  testWidgets('entry pages keep the brand where the main rail shows it', (
    tester,
  ) async {
    for (final size in const [Size(1200, 800), Size(834, 585)]) {
      final brands = <Rect>[];
      final rails = <double>[];
      for (final route in ['/', '/loading', '/consent', '/login']) {
        await _pumpScreen(
          tester,
          route,
          size,
          Brightness.dark,
          windowFrame: true,
        );
        brands.add(tester.getRect(find.byType(BrandMark)));
        rails.add(
          route == '/'
              ? tester.getSize(find.byType(DesktopNavigationRail)).width
              : tester.getSize(find.byKey(const ValueKey('login-brand'))).width,
        );
        expect(tester.takeException(), isNull);
        await _captureScreen(tester, 'entry-${size.width.toInt()}$route');
        await _disposeScreen(tester);
      }
      expect(brands.toSet(), hasLength(1), reason: '$size $brands');
      expect(rails.toSet(), hasLength(1), reason: '$size $rails');
    }
  });
  testWidgets('entry pages center their content in the free space', (
    tester,
  ) async {
    for (final (size, route) in const [
      (Size(1200, 800), '/consent'),
      (Size(1200, 800), '/login'),
      (Size(1200, 800), '/reset'),
      (Size(1440, 900), '/login'),
      (Size(1440, 900), '/register'),
      (Size(834, 585), '/login'),
      (Size(390, 844), '/login'),
    ]) {
      await _pumpScreen(tester, route, size, Brightness.dark);
      final body = tester.getRect(find.byType(EntryBody));
      final cards = find.descendant(
        of: find.byType(EntryBody),
        matching: find.byType(IntrinsicHeight),
      );
      // Side-by-side cards share one row; otherwise the scrolled column counts.
      final content = cards.evaluate().isNotEmpty
          ? tester.getRect(cards.first)
          : tester
                .getRect(
                  find
                      .descendant(
                        of: find.byType(EntryBody),
                        matching: find.byType(Panel),
                      )
                      .first,
                )
                .expandToInclude(
                  size.width < 760
                      ? tester.getRect(
                          find.byKey(const ValueKey('login-brand')),
                        )
                      : tester.getRect(
                          find
                              .descendant(
                                of: find.byType(EntryBody),
                                matching: find.byType(Panel),
                              )
                              .first,
                        ),
                );
      final reason = '$route $size body $body content $content';
      expect(content.center.dx, closeTo(body.center.dx, 1), reason: reason);
      expect(content.center.dy, closeTo(body.center.dy, 12), reason: reason);
      expect(tester.takeException(), isNull);
      await _captureScreen(tester, 'center-${size.width.toInt()}$route');
      await _disposeScreen(tester);
    }
  });
  testWidgets('sign-up and reset open from login in the same frame', (
    tester,
  ) async {
    await _pumpScreen(
      tester,
      '/login',
      const Size(1200, 800),
      Brightness.dark,
      windowFrame: true,
    );
    final strings = AppLocalizations.current;
    final rail = tester.getRect(find.byKey(const ValueKey('login-brand')));
    for (final (link, page, name) in [
      (strings.xboardRegister, RegisterPage, 'register'),
      (strings.xboardForgotPassword, ForgotPasswordPage, 'reset'),
    ]) {
      await tester.tap(find.text(link));
      await tester.pumpAndSettle();
      final context = tester.element(
        find.descendant(of: find.byType(page), matching: find.byType(Scaffold)),
      );
      expect(Theme.of(context).colorScheme.primary, context.palette.accent);
      expect(Theme.of(context).scaffoldBackgroundColor, context.palette.base);
      expect(tester.getRect(find.byKey(const ValueKey('login-brand'))), rail);
      await _captureScreen(tester, 'entry-1200/$name');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(page), findsNothing);
      expect(find.byType(LoginPage), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
    await _disposeScreen(tester);
  });
  for (final route in ['/', '/plans', '/support']) {
    testWidgets('empty state: $route', (tester) async {
      await _pumpScreen(
        tester,
        route,
        const Size(390, 844),
        Brightness.dark,
        empty: true,
      );
      expect(tester.takeException(), isNull);
      await _captureScreen(
        tester,
        '${route == '/' ? 'home' : route.substring(1)}-empty',
      );
      await _disposeScreen(tester);
    });
  }
  testWidgets('notice pagination remains reachable at large text', (
    tester,
  ) async {
    await _pumpScreen(
      tester,
      '/',
      const Size(360, 640),
      Brightness.dark,
      textScale: 2,
    );
    final context = tester.element(find.byType(Scaffold).first);
    showDialog<void>(
      context: context,
      builder: (_) => NoticeDetailDialog(
        notices: [
          for (var i = 0; i < 10; i++)
            DomainNotice(
              id: i,
              title: '服务公告 ${i + 1}',
              content: '## 欢迎使用哨兵\n请在首页选择节点后开始连接。',
              createdAt: DateTime(2026, 9, 21),
            ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byIcon(Icons.chevron_right_rounded));
    await tester.pumpAndSettle();
    expect(find.text('2 / 10'), findsOneWidget);
    await _captureScreen(tester, 'notice-large-text');
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    await _disposeScreen(tester);
  });
  for (final step in [PaymentStep.waitingPayment, PaymentStep.paymentSuccess]) {
    testWidgets('payment dialog at large text: ${step.name}', (tester) async {
      await _pumpScreen(
        tester,
        '/purchase',
        const Size(360, 640),
        Brightness.dark,
        textScale: 2,
        language: 'en',
      );
      var closed = false;
      PaymentWaitingManager.show(
        tester.element(find.byType(Scaffold).first),
        onClose: () => closed = true,
        onPaymentSuccess: () {},
      );
      await tester.pump();
      PaymentWaitingManager.updateStep(step);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      final dialogContext = tester.element(find.byType(AlertDialog));
      expect(
        Theme.of(dialogContext).colorScheme.primary,
        dialogContext.palette.accent,
      );
      expect(
        Theme.of(dialogContext).dialogTheme.backgroundColor,
        dialogContext.palette.card,
      );
      await _captureScreen(tester, 'payment-${step.name}');
      if (step == PaymentStep.waitingPayment) {
        await tester.tap(find.text(AppLocalizations.current.xboardHandleLater));
        await tester.pump();
        expect(closed, isTrue);
      }
      PaymentWaitingManager.hide();
      await _disposeScreen(tester);
    });
  }
  for (final status in [0, 2, 3]) {
    testWidgets('payment result is confirmed by backend: $status', (
      tester,
    ) async {
      await _pumpScreen(
        tester,
        '/gateway',
        const Size(390, 844),
        Brightness.dark,
        paymentStatus: status,
      );
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      expect(
        find.text(AppLocalizations.current.xboardPaymentSuccess),
        status == 3 ? findsOneWidget : findsNothing,
      );
      expect(tester.takeException(), isNull);
      await _captureScreen(tester, 'gateway-status-$status');
      await _disposeScreen(tester);
    });
  }
  testWidgets('connected home uses runtime state', (tester) async {
    await _pumpScreen(
      tester,
      '/',
      const Size(390, 844),
      Brightness.dark,
      runTime: 120000,
    );
    expect(
      find.byTooltip(AppLocalizations.current.xboardStopProxy),
      findsOneWidget,
    );
    await _captureScreen(tester, 'home-connected');
    await _disposeScreen(tester);
  });
  for (final route in ['/plans', '/support', '/invite', '/gateway']) {
    testWidgets('retry state: $route', (tester) async {
      await _pumpScreen(
        tester,
        route,
        const Size(390, 844),
        Brightness.dark,
        error: true,
      );
      expect(tester.takeException(), isNull);
      await _captureScreen(tester, '${route.substring(1)}-error');
      await _disposeScreen(tester);
    });
  }
}
