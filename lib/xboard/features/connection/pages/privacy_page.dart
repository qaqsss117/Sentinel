import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/xboard/features/discovery/discovery_shortcuts.dart';
import 'package:fl_clash/xboard/features/invite/dialogs/logout_dialog.dart';
import 'package:fl_clash/xboard/features/invite/dialogs/theme_dialog.dart';
import 'package:fl_clash/xboard/features/shared/widgets/xboard_outbound_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../widgets/frame.dart';
import '../widgets/style.dart';

class PrivacyPage extends ConsumerWidget {
  const PrivacyPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.strings;
    final p = context.palette;
    final desktop = context.wide;
    final settings = ref.watch(appSettingProvider);
    final mode = ref.watch(patchClashConfigProvider.select((v) => v.mode));
    final version = globalState.isInit ? globalState.packageInfo.version : '';
    final gap = SizedBox(height: desktop ? 18 : 14);
    Widget section(String heading, List<Widget> children) => Panel(
      line: true,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(heading, style: p.type(12, color: p.muted, bold: true)),
          ...children,
        ],
      ),
    );
    Widget setting(
      String label,
      VoidCallback action, {
      String? detail,
      String? value,
    }) => Touch(
      onTap: action,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: detail == null ? 52 : 56),
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: p.type(13, bold: true)),
                  if (detail != null)
                    Text(detail, style: p.type(11, color: p.muted)),
                ],
              ),
            ),
            if (value != null)
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: p.type(12, color: detail != null ? p.accent : p.muted),
                ),
              ),
            const SizedBox(width: 6),
            Glyph.next.icon(14, p.muted),
          ],
        ),
      ),
    );
    final security = section(t.vpnSecurity, [
      _Toggle(
        t.vpnClose,
        t.vpnCloseHint,
        settings.closeConnections,
        (v) => ref
            .read(appSettingProvider.notifier)
            .updateState((s) => s.copyWith(closeConnections: v)),
      ),
      _Toggle(
        t.overrideDns,
        t.overrideDnsDesc,
        ref.watch(overrideDnsProvider),
        (v) => ref.read(overrideDnsProvider.notifier).value = v,
      ),
      _Toggle(
        t.vpnAuto,
        t.autoRunDesc,
        settings.autoRun,
        (v) => ref
            .read(appSettingProvider.notifier)
            .updateState((s) => s.copyWith(autoRun: v)),
      ),
    ]);
    final modeName = Intl.message(mode.name);
    final connection = section(t.vpnConnection, [
      setting(
        t.xboardProxyMode,
        () => showModalBottomSheet<void>(
          context: context,
          backgroundColor: p.card,
          isScrollControlled: true,
          builder: (_) => const SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: XBoardOutboundMode(),
            ),
          ),
        ),
        detail: '${t.vpnCurrent} · $modeName',
        value: modeName,
      ),
    ]);
    final account = section(t.vpnAccount, [
      const AccountEntry(settings: true),
      setting(
        '${t.vpnAbout} $appName',
        () => showAboutDialog(
          context: context,
          applicationName: appName,
          applicationVersion: version,
          applicationIcon: const BrandMark(),
        ),
        value: version.isEmpty ? null : 'v$version',
      ),
    ]);
    final services = section(t.vpnServices, [
      setting(
        t.switchTheme,
        () => showDialog<void>(
          context: context,
          builder: (_) => const ThemeDialog(),
        ),
      ),
      setting(t.xboardPlans, () => context.go('/plans')),
      setting(t.discoveryTitle, () => context.go('/discover')),
      setting(t.invite, () => context.go('/invite')),
      setting(t.onlineSupport, () => context.push('/support')),
      const DiscoveryShortcuts(),
    ]);
    final logout = DecoratedBox(
      decoration: p.box(16, fill: Color(p.dark ? 0xff2e1519 : 0xfffff0f1)),
      child: Touch(
        onTap: () => showDialog<void>(
          context: context,
          builder: (_) => const LogoutDialog(),
        ),
        child: SizedBox(
          height: 52,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Glyph.logout.icon(18, VpnPalette.red),
              const SizedBox(width: 10),
              Text(
                t.logout,
                style: p.type(14, bold: true, color: VpnPalette.red),
              ),
            ],
          ),
        ),
      ),
    );
    return ConnectionPage(
      title: t.vpnPrivacy,
      subtitle: t.vpnPrivacyHint,
      showSubtitle: true,
      child: desktop
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    children: [security, gap, connection, gap, account],
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(child: Column(children: [services, gap, logout])),
              ],
            )
          : Column(
              children: [
                security,
                gap,
                connection,
                gap,
                account,
                gap,
                logout,
                gap,
                services,
              ],
            ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle(this.title, this.subtitle, this.value, this.onChanged);
  final String title, subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      toggled: value,
      child: Touch(
        onTap: () => onChanged(!value),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(title, style: p.type(13, bold: true)),
                      const SizedBox(height: 2),
                      Text(subtitle, style: p.type(11, color: p.muted)),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 48,
                  height: 28,
                  decoration: p.box(
                    14,
                    fill: value
                        ? p.accent
                        : Color(p.dark ? 0xff2c384a : 0xffc8d8d0),
                  ),
                  padding: const EdgeInsets.all(4),
                  alignment: value
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: value
                          ? p.onAccent
                          : p.dark
                          ? p.secondary
                          : Colors.white,
                    ),
                    child: const SizedBox.square(dimension: 20),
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
