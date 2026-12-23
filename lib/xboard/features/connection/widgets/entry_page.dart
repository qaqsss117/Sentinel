import 'dart:math' as math;

import 'package:fl_clash/common/constant.dart';
import 'package:flutter/material.dart';
import 'style.dart';

/// Frame of the screens shown before the main interface: startup, legal
/// consent and sign-in. The rail and header match the main window, so entering
/// the app only replaces the content.
class EntryPage extends StatelessWidget {
  const EntryPage({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.actions = const [],
  });
  final String? title, subtitle;
  final List<Widget> actions;
  final Widget child;

  static bool hasRail(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 760;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final rail = hasRail(context);
    final compact = MediaQuery.sizeOf(context).height < 720;
    final inset = rail ? (context.narrowDesktop ? 18.0 : 28.0) : 20.0;
    return Material(
      color: p.base,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (rail) const _EntryRail(key: ValueKey('login-brand')),
          Expanded(
            // The key keeps the form alive when the rail appears or disappears.
            key: const ValueKey('entry-content'),
            child: Scaffold(
              backgroundColor: p.base,
              appBar: title == null
                  ? null
                  : AppBar(
                      backgroundColor: p.base,
                      toolbarHeight: rail ? (compact ? 66 : 90) : 64,
                      titleSpacing: Navigator.canPop(context) ? 0 : inset,
                      title: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title!,
                            style: p.type(rail ? 20 : 18, bold: true),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 3),
                            Text(
                              subtitle!,
                              style: p.type(rail ? 12 : 11, color: p.muted),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                      actions: [
                        ...actions,
                        SizedBox(width: rail ? inset : 16),
                      ],
                    ),
              body: SafeArea(top: title == null, child: child),
            ),
          ),
        ],
      ),
    );
  }
}

/// Centers [child] in the space below the header and scrolls once it no
/// longer fits.
class EntryBody extends StatelessWidget {
  const EntryBody({super.key, required this.maxWidth, required this.child});
  final double maxWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final rail = EntryPage.hasRail(context);
    final inset = rail ? (context.narrowDesktop ? 18.0 : 28.0) : 16.0;
    final bottom = rail ? 22.0 : 16.0;
    return LayoutBuilder(
      builder: (_, viewport) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(inset, 0, inset, bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: math.max(0, viewport.maxHeight - bottom),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _EntryRail extends StatelessWidget {
  const _EntryRail({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: context.railWidth,
      decoration: BoxDecoration(
        color: p.sidebar,
        border: Border(right: BorderSide(color: p.border)),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: context.narrowDesktop ? 12 : 16,
        vertical: MediaQuery.sizeOf(context).height < 720 ? 14 : 22,
      ),
      alignment: Alignment.topLeft,
      child: Row(
        children: [
          const BrandMark(),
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
      ),
    );
  }
}

/// The connect button artwork with the brand shield in place of the power icon.
class BrandRing extends StatelessWidget {
  const BrandRing({super.key, required this.size, this.loading = false});
  final double size;
  final bool loading;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Stack(
      alignment: Alignment.center,
      children: [
        if (loading)
          Positioned.fill(
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: context.palette.accent,
              backgroundColor: context.palette.border,
            ),
          )
        else
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: VpnPalette.green, width: 2),
              ),
            ),
          ),
        Container(
          width: size * .857,
          height: size * .857,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [Color(0xff00f2a8), Color(0xff00c08a)],
            ),
          ),
          child: Glyph.shield.icon(size * .32),
        ),
      ],
    ),
  );
}

/// Shown from launch until the saved session has been checked.
class StartupView extends StatelessWidget {
  const StartupView({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return EntryPage(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BrandRing(size: 140, loading: true),
              const SizedBox(height: 18),
              Text(
                appName,
                style: p.type(18, bold: true),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Semantics(
                liveRegion: true,
                child: Text(
                  context.strings.loading,
                  style: p.type(12, color: p.secondary),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
