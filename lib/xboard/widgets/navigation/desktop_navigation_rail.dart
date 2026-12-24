import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/connection/providers/servers.dart';
import '../../features/connection/widgets/frame.dart';
import '../../features/connection/widgets/style.dart';

class DesktopNavigationRail extends StatelessWidget {
  const DesktopNavigationRail({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.extended = false,
  });
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final bool extended;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.strings;
    final compact = context.compactDesktop;
    final items = [
      (t.vpnHome, Glyph.power),
      (t.vpnServers, Glyph.globe),
      (t.vpnDetails, Glyph.activity),
      (t.xboardPurchaseSubscription, Glyph.star),
      (t.vpnPrivacy, Glyph.settings),
    ];
    // Invite and other service routes belong to Privacy & Settings.
    final activeIndex = selectedIndex < items.length ? selectedIndex : -1;
    return Container(
      width: extended ? context.railWidth : 81,
      decoration: BoxDecoration(
        color: p.sidebar,
        border: Border(right: BorderSide(color: p.border)),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: context.narrowDesktop ? 12 : 16,
        vertical: compact ? 14 : 22,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: extended
                        ? MainAxisAlignment.start
                        : MainAxisAlignment.center,
                    children: [
                      const BrandMark(),
                      if (extended) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            appName,
                            style: p.type(16, bold: true),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: compact ? 14 : 18),
                  if (extended)
                    Text(
                      t.vpnNavigation,
                      style: p.type(11, color: p.muted),
                      maxLines: 1,
                    ),
                  for (final (index, (label, glyph)) in items.indexed) ...[
                    SizedBox(height: compact ? 10 : 18),
                    DecoratedBox(
                      decoration: p.box(
                        10,
                        fill: activeIndex == index
                            ? p.tint
                            : Colors.transparent,
                      ),
                      child: Touch(
                        hint: extended ? null : label,
                        selected: index == activeIndex,
                        onTap: () => onDestinationSelected(index),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 42),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Row(
                            mainAxisAlignment: extended
                                ? MainAxisAlignment.start
                                : MainAxisAlignment.center,
                            children: [
                              glyph.icon(
                                18,
                                activeIndex == index ? p.accent : p.muted,
                              ),
                              if (extended) ...[
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    label,
                                    style: p.type(
                                      13,
                                      color: activeIndex == index
                                          ? p.text
                                          : p.secondary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (extended && MediaQuery.sizeOf(context).height >= 500) ...[
            const _RailStatus(),
            SizedBox(height: compact ? 10 : 18),
            const AccountEntry(),
          ],
        ],
      ),
    );
  }
}

class _RailStatus extends ConsumerWidget {
  const _RailStatus();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final time = ref.watch(runTimeProvider);
    final name = ref.watch(
      serverCatalogProvider.select((c) => c.current?.name),
    );
    final color = time == null ? p.secondary : p.accent;
    return Panel(
      radius: 14,
      minHeight: 78,
      padding: EdgeInsets.all(context.narrowDesktop ? 10 : 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.circle, color: color, size: 8),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  time == null ? context.strings.vpnOff : context.strings.vpnOn,
                  style: p.type(12, color: color),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    utils.getTimeText(time),
                    style: p.type(11, mono: true, color: p.secondary),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Glyph.pin.icon(14, p.muted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  name ?? '—',
                  style: p.type(11, color: p.secondary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
