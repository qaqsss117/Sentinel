import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/xboard/features/auth/providers/xboard_user_provider.dart';
import 'package:fl_clash/xboard/features/invite/widgets/user_menu_widget.dart';
import 'package:fl_clash/xboard/features/notice/providers/notice_provider.dart';
import 'package:fl_clash/xboard/features/shared/widgets/notice_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../providers/servers.dart';
import 'style.dart';

class ConnectionPage extends StatelessWidget {
  const ConnectionPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.mobileAction,
    this.desktopAction,
    this.home = false,
    this.showSubtitle = false,
    this.slivers = const [],
  });
  final String title, subtitle;
  final Widget child;
  final List<Widget> slivers;
  final Widget? mobileAction, desktopAction;
  final bool home, showSubtitle;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final desktop = context.desktop;
    final compact = context.compactDesktop;
    final inset = desktop ? (context.narrowDesktop ? 18.0 : 28.0) : 16.0;
    final action = desktop ? desktopAction : mobileAction;
    return Scaffold(
      backgroundColor: p.base,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: desktop ? 1290 : 620),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: desktop
                      ? EdgeInsets.fromLTRB(
                          inset,
                          compact ? 6 : 22,
                          inset,
                          compact ? 10 : 18,
                        )
                      : const EdgeInsets.fromLTRB(20, 0, 20, 4),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: desktop ? 50 : 64),
                    child: Row(
                      children: [
                        if (!desktop && home) ...[
                          const BrandMark(),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 3,
                            child: Text(
                              appName,
                              style: p.type(17, bold: true),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ] else
                          Expanded(
                            flex: desktop ? 3 : 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  title,
                                  style: p.type(desktop ? 20 : 18, bold: true),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (desktop ||
                                    (showSubtitle && mobileAction == null)) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    subtitle,
                                    style: p.type(
                                      desktop ? 12 : 11,
                                      color: p.muted,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        const SizedBox(width: 8),
                        if (desktop ||
                            mobileAction == null ||
                            showSubtitle) ...[
                          Flexible(
                            flex: 2,
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: ConnectionBadge(
                                showNode: desktop || !home,
                              ),
                            ),
                          ),
                          SizedBox(width: desktop ? 12 : 8),
                        ],
                        if (action == null)
                          const NoticeButton()
                        else if (desktop)
                          action
                        else
                          Flexible(
                            flex: 2,
                            child: Align(
                              widthFactor: showSubtitle ? 1 : null,
                              alignment: Alignment.centerRight,
                              child: action,
                            ),
                          ),
                        if (desktop) ...[
                          const SizedBox(width: 12),
                          const UserMenuWidget(child: UserAvatar(size: 36)),
                        ],
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          inset,
                          0,
                          inset,
                          desktop ? 22 : 16,
                        ),
                        sliver: SliverMainAxisGroup(
                          slivers: [
                            SliverToBoxAdapter(child: child),
                            ...slivers,
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ConnectionBadge extends ConsumerWidget {
  const ConnectionBadge({super.key, this.showNode = false});
  final bool showNode;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final active = ref.watch(runTimeProvider.select((t) => t != null));
    final node = active && showNode
        ? ref.watch(serverCatalogProvider.select((v) => v.current?.name))
        : null;
    final label = active ? context.strings.vpnOn : context.strings.vpnOff;
    final color = active ? p.accent : p.secondary;
    final displayName = context.desktop ? node : node?.split(' ').first;
    return Container(
      height: context.desktop ? 32 : 28,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: p.box(
        30,
        fill: active ? p.tint : p.subtle,
        line: context.desktop ? color.withValues(alpha: .25) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 7, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              displayName == null ? label : '$label · $displayName',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: p.type(context.desktop ? 12 : 11, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class NoticeButton extends ConsumerWidget {
  const NoticeButton({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    return SquareAction(
      glyph: Glyph.bell,
      hint: context.strings.vpnNotices,
      onTap: () {
        final notices = ref.read(noticeProvider).visibleNotices;
        if (notices.isEmpty) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(context.strings.vpnNoNotices)));
          return;
        }
        showDialog<void>(
          context: context,
          builder: (_) => NoticeDetailDialog(notices: notices),
        );
      },
      color: p.secondary,
    );
  }
}

class SquareAction extends StatelessWidget {
  const SquareAction({
    super.key,
    required this.glyph,
    required this.hint,
    required this.onTap,
    this.color,
  });
  final Glyph glyph;
  final String hint;
  final VoidCallback onTap;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final radius = context.desktop ? 10.0 : 18.0;
    return DecoratedBox(
      decoration: p.box(
        radius,
        fill: p.button,
        line: context.desktop ? p.border : null,
      ),
      child: Touch(
        onTap: onTap,
        radius: radius,
        hint: hint,
        child: SizedBox.square(
          dimension: 36,
          child: Center(child: glyph.icon(16, color ?? p.secondary)),
        ),
      ),
    );
  }
}

class UserAvatar extends ConsumerWidget {
  const UserAvatar({super.key, required this.size, this.settings = false});
  final double size;
  final bool settings;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(userInfoProvider.select((v) => v?.avatarUrl));
    final image = settings
        ? (context.palette.dark ? '3dec8a8a' : '219f13c4')
        : 'd1c3b023';
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: context.palette.subtle,
      backgroundImage: AssetImage('assets/images/pixso/img-$image.png'),
      onForegroundImageError:
          url != null && Uri.tryParse(url)?.scheme == 'https'
          ? (_, _) {}
          : null,
      foregroundImage: url != null && Uri.tryParse(url)?.scheme == 'https'
          ? NetworkImage(url)
          : null,
    );
  }
}

class AccountEntry extends ConsumerWidget {
  const AccountEntry({super.key, this.settings = false});
  final bool settings;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final sub = ref.watch(subscriptionInfoProvider);
    final email =
        ref.watch(userInfoProvider.select((v) => v?.email)) ?? sub?.email;
    final until = sub?.expiredAt;
    final plan = [
      if (sub?.planName != null) sub!.planName!,
      if (until != null) DateFormat('yyyy/MM/dd').format(until),
    ].join(' · ');
    final content = Row(
      children: [
        UserAvatar(size: settings ? 44 : 34, settings: settings),
        SizedBox(width: settings ? 12 : 10),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                email?.split('@').first ?? appName,
                style: p.type(settings ? 14 : 13, bold: true),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 3),
              Text(
                plan.isEmpty ? context.strings.vpnAccount : plan,
                style: p.type(11, color: settings ? p.accent : p.muted),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
    return Container(
      decoration: p.box(12),
      padding: EdgeInsets.symmetric(horizontal: settings ? 0 : 10),
      constraints: BoxConstraints(minHeight: settings ? 64 : 56),
      child: content,
    );
  }
}
