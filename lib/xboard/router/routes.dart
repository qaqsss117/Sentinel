import 'package:fl_clash/xboard/features/subscription/pages/xboard_home_page.dart';
import 'package:fl_clash/xboard/features/payment/pages/plans.dart';
import 'package:fl_clash/xboard/features/payment/pages/plan_purchase_page.dart';
import 'package:fl_clash/xboard/features/payment/pages/payment_gateway_page.dart';
import 'package:fl_clash/xboard/features/ticket_support/pages/ticket_support_page.dart';
import 'package:fl_clash/xboard/features/invite/pages/invite_page.dart';
import 'package:fl_clash/xboard/features/auth/pages/login_page.dart';
import 'package:fl_clash/xboard/domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'shell_layout.dart';
import '../features/connection/pages/servers_page.dart';
import '../features/connection/pages/details_page.dart';
import '../features/connection/pages/privacy_page.dart';
import '../features/connection/widgets/entry_page.dart';
import '../features/connection/widgets/service_page_theme.dart';
import '../features/discovery/discovery_page.dart';

/// XBoard 路由定义
/// 使用 go_router 实现类型安全的声明式路由

// 路由列表
final List<RouteBase> routes = [
  GoRoute(
    path: '/support',
    name: 'support',
    builder: (context, state) =>
        const ServicePageTheme(child: TicketSupportPage()),
  ),
  // StatefulShellRoute - 包含侧边栏的主框架，保持各分支状态
  StatefulShellRoute.indexedStack(
    builder: (context, state, navigationShell) {
      return AdaptiveShellLayout(child: navigationShell);
    },
    branches: [
      // 首页分支
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: '/',
            name: 'home',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: XBoardHomePage()),
          ),
        ],
      ),

      for (final branch in const [
        ('/servers', 'servers', ServersPage()),
        ('/details', 'details', DetailsPage()),
        ('/settings', 'settings', PrivacyPage()),
      ])
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: branch.$1,
              name: branch.$2,
              pageBuilder: (_, _) => NoTransitionPage(child: branch.$3),
            ),
          ],
        ),

      // 套餐列表分支
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: '/plans',
            name: 'plans',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: PlansView()),
          ),
        ],
      ),

      // 推荐站点分支
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: '/discover',
            name: 'discover',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: DiscoveryPage()),
          ),
        ],
      ),

      // 邀请页面分支
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: '/invite',
            name: 'invite',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: InvitePage()),
          ),
        ],
      ),
    ],
  ),

  // 套餐购买页面（全屏，不在 Shell 内）
  GoRoute(
    path: '/plans/purchase',
    name: 'plan_purchase',
    pageBuilder: (context, state) {
      final plan = state.extra as DomainPlan;
      return MaterialPage(
        child: ServicePageTheme(child: PlanPurchasePage(plan: plan)),
      );
    },
  ),

  // 支付网关页面
  GoRoute(
    path: '/payment/gateway',
    name: 'payment_gateway',
    pageBuilder: (context, state) {
      final params = state.extra as Map<String, dynamic>?;
      return MaterialPage(
        child: ServicePageTheme(
          child: PaymentGatewayPage(
            paymentUrl: params?['paymentUrl'] as String? ?? '',
            tradeNo: params?['tradeNo'] as String? ?? '',
          ),
        ),
      );
    },
  ),

  // 登录页面
  GoRoute(
    path: '/login',
    name: 'login',
    pageBuilder: (context, state) => NoTransitionPage(
      // Without distinct keys the navigator would keep showing the old page.
      key: state.pageKey,
      child: const ServicePageTheme(child: LoginPage()),
    ),
  ),

  // 加载页面
  GoRoute(
    path: '/loading',
    name: 'loading',
    pageBuilder: (context, state) => NoTransitionPage(
      // Without distinct keys the navigator would keep showing the old page.
      key: state.pageKey,
      child: const ServicePageTheme(child: StartupView()),
    ),
  ),
];

/// 不带过渡动画的 Page
class NoTransitionPage<T> extends Page<T> {
  const NoTransitionPage({required this.child, super.key, super.name});

  final Widget child;

  @override
  Route<T> createRoute(BuildContext context) {
    return PageRouteBuilder<T>(
      settings: this,
      pageBuilder: (context, animation, secondaryAnimation) => child,
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
    );
  }
}
