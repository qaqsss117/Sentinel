import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/xboard/features/auth/providers/xboard_user_provider.dart';
import 'package:fl_clash/xboard/features/profile/profile.dart';
import 'package:go_router/go_router.dart';
import '../../connection/widgets/style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_clash/l10n/l10n.dart';
import '../services/subscription_status_service.dart';

class XBoardConnectButton extends ConsumerStatefulWidget {
  const XBoardConnectButton({
    super.key,
    this.isFloating = false,
    this.onToggle,
    this.nodeName,
    this.protocol,
    this.latency,
  });
  final bool isFloating;
  final String? protocol, latency, nodeName;

  /// Optional command adapter; the displayed state always comes from the runtime.
  final Future<void> Function(bool start)? onToggle;
  @override
  ConsumerState<XBoardConnectButton> createState() =>
      _XBoardConnectButtonState();
}

class _XBoardConnectButtonState extends ConsumerState<XBoardConnectButton> {
  bool _pending = false;
  bool _failed = false;

  bool get _ready =>
      ref.read(subscriptionInfoProvider)?.subscribeUrl.isNotEmpty == true &&
      ref.read(currentProfileProvider)?.subscriptionInfo != null &&
      !ref.read(profileImportProvider).isImporting;

  bool get _needsPurchase {
    final userState = ref.read(xboardUserProvider);
    if (!userState.isAuthenticated ||
        ref.read(subscriptionInfoProvider) == null) {
      return false;
    }
    final status = subscriptionStatusService.checkSubscriptionStatus(
      userState: userState,
      profileSubscriptionInfo: ref.read(currentProfileProvider)?.subscriptionInfo,
      isRefreshing: ref.read(profileImportProvider).isImporting,
      accountExpiredAt: subscriptionStatusService.earliestExpiredAt(
        ref.read(subscriptionInfoProvider)?.expiredAt,
        ref.read(userInfoProvider)?.expiredAt ?? userState.userInfo?.expiredAt,
      ),
    );
    return _requiresPurchase(status);
  }

  static bool _requiresPurchase(SubscriptionStatusResult? status) {
    return status?.type == SubscriptionStatusType.expired ||
        status?.type == SubscriptionStatusType.exhausted ||
        status?.type == SubscriptionStatusType.noSubscription;
  }

  void _goToPlans() {
    final planId = ref.read(subscriptionInfoProvider)?.planId;
    context.go(planId != null ? '/plans?planId=$planId' : '/plans');
  }

  void _handleTap() {
    if (_pending) return;
    final running = ref.read(runTimeProvider) != null;
    // 已停用时点击连接入口直接前往套餐购买；运行中仍允许停止，避免锁死断开能力。
    if (!running && _needsPurchase) {
      _goToPlans();
      return;
    }
    _toggle();
  }

