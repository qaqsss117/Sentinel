import 'package:flutter/material.dart';
import '../../features/connection/widgets/style.dart';

class MobileNavigationBar extends StatelessWidget {
  const MobileNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.strings;
    final items = [
      (t.vpnHome, Glyph.tabHome),
      (t.vpnNodes, Glyph.tabGlobe),
      (t.vpnDetails, Glyph.tabDetails),
      (t.xboardPurchaseSubscription, Glyph.star),
      (t.vpnSettings, Glyph.tabSettings),
    ];
    // Invite and other service routes belong to Privacy & Settings.
    final activeIndex = selectedIndex < items.length ? selectedIndex : -1;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.sidebar,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              for (final (index, (label, glyph)) in items.indexed)
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    decoration: p.box(
                      20,
                      fill: activeIndex == index ? p.tint : Colors.transparent,
                    ),
                    child: Touch(
                      onTap: () => onDestinationSelected(index),
                      selected: activeIndex == index,
                      radius: 20,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 64),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            glyph.icon(
                              20,
                              activeIndex == index ? p.accent : p.muted,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              label,
                              style: p.type(
                                10,
                                color: activeIndex == index
                                    ? p.accent
                                    : p.muted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
