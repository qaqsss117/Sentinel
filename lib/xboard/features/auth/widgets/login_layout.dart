import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/xboard/features/connection/widgets/entry_page.dart';
import 'package:fl_clash/xboard/features/connection/widgets/style.dart';
import 'package:flutter/material.dart';

/// Arranges the brand card and the form like the cards of the main dashboard.
///
/// [child] changes parents between breakpoints, so it needs a [GlobalKey] to
/// keep focus, validation and editing state.
class LoginLayout extends StatelessWidget {
  const LoginLayout({super.key, required this.website, required this.child})
    : assert(child is Form);

  final String website;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final rail = EntryPage.hasRail(context);
    return LayoutBuilder(
      builder: (context, viewport) {
        final beside = rail && viewport.maxWidth >= 800;
        final compact = MediaQuery.sizeOf(context).height < 720;
        final form = Panel(
          padding: EdgeInsets.all(rail ? 24 : 20),
          child: child,
        );
        return EntryBody(
          maxWidth: beside ? 900 : 420,
          child: beside
              ? IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _BrandCard(
                          website: website,
                          ring: compact ? 108 : 140,
                        ),
                      ),
                      SizedBox(width: compact ? 12 : 18),
                      SizedBox(width: 420, child: form),
                    ],
                  ),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!rail) ...[
                      _BrandCard(
                        key: const ValueKey('login-brand'),
                        website: website,
                        ring: 80,
                      ),
                      const SizedBox(height: 14),
                    ],
                    form,
                  ],
                ),
        );
      },
    );
  }
}

/// Uses the colors of the connect card, which stays dark in both themes.
class _BrandCard extends StatelessWidget {
  const _BrandCard({super.key, required this.website, required this.ring});

  final String website;
  final double ring;

  @override
  Widget build(BuildContext context) {
    const p = VpnPalette(true, false);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(context.desktop ? 18 : 24),
        gradient: const LinearGradient(
          begin: Alignment(.2, -1),
          end: Alignment(-.2, 1),
          colors: [Color(0xff0f2a24), Color(0xff10161f)],
        ),
        border: Border.all(color: p.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          BrandRing(size: ring),
          const SizedBox(height: 14),
          Text(
            appName,
            style: p.type(18, bold: true),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            context.strings.xboardConnectGlobalQualityNodes,
            style: p.type(12, color: p.secondary),
            textAlign: TextAlign.center,
          ),
          if (website.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              website,
              style: p.type(11, color: p.muted),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}
