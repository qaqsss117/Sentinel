import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/xboard/features/latency/services/auto_latency_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../providers/servers.dart';
import '../widgets/frame.dart';
import '../widgets/style.dart';
import '../widgets/traffic.dart';

Future<void> _export(BuildContext context) async {
  final t = context.strings;
  try {
    final saved = await globalState.appController.exportLogs();
    if (saved && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(t.exportSuccess)));
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(t.xboardOperationFailed)));
    }
  }
}

class DetailsPage extends ConsumerWidget {
  const DetailsPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final desktop = context.wide;
    final t = context.strings;
    final node = ref.watch(serverCatalogProvider.select((c) => c.current));
    final gap = SizedBox(height: desktop ? 18 : 14);
    void refresh() {
      autoLatencyService.testCurrentNode(forceTest: true);
      detectionState.startCheck();
    }

    return ConnectionPage(
      title: t.vpnDetails,
      subtitle: t.vpnDetailsHint,
      mobileAction: ActionChipButton(
        t.exportLogs,
        Glyph.download,
        () => _export(context),
        small: true,
      ),
      showSubtitle: true,
      desktopAction: SquareAction(
        glyph: Glyph.refresh,
        hint: t.refresh,
        onTap: refresh,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Metrics(node),
          gap,
          if (desktop)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(child: _TrafficChart()),
                const SizedBox(width: 18),
                SizedBox(
                  width: (MediaQuery.sizeOf(context).width * .29).clamp(
                    226.0,
                    340.0,
                  ),
                  child: _Session(node),
                ),
              ],
            )
          else
            _Session(node),
          gap,
          if ((node?.delay ?? 0) < 0) ...[_Warning(refresh), gap],
          const _LogPanel(),
        ],
      ),
    );
  }
}

class _Metrics extends ConsumerWidget {
  const _Metrics(this.node);
  final Server? node;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = context.strings;
    final desktop = context.wide;
    final time = ref.watch(runTimeProvider);
    final traffic = ref.watch(totalTrafficProvider);
    final samples = ref.watch(trafficsProvider).list;
    String peak(bool up) {
      final max = samples.fold<int>(0, (prev, s) {
        final value = (up ? s.up : s.down).value;
        return value > prev ? value : prev;
      });
      return '${t.vpnPeak} ${mbps(max, digits: 1)} Mbps';
    }

