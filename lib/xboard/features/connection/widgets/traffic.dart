import 'dart:math' as math;
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'style.dart';

String mbps(int bytes, {int digits = 2}) =>
    (bytes * 8 / 1000000).toStringAsFixed(digits);

class TrafficBars extends ConsumerWidget {
  const TrafficBars({super.key, this.compact = false});
  final bool compact;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final count = compact ? 5 : 8;
    final samples = ref
        .watch(trafficsProvider)
        .list
        .reversed
        .take(count)
        .toList()
        .reversed;
    final values = [
      ...List<int>.filled((count - samples.length) * 2, 0),
      for (final t in samples) ...[t.up.value, t.down.value],
    ];
    final peak = values.fold<int>(1, math.max);
    final chartHeight = compact ? (context.compactDesktop ? 24.0 : 34.0) : 74.0;
    return SizedBox(
      height: chartHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (index, value) in values.indexed) ...[
            if (index != 0) SizedBox(width: compact ? 4 : 6),
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                height: 2 + value / peak * (compact ? chartHeight - 6 : 62),
                decoration: p.box(
                  compact ? 2 : 3,
                  fill: index.isEven ? p.soft : p.accent,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class SpeedPanel extends ConsumerWidget {
  const SpeedPanel({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = context.strings;
    final desktop = context.wide;
    final compact = desktop && context.compactDesktop;
    final values = ref.watch(trafficsProvider);
    final traffic = values.length == 0 ? null : values[values.length - 1];

    Widget rate(bool down, TrafficValue? speed) {
      final label = Text(
        down ? t.vpnDown : t.vpnUp,
        style: p.type(11, color: p.muted),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
      final number = Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: mbps(speed?.value ?? 0, digits: desktop ? 2 : 1),
              style: p.type(desktop ? 18 : 15, mono: desktop, bold: true),
            ),
            TextSpan(
              text: ' Mbps',
              style: p.type(
                desktop ? 10 : 14,
                color: desktop ? p.muted : p.text,
                bold: !desktop,
              ),
            ),
          ],
        ),
        maxLines: 1,
      );
      return Row(
        children: [
          Container(
            width: desktop ? 30 : 32,
            height: desktop ? 30 : 32,
            alignment: Alignment.center,
            decoration: p.box(
              desktop ? 10 : 8,
              fill: down
                  ? p.tint
                  : p.dark
                  ? p.subtle
                  : p.button,
            ),
            child: (down ? Glyph.down : Glyph.up).icon(
              desktop ? 15 : 14,
              down ? p.accent : p.secondary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (desktop) label,
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: number,
                ),
                if (!desktop) ...[const SizedBox(height: 2), label],
              ],
            ),
          ),
        ],
      );
    }

    return Panel(
      minHeight: desktop ? (compact ? 154 : 200) : 101,
      padding: compact
          ? const EdgeInsets.symmetric(horizontal: 14, vertical: 10)
          : const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          PanelTitle(
            t.vpnSpeed,
            trailing: Text(
              desktop ? 'Mbps' : t.vpnSession,
              style: p.type(11, color: p.muted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (desktop) ...[
            rate(true, traffic?.down),
            rate(false, traffic?.up),
            const TrafficBars(compact: true),
          ] else ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: rate(true, traffic?.down)),
                const SizedBox(width: 16),
                Expanded(child: rate(false, traffic?.up)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class DurationPanel extends ConsumerWidget {
  const DurationPanel({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    return Panel(
      minHeight: context.compactDesktop ? 60 : 74,
      padding: EdgeInsets.symmetric(
        horizontal: 14,
        vertical: context.compactDesktop ? 8 : 10,
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: p.box(10, fill: p.tint),
            child: Glyph.timer.icon(16, p.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.strings.vpnDuration,
                  style: p.type(11, color: p.muted),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    utils.getTimeText(ref.watch(runTimeProvider)),
                    style: p.type(18, mono: true, bold: true),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
