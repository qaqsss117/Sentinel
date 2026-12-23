import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/servers.dart';
import 'style.dart';

Future<void> switchServer(
  BuildContext context,
  WidgetRef ref,
  Server server,
) async {
  try {
    await ref.read(switchingProvider.notifier).select(server);
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.strings.xboardOperationFailed)),
      );
    }
  }
}

class FavoriteButton extends ConsumerWidget {
  const FavoriteButton(this.server, {super.key, this.size = 16});
  final Server server;
  final double size;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final active = ref.watch(
      serverHistoryProvider.select((v) => v.favorites.contains(server.id)),
    );
    return Touch(
      onTap: () => ref.read(serverHistoryProvider.notifier).toggle(server),
      selected: active,
      hint: context.strings.vpnStar,
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: Glyph.star.icon(
          size,
          active ? p.accent : p.muted.withValues(alpha: .65),
        ),
      ),
    );
  }
}

class ServerTiles extends ConsumerWidget {
  const ServerTiles({super.key, this.quick = false});
  final bool quick;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final desktop = context.wide;
    final favorites = ref.watch(
      serverHistoryProvider.select((v) => v.favorites),
    );
    final servers = ref.watch(serverCatalogProvider).recommendations(favorites);
    if (servers.isEmpty) {
      return SizedBox(
        height: quick ? (context.compactDesktop ? 76 : 88) : 96,
        child: Center(
          child: Text(
            context.strings.vpnNoNodes,
            style: p.type(12, color: p.muted),
          ),
        ),
      );
    }
    final compact =
        MediaQuery.sizeOf(context).width < 355 ||
        MediaQuery.textScalerOf(context).scale(12) > 15;
    return Row(
      children: [
        for (final (i, server) in servers.take(compact ? 2 : 3).indexed) ...[
          if (i > 0) SizedBox(width: desktop ? 12 : 10),
          Expanded(
            child: _ServerTile(server: server, quick: quick),
          ),
        ],
      ],
    );
  }
}

class _ServerTile extends ConsumerWidget {
  const _ServerTile({required this.server, required this.quick});
  final Server server;
  final bool quick;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final desktop = context.wide;
    final active = quick && server.selected;
    final color = p.ping(server.delay);
    final showStar = desktop ? quick : !quick;
    final ping = Text(
      server.latency,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: p.type(11, color: color, mono: desktop, bold: true),
    );
    return DecoratedBox(
      decoration: p.box(
        quick || desktop ? 14 : 16,
        fill: active
            ? p.tint
            : quick || desktop
            ? p.subtle
            : p.card,
        line: desktop || (!quick && p.dark)
            ? (active ? p.accent.withValues(alpha: .4) : p.border)
            : null,
        shadow: !desktop && !quick,
      ),
      child: Touch(
        hint: server.name,
        onTap: () => switchServer(context, ref, server),
        child: Container(
          constraints: BoxConstraints(
            minHeight: quick
                ? (desktop ? (context.compactDesktop ? 82 : 106) : 88)
                : 96,
          ),
          padding: EdgeInsets.fromLTRB(
            desktop ? 14 : 12,
            showStar ? 8 : 12,
            showStar ? 8 : 12,
            12,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      server.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: p.type(desktop ? 13 : 12, bold: true),
                    ),
                  ),
                  if (showStar) FavoriteButton(server, size: desktop ? 15 : 14),
                  if (!quick && desktop) ping,
                ],
              ),
              Row(
                children: [
                  if (desktop) ...[
                    Glyph.pin.icon(12, p.muted),
                    const SizedBox(width: 6),
                  ],
                  Expanded(
                    child: Text(
                      server.group.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: p.type(
                        desktop ? 11 : 10,
                        color: desktop ? p.muted : p.secondary,
                      ),
                    ),
                  ),
                ],
              ),
              if (!quick && desktop)
                Text(
                  server.proxy.type,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: p.type(11, color: p.secondary),
                )
              else
                Row(
                  children: [
                    if (desktop) ...[
                      Glyph.activity.icon(12, color),
                      const SizedBox(width: 6),
                    ],
                    Flexible(child: ping),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class QuickPanel extends StatelessWidget {
  const QuickPanel({super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final desktop = context.wide;
    return Panel(
      minHeight: desktop ? (context.compactDesktop ? 134 : 176) : 150,
      padding: EdgeInsets.all(
        desktop ? (context.compactDesktop ? 12 : 18) : 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PanelTitle(
            context.strings.vpnQuick,
            trailing: Touch(
              onTap: () => context.go('/servers'),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      context.strings.vpnSeeAll,
                      style: p.type(desktop ? 12 : 11, color: p.accent),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Glyph.next.icon(12, p.accent),
                ],
              ),
            ),
          ),
          SizedBox(height: desktop ? (context.compactDesktop ? 8 : 14) : 12),
          const ServerTiles(quick: true),
        ],
      ),
    );
  }
}

class RecentPanel extends ConsumerWidget {
  const RecentPanel({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = context.strings;
    final desktop = context.wide;
    final catalog = ref.watch(serverCatalogProvider);
    final byId = {for (final node in catalog.servers) node.id: node};
    final recent = ref
        .watch(serverHistoryProvider)
        .recent
        .map((id) => byId[id])
        .nonNulls
        .take(3);
    return Panel(
      minHeight: desktop ? (context.compactDesktop ? 116 : 170) : 142,
      padding: desktop
          ? EdgeInsets.all(context.compactDesktop ? 12 : 18)
          : const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PanelTitle(
            t.vpnRecent,
            trailing: Touch(
              onTap: recent.isEmpty
                  ? null
                  : () => ref.read(serverHistoryProvider.notifier).record(null),
              child: Text(
                t.vpnClear,
                style: p.type(11, color: p.muted),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (recent.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 22),
              child: Text(
                t.vpnEmptyRecent,
                textAlign: TextAlign.center,
                style: p.type(12, color: p.muted),
              ),
            ),
          for (final node in recent)
            Touch(
              onTap: () => switchServer(context, ref, node),
              child: Container(
                constraints: BoxConstraints(
                  minHeight: desktop ? (context.compactDesktop ? 30 : 36) : 44,
                ),
                child: Row(
                  children: [
                    (desktop ? Glyph.history : Glyph.clock).icon(14, p.muted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        node.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: p.type(12, bold: true),
                      ),
                    ),
                    if (desktop)
                      Expanded(
                        child: Text(
                          node.group.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: p.type(11, color: p.muted),
                        ),
                      ),
                    Text(
                      node.latency,
                      style: p.type(
                        11,
                        color: p.ping(node.delay),
                        mono: desktop,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
