import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../features/connection/widgets/style.dart';
import '../features/connection/widgets/service_page_theme.dart';
import '../widgets/navigation/desktop_navigation_rail.dart';
import '../widgets/navigation/mobile_navigation_bar.dart';

class AdaptiveShellLayout extends StatelessWidget {
  const AdaptiveShellLayout({super.key, required this.child});
  final StatefulNavigationShell child;

  @override
  Widget build(BuildContext context) {
    final desktop = context.desktop;
    void select(int index) => child.goBranch(index);
    return PopScope(
      canPop: desktop || child.currentIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && !desktop) child.goBranch(0);
      },
      child: desktop
          ? Row(
              children: [
                Material(
                  color: context.palette.sidebar,
                  child: DesktopNavigationRail(
                    selectedIndex: child.currentIndex,
                    onDestinationSelected: select,
                    extended: context.wide,
                  ),
                ),
                Expanded(child: ServicePageTheme(child: child)),
              ],
            )
          : Scaffold(
              body: ServicePageTheme(child: child),
              bottomNavigationBar: MobileNavigationBar(
                selectedIndex: child.currentIndex,
                onDestinationSelected: select,
              ),
            ),
    );
  }
}
