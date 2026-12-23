import 'package:fl_clash/views/proxies/proxies.dart';
import 'package:fl_clash/widgets/scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/servers.dart';
import '../widgets/frame.dart';
import '../widgets/server_tiles.dart';
import '../widgets/style.dart';

class ServersPage extends ConsumerStatefulWidget {
  const ServersPage({super.key});
  @override
  ConsumerState<ServersPage> createState() => _ServersPageState();
}

class _ServersPageState extends ConsumerState<ServersPage> {
  final search = TextEditingController();
  bool byPing = false;
  bool favoritesOnly = false;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.strings;
    final desktop = context.wide;
    final filterSize = BoxConstraints(
      maxWidth: MediaQuery.sizeOf(context).width * .18,
    );
    final gap = SizedBox(height: desktop ? 18 : 14);
    final servers = ref.watch(serverCatalogProvider).servers;
    final favorites = ref.watch(
      serverHistoryProvider.select((v) => v.favorites),
    );
    final query = search.text.trim().toLowerCase();
    final groups = <String, List<Server>>{};
    for (final node in servers) {
      if (favoritesOnly && !favorites.contains(node.id)) continue;
      if (!'${node.name} ${node.group.name} ${node.proxy.type}'
          .toLowerCase()
          .contains(query)) {
        continue;
      }
      (groups[node.group.name] ??= []).add(node);
    }
    if (byPing) {
      for (final nodes in groups.values) {
        nodes.sort((a, b) => a.rank.compareTo(b.rank));
      }
    }
    final count = groups.values.fold(0, (sum, nodes) => sum + nodes.length);
    final sort = ActionChipButton(
      byPing ? t.vpnDefault : t.vpnSort,
      Glyph.sort,
      () => setState(() => byPing = !byPing),
      active: byPing,
    );
    final field = Container(
      height: desktop ? 44 : 48,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: p.box(
        desktop ? 12 : 24,
        line: p.dark ? p.border : null,
        shadow: true,
      ),
      child: Row(
        children: [
          Glyph.search.icon(16, p.muted),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: search,
              style: p.type(13),
              cursorColor: p.accent,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                isCollapsed: true,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: t.vpnSearch,
                hintStyle: p.type(13, color: p.muted),
                filled: false,
                border: InputBorder.none,
              ),
            ),
          ),
          if (query.isNotEmpty)
            Touch(
              hint: MaterialLocalizations.of(context).deleteButtonTooltip,
              onTap: () => setState(search.clear),
              child: Icon(Icons.close, size: 18, color: p.secondary),
            ),
        ],
      ),
    );
    final favoriteCount = servers.where((s) => favorites.contains(s.id)).length;
    void toggleFavorites() => setState(() => favoritesOnly = !favoritesOnly);
    return ConnectionPage(
      title: t.vpnServers,
      subtitle: '${t.vpnCount(servers.length)} · ${t.vpnRecommendHint}',
      mobileAction: sort,
      desktopAction: desktop ? null : sort,
      slivers: [
        DecoratedSliver(
          decoration: p.box(
            desktop ? 18 : 20,
            line: p.dark ? p.border : null,
            shadow: true,
          ),
          sliver: SliverPadding(
            padding: EdgeInsets.symmetric(
              horizontal: 16,
              vertical: desktop ? 16 : 14,
            ),
            sliver: SliverList.list(
              children: [
                PanelTitle(
                  favoritesOnly ? t.vpnFavorites : t.vpnAll,
                  note: t.vpnCount(count),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          t.vpnSwitchHint,
                          style: p.type(11, color: p.muted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (!desktop)
                        Touch(
                          hint: t.vpnFavorites,
                          selected: favoritesOnly,
                          onTap: toggleFavorites,
                          child: Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: Glyph.star.icon(
                              16,
                              favoritesOnly ? p.accent : p.muted,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (ref.watch(switchingProvider))
                  LinearProgressIndicator(color: p.accent, minHeight: 2),
                if (count == 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Text(
                      servers.isEmpty ? t.vpnNoNodes : t.vpnNoResults,
                      style: p.type(13, color: p.secondary),
                    ),
                  ),
                for (final entry in groups.entries) ...[
                  _GroupHeading(entry.key, entry.value),
                  for (final node in entry.value)
                    _ServerRow(node, key: ValueKey(node.id)),
                ],
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Center(
              child: TextButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => CommonScaffold(
                      title: t.vpnServerGroups,
                      body: const ProxiesView(),
                    ),
                  ),
                ),
                icon: Icon(Icons.tune, size: 16, color: p.muted),
                label: Text(
                  t.vpnServerGroups,
                  style: p.type(12, color: p.secondary),
                ),
              ),
            ),
          ),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (desktop)
            Row(
              children: [
                Expanded(child: field),
                const SizedBox(width: 12),
                ConstrainedBox(constraints: filterSize, child: sort),
                const SizedBox(width: 12),
                ConstrainedBox(
                  constraints: filterSize,
                  child: ActionChipButton(
                    '${t.vpnFavorites} $favoriteCount',
                    Glyph.star,
                    toggleFavorites,
                    active: favoritesOnly,
                  ),
                ),
              ],
            )
          else
            field,
          gap,
          if (query.isEmpty && !favoritesOnly && servers.isNotEmpty) ...[
            PanelTitle(
              t.vpnRecommend,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Glyph.zap.icon(13, p.muted),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      t.vpnRecommendHint,
                      style: p.type(11, color: p.muted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: desktop ? 10 : 8),
            const ServerTiles(),
            gap,
          ],
        ],
      ),
    );
  }
}

class _GroupHeading extends StatelessWidget {
  const _GroupHeading(this.name, this.nodes);
  final String name;
  final List<Server> nodes;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final measured = nodes.map((s) => s.delay).nonNulls.where((d) => d > 0);
    final avg = measured.isEmpty
        ? null
        : (measured.reduce((a, b) => a + b) / measured.length).round();
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 36),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$name · ${nodes.length}',
              style: p.type(12, color: p.secondary, bold: true),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (avg != null) Text('≈ $avg ms', style: p.type(11, color: p.muted)),
        ],
      ),
    );
  }
}

