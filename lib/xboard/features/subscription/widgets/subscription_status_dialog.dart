import 'package:flutter/material.dart';
import '../services/subscription_status_service.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/xboard/features/connection/widgets/service_page_theme.dart';
import 'package:fl_clash/xboard/features/connection/widgets/style.dart';
class SubscriptionStatusDialog extends StatelessWidget {
  final SubscriptionStatusResult statusResult;
  final VoidCallback? onPurchase;
  final VoidCallback? onRefresh;
  const SubscriptionStatusDialog({
    super.key,
    required this.statusResult,
    this.onPurchase,
    this.onRefresh,
  });
  static Future<String?> show(
    BuildContext context,
    SubscriptionStatusResult statusResult, {
    VoidCallback? onPurchase,
    VoidCallback? onRefresh,
  }) {
    return showDialog<String>(
      context: context,
      barrierDismissible: false, // 防止点击外部关闭
      builder: (context) => SubscriptionStatusDialog(
        statusResult: statusResult,
        onPurchase: onPurchase,
        onRefresh: onRefresh,
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    return ServicePageTheme(
      child: Builder(
        builder: (context) {
          return AlertDialog(
            icon: _buildIcon(context),
            title: Text(
              _getTitle(context),
              style: context.palette.type(18, bold: true),
              textAlign: TextAlign.center,
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    statusResult.getDetailMessage(context) ??
                        statusResult.getMessage(context),
                    style: context.palette.type(
                      13,
                      color: context.palette.secondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (_shouldShowFeatureList()) ...[
                    const SizedBox(height: 16),
                    _buildFeatureList(context),
                  ],
                ],
              ),
            ),
            actions: [
              // 使用Column实现竖排按钮，右对齐
              SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: _buildActions(context),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
  Widget _buildIcon(BuildContext context) {
    final p = context.palette;
    Color iconColor;
    IconData iconData;
    switch (statusResult.type) {
      case SubscriptionStatusType.noSubscription:
        iconColor = p.accent;
        iconData = Icons.card_giftcard;
        break;
      case SubscriptionStatusType.expired:
        iconColor = VpnPalette.red;
        iconData = Icons.schedule;
        break;
      case SubscriptionStatusType.exhausted:
        iconColor = p.warn;
        iconData = Icons.data_usage;
        break;
      default:
        iconColor = p.accent;
        iconData = Icons.check_circle;
    }
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: p.box(12, fill: iconColor.withValues(alpha: .12)),
      child: Icon(
        iconData,
        color: iconColor,
        size: 32,
      ),
    );
  }
  String _getTitle(BuildContext context) {
    switch (statusResult.type) {
      case SubscriptionStatusType.noSubscription:
        return AppLocalizations.of(context).xboardNoAvailablePlan;
      case SubscriptionStatusType.expired:
        return AppLocalizations.of(context).xboardSubscriptionHasExpired;
      case SubscriptionStatusType.exhausted:
        return AppLocalizations.of(context).xboardTrafficUsedUp;
      default:
        return AppLocalizations.of(context).xboardSubscriptionStatus;
    }
  }
  bool _shouldShowFeatureList() {
    return statusResult.type == SubscriptionStatusType.noSubscription;
  }
  Widget _buildFeatureList(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: p.box(12, fill: p.subtle, line: p.border),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context).xboardAfterPurchasingPlan,
            style: p.type(13, bold: true, color: p.accent),
          ),
          const SizedBox(height: 12),
          _buildFeatureItem(
            context,
            Icons.speed,
            AppLocalizations.of(context).xboardHighSpeedNetwork,
            AppLocalizations.of(context).xboardEnjoyFastNetworkExperience,
          ),
          const SizedBox(height: 8),
          _buildFeatureItem(
            context,
            Icons.security,
            AppLocalizations.of(context).xboardSecureEncryption,
            AppLocalizations.of(context).xboardProtectNetworkPrivacy,
          ),
          const SizedBox(height: 8),
          _buildFeatureItem(
            context,
            Icons.public,
            AppLocalizations.of(context).xboardGlobalNodes,
            AppLocalizations.of(context).xboardConnectGlobalQualityNodes,
          ),
          const SizedBox(height: 8),
          _buildFeatureItem(
            context,
            Icons.support_agent,
            AppLocalizations.of(context).xboardProfessionalSupport,
            AppLocalizations.of(context).xboard24HourCustomerService,
          ),
        ],
      ),
    );
  }
  Widget _buildFeatureItem(
    BuildContext context,
    IconData icon,
    String title,
    String description,
  ) {
    final p = context.palette;
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: p.box(8, fill: p.tint),
          child: Icon(
            icon,
            size: 16,
            color: p.accent,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: p.type(13, bold: true),
              ),
              Text(
                description,
                style: p.type(12, color: p.secondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
  List<Widget> _buildActions(BuildContext context) {
    final p = context.palette;
    final actions = <Widget>[];
    if (statusResult.type == SubscriptionStatusType.expired ||
        statusResult.type == SubscriptionStatusType.exhausted) {
      actions.add(
        SizedBox(
          width: double.infinity,
          child: TextButton(
            onPressed: () {
              Navigator.of(context).pop('refresh');
              onRefresh?.call();
            },
            child: Text(
              AppLocalizations.of(context).xboardRefreshStatus,
              style: p.type(13, color: p.secondary),
            ),
          ),
        ),
      );
      actions.add(const SizedBox(height: 8));
    }
    actions.add(
      SizedBox(
        width: double.infinity,
        child: TextButton(
          onPressed: () => Navigator.of(context).pop('later'),
          child: Text(
            AppLocalizations.of(context).xboardHandleLater,
            style: p.type(13, color: p.secondary),
          ),
        ),
      ),
    );
    actions.add(const SizedBox(height: 8));
    actions.add(
      SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: () {
            Navigator.of(context).pop('purchase');
            onPurchase?.call();
          },
          style: FilledButton.styleFrom(
            backgroundColor: _getPrimaryButtonColor(context),
            foregroundColor: Colors.white,
          ),
          child: Text(_getPrimaryButtonText(context)),
        ),
      ),
    );
    return actions;
  }
  Color _getPrimaryButtonColor(BuildContext context) {
    switch (statusResult.type) {
      case SubscriptionStatusType.expired:
        return VpnPalette.red;
      case SubscriptionStatusType.exhausted:
        return context.palette.warn;
      default:
        return context.palette.accent;
    }
  }
  String _getPrimaryButtonText(BuildContext context) {
    switch (statusResult.type) {
      case SubscriptionStatusType.noSubscription:
        return AppLocalizations.of(context).xboardPurchasePlan;
      case SubscriptionStatusType.expired:
        return AppLocalizations.of(context).xboardRenewPlan;
      case SubscriptionStatusType.exhausted:
        return AppLocalizations.of(context).xboardPurchaseTraffic;
      default:
        return AppLocalizations.of(context).xboardConfirmAction;
    }
  }
}