  Future<void> _toggle() async {
    if (_pending) return;
    final running = ref.read(runTimeProvider) != null;
    if (!running && (!_ready || _needsPurchase)) return;
    setState(() {
      _pending = true;
      _failed = false;
    });
    try {
      if (widget.onToggle != null) {
        await widget.onToggle!(!running);
      } else {
        await globalState.appController.updateStatus(!running);
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _pending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final capability = ref.watch(startButtonSelectorStateProvider);
    final subscription = ref.watch(subscriptionInfoProvider);
    final profile = ref.watch(currentProfileProvider);
    final importing = ref.watch(profileImportProvider).isImporting;
    final runTime = ref.watch(runTimeProvider);
    final userState = ref.watch(xboardUserProvider);
    final userInfo = ref.watch(userInfoProvider);
    final running = runTime != null;
    final ready =
        capability.isInit &&
        capability.hasProfile &&
        subscription?.subscribeUrl.isNotEmpty == true &&
        profile?.subscriptionInfo != null &&
        !importing;
    final subscriptionStatus =
        userState.isAuthenticated && subscription != null
            ? subscriptionStatusService.checkSubscriptionStatus(
                userState: userState,
                profileSubscriptionInfo: profile?.subscriptionInfo,
                isRefreshing: importing,
                accountExpiredAt: subscriptionStatusService.earliestExpiredAt(
                  subscription.expiredAt,
                  userInfo?.expiredAt ?? userState.userInfo?.expiredAt,
                ),
              )
            : null;
    final needsPurchase = _requiresPurchase(subscriptionStatus);
    final expired =
        subscriptionStatus?.type == SubscriptionStatusType.expired;
    final l10n = AppLocalizations.of(context);
    final label = _pending
        ? l10n.loading
        : !running && needsPurchase
        ? expired
            ? l10n.xboardSubscriptionExpired
            : subscriptionStatus?.type == SubscriptionStatusType.exhausted
            ? l10n.xboardTrafficExhausted
            : l10n.xboardPurchasePlan
        : running
        ? l10n.xboardStopProxy
        : l10n.xboardStartProxy;
    final status = _failed
        ? l10n.xboardOperationFailed
        : running
        ? l10n.xboardRunningTime(utils.getTimeText(runTime))
        : needsPurchase
        ? (subscriptionStatus?.getDetailMessage(context) ??
            (expired
                ? l10n.xboardRenewToContinue
                : l10n.xboardPurchaseSubscriptionToUse))
        : importing || !capability.isInit
        ? l10n.xboardPreparingImport
        : !ready
        ? l10n.xboardNoAvailableSubscription
        : l10n.xboardConnectGlobalQualityNodes;
    final onTap = !_pending && (running || needsPurchase || ready)
        ? _handleTap
        : null;
    if (widget.isFloating) {
      return FloatingActionButton.extended(
        onPressed: onTap,
        icon: Icon(
          running
              ? Icons.stop_rounded
              : needsPurchase
              ? Icons.workspace_premium_outlined
              : Icons.power_settings_new_rounded,
        ),
        label: Text(label),
      );
    }
    final desktop = context.wide;
    final compact = desktop && context.compactDesktop;
    const p = VpnPalette(true, false);
    final color = needsPurchase && !running
        ? VpnPalette.red
        : running
        ? p.accent
        : onTap != null
        ? p.text
        : p.muted;
    final title = running ? l10n.vpnOn : label;
    final sub = _failed || (!running && (needsPurchase || !ready))
        ? status
        : [
            if (widget.nodeName != null) widget.nodeName!,
            if (widget.latency != null) '${l10n.vpnPing} ${widget.latency}',
          ].join(' · ');
    final ring = desktop ? (compact ? 108.0 : 140.0) : 112.0;
    final inner = desktop ? (compact ? 92.0 : 120.0) : 80.0;
    return Container(
      constraints: BoxConstraints(
        minHeight: desktop ? (compact ? 226 : 292) : 240,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(desktop ? 18 : 24),
        gradient: const LinearGradient(
          begin: Alignment(.2, -1),
          end: Alignment(-.2, 1),
          colors: [Color(0xff0f2a24), Color(0xff10161f)],
        ),
        border: desktop ? Border.all(color: p.border) : null,
        boxShadow: desktop && running
            ? const [
                BoxShadow(
                  color: Color(0x2600e39a),
                  offset: Offset(0, 14),
                  blurRadius: 36,
                ),
              ]
            : null,
      ),
      padding: compact
          ? const EdgeInsets.symmetric(horizontal: 16, vertical: 12)
          : EdgeInsets.fromLTRB(22, desktop ? 21 : 20, 22, desktop ? 18 : 2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: desktop ? 0 : 10),
                  height: 24,
                  decoration: p.box(
                    24,
                    fill: desktop ? Colors.transparent : p.tint,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle, size: 6, color: color),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          running ? l10n.vpnOn : l10n.vpnOff,
                          style: p.type(desktop ? 12 : 11, color: color),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (widget.protocol != null)
                Flexible(
                  child: Container(
                    height: 24,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    constraints: const BoxConstraints(maxWidth: 112),
                    decoration: p.box(20, fill: p.border),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        widget.protocol!,
                        style: p.type(11, color: p.secondary, mono: desktop),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: desktop ? (compact ? 8 : 16) : 14),
          Semantics(
            label: label,
            button: true,
            enabled: onTap != null,
            child: Tooltip(
              message: label,
              child: Container(
                height: ring,
                width: ring,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xff0f2a24),
                  border: Border.all(color: color, width: 2),
                  boxShadow: desktop && running
                      ? const [
                          BoxShadow(
                            color: Color(0x4000e39a),
                            offset: Offset(0, 10),
                            blurRadius: 44,
                          ),
                        ]
                      : null,
                ),
                child: Material(
                  shape: const CircleBorder(),
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onTap,
                    customBorder: const CircleBorder(),
                    child: Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: inner,
                        height: inner,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: p.soft,
                          gradient: desktop && onTap != null && !needsPurchase
                              ? const LinearGradient(
                                  begin: Alignment.topRight,
                                  end: Alignment.bottomLeft,
                                  colors: [
                                    Color(0xff00f2a8),
                                    Color(0xff00c08a),
                                  ],
                                )
                              : null,
                        ),
                        child: _pending
                            ? CircularProgressIndicator(
                                strokeWidth: 2,
                                color: p.accent,
                              )
                            : desktop
                            ? Glyph.largePower.icon(
                                compact ? 36 : 44,
                                (onTap == null || needsPurchase) ? color : null,
                              )
                            : Glyph.mobilePower.icon(28, color),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: desktop ? (compact ? 8 : 12) : 14),
          Text(
            title,
            style: p.type(desktop ? 18 : 17, bold: true),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: desktop ? (compact ? 6 : 10) : 12),
          Semantics(
            liveRegion: true,
            child: Text(
              sub.isEmpty ? status : sub,
              style: p.type(
                12,
                color: _failed || (needsPurchase && !running)
                    ? VpnPalette.red
                    : p.secondary,
              ),
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
