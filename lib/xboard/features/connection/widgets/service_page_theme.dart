import 'package:flutter/material.dart';
import 'style.dart';

/// Single source of truth for the green dashboard visual language.
///
/// [ServicePageTheme.data] builds the root theme; the [ServicePageTheme] widget
/// applies the same palette to pages and dialogs launched from any context.
class ServicePageTheme extends StatelessWidget {
  const ServicePageTheme({super.key, required this.child});

  final Widget child;

  static ThemeData data({
    required Brightness brightness,
    ColorScheme? colorScheme,
    String? fontFamily,
    bool pureBlack = false,
    PageTransitionsTheme? pageTransitionsTheme,
  }) {
    final dark = brightness == Brightness.dark;
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      colorScheme:
          colorScheme ??
          ColorScheme.fromSeed(
            seedColor: const VpnPalette(false, false).accent,
            brightness: brightness,
          ),
      pageTransitionsTheme: pageTransitionsTheme,
    );
    return _merge(base, VpnPalette(dark, dark && pureBlack));
  }

  @override
  Widget build(BuildContext context) => Theme(
        data: _merge(Theme.of(context), context.palette),
        child: child,
      );

  static ThemeData _merge(ThemeData original, VpnPalette p) {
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
      surface: p.black ? Colors.black : p.card,
      surfaceTint: Colors.transparent,
      tertiary: p.accent,
      tertiaryContainer: p.tint,
      onTertiaryContainer: p.text,
      surfaceContainerLowest: p.black ? Colors.black : p.base,
      surfaceContainerLow: p.black ? const Color(0xFF111111) : p.card,
      surfaceContainer: p.black ? const Color(0xFF181818) : p.card,
      surfaceContainerHigh: p.black ? const Color(0xFF222222) : p.subtle,
      surfaceContainerHighest: p.black ? const Color(0xFF2C2C2C) : p.button,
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
    return original.copyWith(
      colorScheme: scheme,
      primaryColor: p.accent,
      textTheme: original.textTheme
          .apply(bodyColor: p.text, displayColor: p.text)
          .copyWith(
            headlineMedium: type(20, bold: true),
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
        titleTextStyle: type(18, bold: true),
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
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: type(15, bold: true),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(48, 48),
          elevation: 0,
          shape: rounded,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: rounded,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: rounded,
      ),
    );
  }
}
