import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/xboard/features/auth/providers/xboard_user_provider.dart';
import 'package:fl_clash/xboard/features/shared/widgets/notice_banner.dart';
import 'package:fl_clash/xboard/widgets/navigation/support_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../subscription/widgets/subscription_usage_card.dart';
import '../../subscription/widgets/xboard_connect_button.dart';
import '../providers/servers.dart';
import 'frame.dart';
import 'server_tiles.dart';
import 'style.dart';
import 'traffic.dart';

class Dashboard extends ConsumerWidget {
  const Dashboard({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.strings;
    final desktop = context.wide;
    final compact = context.compactDesktop;
    final gap = SizedBox(height: desktop ? (compact ? 12 : 18) : 14);
    final node = ref.watch(serverCatalogProvider.select((v) => v.current));
    final hero = XBoardConnectButton(
      nodeName: node?.name,
      protocol: node?.proxy.type,
      latency: node?.latency,
    );
    return ConnectionPage(
      title: t.vpnHome,
      subtitle: t.vpnHomeHint,
      home: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (desktop)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: hero),
                SizedBox(width: compact ? 12 : 18),
                SizedBox(
                  width: (MediaQuery.sizeOf(context).width * .25).clamp(
                    200.0,
                    300.0,
                  ),
                  child: Column(
                    children: [const SpeedPanel(), gap, const DurationPanel()],
                  ),
                ),
              ],
            )
          else ...[
            hero,
            gap,
            const SpeedPanel(),
          ],
          gap,
          const QuickPanel(),
          gap,
          const RecentPanel(),
          SizedBox(height: desktop ? 34 : 14),
          const NoticeBanner(),
          PanelTitle(
            t.vpnAccount,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: TextButton(
                    onPressed: () => context.go('/plans'),
                    child: Text(
                      t.xboardPlans,
                      style: context.palette.type(
                        12,
                        color: context.palette.accent,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SupportButton(),
              ],
            ),
          ),
          SubscriptionUsageCard(
            subscriptionInfo: ref.watch(subscriptionInfoProvider),
            userInfo: ref.watch(userInfoProvider),
            profileSubscriptionInfo: ref
                .watch(currentProfileProvider)
                ?.subscriptionInfo,
          ),
        ],
      ),
    );
  }
}