class _ServerRow extends ConsumerWidget {
  const _ServerRow(this.node, {super.key});
  final Server node;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final desktop = context.wide;
    final t = context.strings;
    final active = node.selected;
    return Padding(
      padding: EdgeInsets.only(bottom: desktop ? 8 : 0),
      child: DecoratedBox(
        decoration: p.box(
          desktop ? 10 : 12,
          fill: active ? p.tint : Colors.transparent,
          line: active && desktop ? p.accent.withValues(alpha: .28) : null,
        ),
        child: Touch(
          onTap: () => switchServer(context, ref, node),
          selected: active,
          hint: node.name,
          child: Container(
            constraints: BoxConstraints(minHeight: desktop ? 44 : 52),
            padding: const EdgeInsets.fromLTRB(7, 4, 12, 4),
            child: Row(
              children: [
                FavoriteButton(node),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        node.name,
                        style: p.type(13, bold: true),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        node.proxy.type,
                        style: p.type(11, color: p.muted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  width: desktop ? 100 : 54,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      node.latency,
                      style: p.type(
                        12,
                        color: p.ping(node.delay),
                        mono: desktop,
                        bold: true,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: desktop ? 36 : 10),
                Container(
                  width: desktop ? 60 : 56,
                  height: 28,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  decoration: p.box(8, fill: active ? p.accent : p.subtle),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      active ? t.vpnCurrent : t.vpnSwitch,
                      style: p.type(
                        11,
                        color: active ? p.onAccent : p.secondary,
                        bold: true,
                      ),
                    ),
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
