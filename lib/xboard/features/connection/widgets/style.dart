import 'package:fl_clash/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

extension ConnectionDesign on BuildContext {
  AppLocalizations get strings => AppLocalizations.of(this);
  bool get desktop => switch (Theme.of(this).platform) {
    TargetPlatform.windows ||
    TargetPlatform.macOS ||
    TargetPlatform.linux => MediaQuery.sizeOf(this).width >= 700,
    _ => false,
  };
  bool get wide => desktop && MediaQuery.sizeOf(this).width >= 780;
  bool get compactDesktop => desktop && MediaQuery.sizeOf(this).height < 720;
  bool get narrowDesktop => desktop && MediaQuery.sizeOf(this).width < 1050;

  double get railWidth =>
      (MediaQuery.sizeOf(this).width * .21).clamp(174.0, 249.0);
  VpnPalette get palette => VpnPalette(
    Theme.of(this).brightness == Brightness.dark,
    Theme.of(this).colorScheme.surface == Colors.black ||
        Theme.of(this).scaffoldBackgroundColor == Colors.black,
  );
}

class VpnPalette {
  const VpnPalette(this.dark, this.black);
  final bool dark, black;
  static const green = Color(0xff00e39a);
  static const warning = Color(0xffffb020);
  static const red = Color(0xffff5f6d);
  Color get base =>
      black ? Colors.black : Color(dark ? 0xff0a0c10 : 0xfff5f9f7);
  Color get sidebar => Color(dark ? 0xff0b0f14 : 0xffffffff);
  Color get card => Color(dark ? 0xff12171f : 0xffffffff);
  Color get subtle => Color(dark ? 0xff18202b : 0xffeff4f2);
  Color get button => Color(dark ? 0xff12171f : 0xffe8eef2);
  Color get text => Color(dark ? 0xffe9f0f7 : 0xff0d1b14);
  Color get secondary => Color(dark ? 0xff94a4b8 : 0xff3d5a4e);
  Color get muted => Color(dark ? 0xff5f6e80 : 0xff7a9a8a);
  Color get border => Color(dark ? 0xff1f2836 : 0xffe0ebe5);
  Color get tint => Color(dark ? 0xff0e2a23 : 0xffd6f5eb);
  Color get soft => Color(dark ? 0xff123b30 : 0xffa6e7d3);
  Color get accent => dark ? green : const Color(0xff00a873);
  Color get onAccent => Color(dark ? 0xff052a1f : 0xffffffff);
  Color get warn => dark ? warning : const Color(0xffcc8800);
  Color get warnSurface => Color(dark ? 0xff2b2113 : 0xfffff8ee);
  Color ping(int? ms) => switch (ms) {
    null || 0 => muted,
    < 0 => red,
    <= 50 => accent,
    > 120 => warn,
    _ => secondary,
  };

  TextStyle type(
    double size, {
    Color? color,
    bool bold = false,
    bool mono = false,
  }) => TextStyle(
    color: color ?? text,
    fontSize: size,
    height: 1.36,
    letterSpacing: 0,
    fontFamily: mono ? 'JetBrainsMono' : null,
    fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
  );
  BoxDecoration box(
    double radius, {
    Color? fill,
    Color? line,
    bool shadow = false,
  }) => BoxDecoration(
    color: fill ?? card,
    borderRadius: BorderRadius.circular(radius),
    border: line == null ? null : Border.all(color: line),
    boxShadow: shadow && !dark
        ? const [
            BoxShadow(
              color: Color(0x140d1b14),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ]
        : null,
  );
}

/// The same Pixso paths are tinted by state, including the active tab.
enum Glyph {
  shield('c2d96c1d'),
  power('c86451ee'),
  globe('0705bf91'),
  activity('983592f5'),
  settings('26828532'),
  pin('7d6b7702'),
  bell('ccdb81a0'),
  largePower('18f872b6'),
  down('63109735'),
  up('b165ffb3'),
  timer('750219fe'),
  next('c629116c'),
  history('1d857407'),
  clock('d4e6a350'),
  star('ba2d18c9'),
  search('47646240'),
  sort('544e428f'),
  zap('e806ea90'),
  refresh('170317fd'),
  alert('eeef53eb'),
  download('4caa105b'),
  logout('d5ec6bfc'),
  mobilePower('d8954a73'),
  mobileShield('a800c9d2'),
  tabHome('83479291'),
  tabGlobe('708b2247'),
  tabDetails('cc7d0db6'),
  tabSettings('d3a46a93'),
  smallTimer('7fd235c3'),
  smallDown('a4226069'),
  smallActivity('a9c329e8'),
  smallStar('4f4ae113'),
  tileStar('293f8bb6'),
  tilePin('8d5cd558'),
  tileActivity('b4e6aecb'),
  smallNext('a249a024'),
  smallSort('c9589558'),
  mobileDown('f72b6461'),
  mobileUp('414b1c94'),
  statTimer('48255450'),
  statActivity('57a0840f'),
  accountNext('20f87cde');

