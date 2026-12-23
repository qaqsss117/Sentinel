import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/xboard/features/invite/dialogs/theme_dialog.dart';
import 'package:fl_clash/xboard/features/invite/dialogs/logout_dialog.dart';

class UserMenuWidget extends ConsumerWidget {
  const UserMenuWidget({super.key, this.child});
  final Widget? child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<String>(
      tooltip: appLocalizations.userCenter,
      onSelected: (value) {
        if (value == 'plans' || value == 'invite') {
          context.go('/$value');
        } else if (value == 'discover') {
          context.go('/discover');
        } else if (value == 'theme') {
          _showThemeDialog(context);
        } else if (value == 'logout') {
          _showLogoutDialog(context);
        }
      },
      itemBuilder: (BuildContext context) => [
        for (final (value, icon, label) in [
          ('plans', Icons.shopping_bag_outlined, appLocalizations.xboardPlans),
          ('invite', Icons.people_outline, appLocalizations.invite),
        ])
          PopupMenuItem<String>(
            value: value,
            child: Row(
              children: [
                Icon(icon),
                const SizedBox(width: 8),
                Expanded(child: Text(label)),
              ],
            ),
          ),
        PopupMenuItem<String>(
          value: 'discover',
          child: Row(
            children: [
              const Icon(Icons.explore_outlined),
              const SizedBox(width: 8),
              Expanded(child: Text(appLocalizations.discoveryTitle)),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'theme',
          child: Row(
            children: [
              const Icon(Icons.brightness_6),
              const SizedBox(width: 8),
              Text(appLocalizations.switchTheme),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem<String>(
          value: 'logout',
          child: Row(
            children: [
              Icon(Icons.logout, color: Theme.of(context).colorScheme.error),
              const SizedBox(width: 8),
              Text(
                appLocalizations.logout,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ),
        ),
      ],
      child: child ?? const Icon(Icons.person),
    );
  }

  void _showThemeDialog(BuildContext context) {
    showDialog(context: context, builder: (context) => const ThemeDialog());
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(context: context, builder: (context) => const LogoutDialog());
  }
}