    Widget metric(
      Glyph icon,
      String label,
      String value,
      String note, {
      bool accent = false,
    }) {
      return Expanded(
        child: Panel(
          radius: desktop ? 18 : 16,
          minHeight: desktop ? 104 : 96,
          padding: EdgeInsets.all(
            MediaQuery.sizeOf(context).width < 365 ? 9 : 14,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  icon.icon(
                    desktop ? 15 : 13,
                    desktop || icon == Glyph.down ? p.accent : p.muted,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      label,
                      style: p.type(11, color: p.muted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: value.split(' ').first,
                          style: p.type(
                            desktop
                                ? 22
                                : icon == Glyph.timer
                                ? 16
                                : 20,
                            mono: true,
                            bold: true,
                          ),
                        ),
                        if (value.contains(' '))
                          TextSpan(
                            text: '  ${value.split(' ').last}',
                            style: p.type(11, color: p.muted),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              Text(
                note,
                style: p.type(10, color: accent ? p.accent : p.muted),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      );
    }

    final gap = SizedBox(width: desktop ? 12 : 10);
    return Row(
      children: [
        metric(
          Glyph.timer,
          t.vpnDuration,
          utils.getTimeText(time),
          time == null ? t.vpnOff : t.vpnSession,
        ),
        gap,
        metric(Glyph.down, t.vpnDown, traffic.down.show, peak(false)),
        gap,
        if (desktop) ...[
          metric(Glyph.up, t.vpnUp, traffic.up.show, peak(true)),
          gap,
        ],
        metric(
          Glyph.activity,
          t.vpnPing,
          node?.latency ?? '—',
          node?.name ?? '—',
          accent: time != null,
        ),
      ],
    );
  }
}

class _TrafficChart extends ConsumerWidget {
  const _TrafficChart();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.strings;
    final p = context.palette;
    final samples = ref.watch(trafficsProvider).list.reversed.take(8).toList();
    String tick(int i) => samples.length <= i
        ? '—'
        : DateFormat(
            'HH:mm:ss',
          ).format(DateTime.fromMillisecondsSinceEpoch(samples[i].id));
    return Panel(
      padding: const EdgeInsets.all(18),
      minHeight: 232,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          PanelTitle(
            t.vpnChart,
            trailing: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                for (final (label, color) in [
                  (t.vpnDown, p.accent),
                  (t.vpnUp, p.soft),
                ]) ...[
                  const SizedBox(width: 10),
                  Icon(Icons.circle, size: 8, color: color),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      label,
                      style: p.type(11, color: p.muted),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 72),
          const TrafficBars(),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final i in [7, 5, 3])
                Flexible(
                  child: Text(
                    tick(i),
                    style: p.type(10, color: p.muted, mono: true),
                    maxLines: 1,
                  ),
                ),
              Flexible(
                child: Text(
                  t.vpnNow,
                  style: p.type(11, color: p.accent),
                  maxLines: 1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Session extends ConsumerWidget {
  const _Session(this.node);
  final Server? node;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = context.strings;
    final desktop = context.wide;
    final mode = ref.watch(patchClashConfigProvider.select((v) => v.mode));
    Widget item(String label, String? value) {
      return ConstrainedBox(
        constraints: BoxConstraints(minHeight: desktop ? 34 : 44),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: p.type(12, color: p.muted),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: Text(
                value ?? '—',
                textAlign: TextAlign.right,
                style: p.type(
                  12,
                  mono: value != null && value.codeUnits.every((u) => u < 128),
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
    }

    return Panel(
      line: true,
      minHeight: desktop ? 232 : 222,
      padding: desktop
          ? const EdgeInsets.all(18)
          : const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t.vpnInfo, style: p.type(13, bold: true)),
          item(t.vpnProtocol, node?.proxy.type),
          item(t.xboardProxyMode, Intl.message(mode.name)),
          item(t.vpnNode, node?.name),
          ValueListenableBuilder(
            valueListenable: detectionState.state,
            builder: (_, state, _) => item(t.vpnExit, state.ipInfo?.ip),
          ),
          if (desktop) item(t.vpnLocal, ref.watch(localIpProvider)),
        ],
      ),
    );
  }
}

class _Warning extends StatelessWidget {
  const _Warning(this.onRetry);
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.strings;
    return Container(
      decoration: p.box(16, fill: p.warnSurface, line: VpnPalette.warning),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      child: Row(
        children: [
          Glyph.alert.icon(16, VpnPalette.warning),
          const SizedBox(width: 10),
          Expanded(
            child: Text(t.vpnTimeout, style: p.type(12, color: p.warn)),
          ),
          const SizedBox(width: 10),
          Touch(
            onTap: onRetry,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 14),
              decoration: p.box(8, fill: VpnPalette.warning),
              child: Text(
                t.vpnRetry,
                style: p.type(11, bold: true, color: const Color(0xff2b2113)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LogPanel extends ConsumerWidget {
  const _LogPanel();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = context.strings;
    final logs = ref.watch(logsProvider).list.reversed.toList();
    final enabled = ref.watch(appSettingProvider.select((s) => s.openLogs));
    final desktop = context.wide;
    void viewAll() => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.base,
      builder: (ctx) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: .8,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                PanelTitle(
                  t.vpnLogs,
                  trailing: Switch.adaptive(
                    activeTrackColor: p.accent,
                    value: enabled,
                    onChanged: (value) {
                      ref
                          .read(appSettingProvider.notifier)
                          .updateState((s) => s.copyWith(openLogs: value));
                      Navigator.pop(ctx);
                    },
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: logs.length,
                    itemBuilder: (_, i) => _LogEntry(logs[i], expanded: true),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return Panel(
      line: true,
      minHeight: desktop ? 240 : 198,
      padding: EdgeInsets.all(desktop ? 18 : 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        mainAxisSize: MainAxisSize.min,
        children: [
          PanelTitle(
            desktop ? t.vpnLogsHint : t.vpnLogs,
            note: t.vpnCount(logs.length),
            trailing: Touch(
              onTap: () => _export(context),
              child: Text(t.exportLogs, style: p.type(11, color: p.accent)),
            ),
          ),
          const SizedBox(height: 10),
          if (logs.isEmpty)
            Text(t.vpnNoLogs, style: p.type(12, color: p.muted)),
          for (final entry in logs.take(desktop ? 4 : 3)) _LogEntry(entry),
          Touch(
            onTap: !enabled && logs.isEmpty
                ? () => ref
                      .read(appSettingProvider.notifier)
                      .updateState((s) => s.copyWith(openLogs: true))
                : viewAll,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                !enabled && logs.isEmpty ? t.vpnEnableLogs : t.vpnViewLogs,
                style: p.type(12, color: p.accent),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LogEntry extends StatelessWidget {
  const _LogEntry(this.log, {this.expanded = false});
  final Log log;
  final bool expanded;
  @override
  Widget build(BuildContext context) {
    final t = context.strings;
    final p = context.palette;
    final (label, color, bg) = switch (log.logLevel) {
      LogLevel.warning => (t.vpnWarning, p.warn, p.warnSurface),
      LogLevel.error => (t.vpnError, VpnPalette.red, p.warnSurface),
      _ => (t.vpnMessage, p.accent, p.tint),
    };
    final date = DateTime.tryParse(log.dateTime);
    return Container(
      constraints: BoxConstraints(minHeight: context.wide ? 40 : 34),
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Text(
            date == null ? '—' : DateFormat('HH:mm:ss').format(date),
            style: p.type(11, color: p.muted, mono: true),
          ),
          const SizedBox(width: 10),
          Container(
            decoration: p.box(6, fill: bg),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            child: Text(label, style: p.type(10, color: color)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: expanded
                ? SelectableText(
                    log.payload,
                    style: p.type(12, color: p.secondary),
                  )
                : Text(
                    log.payload,
                    style: p.type(11, color: p.secondary),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
          ),
        ],
      ),
    );
  }
}