  const Glyph(this.asset);
  final String asset;
  Glyph _variant(double size) => switch ((this, size)) {
    (Glyph.down, 13) => smallDown,
    (Glyph.down, 14) => mobileDown,
    (Glyph.up, 14) => mobileUp,
    (Glyph.timer, 13) => smallTimer,
    (Glyph.timer, 15) => statTimer,
    (Glyph.activity, 12) => tileActivity,
    (Glyph.activity, 13) => smallActivity,
    (Glyph.activity, 15) => statActivity,
    (Glyph.star, 14) => smallStar,
    (Glyph.star, 15) => tileStar,
    (Glyph.pin, 12) => tilePin,
    (Glyph.next, 12) => smallNext,
    (Glyph.next, 16) => accountNext,
    (Glyph.sort, 14) => smallSort,
    _ => this,
  };
  Widget icon(double size, [Color? color]) => SvgPicture.asset(
    'assets/images/pixso/img-${_variant(size).asset}.svg',
    width: size,
    height: size,
    excludeFromSemantics: true,
    colorFilter: color == null
        ? null
        : ColorFilter.mode(color, BlendMode.srcIn),
  );
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius,
    this.line = false,
    this.fill,
    this.minHeight = 0,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double? radius;
  final double minHeight;
  final bool line;
  final Color? fill;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: minHeight),
      // Foreground stroke preserves the inset defined by the artboard.
      foregroundDecoration: p.dark && (line || context.desktop)
          ? p.box(
              radius ?? (context.desktop ? 18 : 20),
              fill: Colors.transparent,
              line: p.border,
            )
          : null,
      decoration: p.box(
        radius ?? (context.desktop ? 18 : 20),
        shadow: fill == null,
        fill: fill,
      ),
      padding: padding,
      child: child,
    );
  }
}

class Touch extends StatelessWidget {
  const Touch({
    super.key,
    required this.child,
    required this.onTap,
    this.radius = 12,
    this.hint,
    this.selected,
  });
  final Widget child;
  final VoidCallback? onTap;
  final double radius;
  final String? hint;
  final bool? selected;
  @override
  Widget build(BuildContext context) {
    final action = Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(radius),
          overlayColor: WidgetStatePropertyAll(
            context.palette.accent.withValues(alpha: .10),
          ),
          child: child,
        ),
      ),
    );
    return hint == null ? action : Tooltip(message: hint!, child: action);
  }
}

class PanelTitle extends StatelessWidget {
  const PanelTitle(this.title, {super.key, this.trailing, this.note});
  final String title;
  final Widget? trailing;
  final String? note;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          flex: note == null ? 2 : 3,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                flex: 2,
                child: Text(
                  title,
                  style: p.type(13, bold: true),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (note != null) ...[
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    note!,
                    style: p.type(11, color: p.muted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null)
          Flexible(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.only(left: 6),
              child: trailing!,
            ),
          ),
      ],
    );
  }
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key});
  @override
  Widget build(BuildContext context) => Container(
    height: 34,
    width: 34,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(10),
      gradient: const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0xff00f0a8), Color(0xff00b383)],
      ),
    ),
    child: context.desktop
        ? Glyph.shield.icon(18)
        : Glyph.mobileShield.icon(16),
  );
}

/// Constrains a service page to the dashboard content width using the pane
/// width rather than the display size.
class SentinelPage extends StatelessWidget {
  const SentinelPage({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
  });
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1200),
      child: Padding(padding: padding, child: child),
    ),
  );
}

class SentinelPageHeading extends StatelessWidget {
  const SentinelPageHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: p.type(20, bold: true)),
                if (subtitle != null) ...[
                  const SizedBox(height: 6),
                  Text(subtitle!, style: p.type(13, color: p.secondary)),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class ActionChipButton extends StatelessWidget {
  const ActionChipButton(
    this.text,
    this.glyph,
    this.onTap, {
    super.key,
    this.active = false,
    this.small = false,
  });
  final String text;
  final Glyph glyph;
  final VoidCallback onTap;
  final bool active, small;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = active ? p.accent : p.secondary;
    final desktop = context.desktop;
    return DecoratedBox(
      decoration: p.box(
        desktop ? 12 : 24,
        fill: active ? p.tint : p.button,
        line: desktop && p.dark
            ? (active ? p.accent.withValues(alpha: .25) : p.border)
            : null,
      ),
      child: Touch(
        onTap: onTap,
        hint: text,
        radius: desktop ? 12 : 24,
        child: Container(
          height: desktop
              ? 44
              : small
              ? 32
              : 36,
          padding: EdgeInsets.symmetric(horizontal: desktop ? 20 : 13),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              glyph.icon(desktop ? 15 : 14, color),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: p.type(12, color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
