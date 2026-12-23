import 'package:fl_clash/theme/sentinel_theme.dart';
import 'package:flutter/material.dart';
import 'style.dart';

/// Unifies the screens launched from the connection and settings pages.
class ServicePageTheme extends StatelessWidget {
  const ServicePageTheme({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final original = Theme.of(context);
    final p = context.palette;
    final body = original.textTheme.bodyMedium;
    TextStyle type(double size, {Color? color, bool bold = false}) => p
        .type(size, color: color, bold: bold)
        .copyWith(
          fontFamily: body?.fontFamily,
          fontFamilyFallback: body?.fontFamilyFallback,
        );
    final scheme = original.colorScheme.copyWith(
      primary: p.accent,
      onPrimary: p.onAccent,
      primaryContainer: p.tint,
      onPrimaryContainer: p.text,
      secondary: p.accent,
      onSecondary: p.onAccent,
      secondaryContainer: p.tint,
      onSecondaryContainer: p.text,
      surface: p.card,
      surfaceTint: Colors.transparent,
      tertiary: p.accent,
      tertiaryContainer: p.tint,
      onTertiaryContainer: p.text,
      surfaceContainerLowest: p.base,
      surfaceContainerLow: p.card,
      surfaceContainer: p.card,
      surfaceContainerHigh: p.subtle,
      surfaceContainerHighest: p.button,
      onSurface: p.text,
      onSurfaceVariant: p.secondary,
      outline: p.border,
      outlineVariant: p.border,
    );
    final input = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: p.border),
    );
    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: p.dark ? BorderSide(color: p.border) : BorderSide.none,
    );
    final extensions = [
      for (final extension in original.extensions.values)
        if (extension is! SentinelColors) extension,
      SentinelColors(
        backgroundTop: p.base,
        backgroundBottom: p.base,
        glow: p.accent,
        success: p.accent,
        warning: p.warn,
      ),
    ];

    return Theme(
      data: original.copyWith(
        colorScheme: scheme,
        primaryColor: p.accent,
        textTheme: original.textTheme
            .apply(bodyColor: p.text, displayColor: p.text)
            .copyWith(
              headlineMedium: type(context.desktop ? 20 : 18, bold: true),
              titleLarge: type(16, bold: true),
              titleMedium: type(14, bold: true),
              bodyMedium: type(13),
              bodySmall: type(12, color: p.secondary),
            ),
        scaffoldBackgroundColor: p.base,
        canvasColor: p.base,
        cardColor: p.card,
        appBarTheme: original.appBarTheme.copyWith(
          backgroundColor: p.base,
          foregroundColor: p.text,
          titleTextStyle: type(context.desktop ? 20 : 18, bold: true),
          iconTheme: IconThemeData(color: p.secondary, size: 20),
          surfaceTintColor: p.base,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        cardTheme: original.cardTheme.copyWith(
          color: p.card,
          shape: rounded,
          elevation: p.dark ? 0 : 2,
          shadowColor: const Color(0x260d1b14),
          surfaceTintColor: Colors.transparent,
        ),
        dialogTheme: original.dialogTheme.copyWith(
          backgroundColor: p.card,
          shape: rounded,
          titleTextStyle: type(18, bold: true),
          contentTextStyle: type(14, color: p.secondary),
          surfaceTintColor: Colors.transparent,
        ),
        bottomSheetTheme: original.bottomSheetTheme.copyWith(
          backgroundColor: p.card,
          modalBackgroundColor: p.card,
          dragHandleColor: p.muted,
        ),
        popupMenuTheme: original.popupMenuTheme.copyWith(color: p.card),
        progressIndicatorTheme: original.progressIndicatorTheme.copyWith(
          color: p.accent,
          linearTrackColor: p.subtle,
        ),
        inputDecorationTheme: original.inputDecorationTheme.copyWith(
          fillColor: p.subtle,
          border: input,
          enabledBorder: input,
          focusedBorder: input.copyWith(
            borderSide: BorderSide(color: p.accent),
          ),
          labelStyle: type(13, color: p.secondary),
          hintStyle: type(13, color: p.muted),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
        textSelectionTheme: TextSelectionThemeData(
          cursorColor: p.accent,
          selectionColor: p.accent.withValues(alpha: .26),
          selectionHandleColor: p.accent,
        ),
        chipTheme: original.chipTheme.copyWith(
          selectedColor: p.tint,
          checkmarkColor: p.accent,
          backgroundColor: p.subtle,
          side: BorderSide(color: p.border),
        ),
        dividerTheme: original.dividerTheme.copyWith(color: p.border),
        extensions: extensions,
      ),
      child: child,
    );
  }
}
