import 'package:flutter/material.dart';

import '../../models/beyblade.dart';

class BeyColorOption {
  final String label;
  final String hex;
  final Color color;

  const BeyColorOption({
    required this.label,
    required this.hex,
    required this.color,
  });
}

class AppTheme {
  const AppTheme._();

  static const String appLogoAsset = 'assets/icons/app_icon.png';

  static const Color background = Color(0xFF0B0E14);
  static const Color surface = Color(0xFF151B26);
  static const Color surfaceElevated = Color(0xFF1C2433);
  static const Color borderSubtle = Color(0xFF263042);

  static const Color electricBlue = Color(0xFF00D2FF);
  static const Color neonOrange = Color(0xFFFF5E1A);
  static const Color emeraldGreen = Color(0xFF10B981);
  static const Color cyberPurple = Color(0xFFD946EF);
  static const Color goldAccent = Color(0xFFF59E0B);

  static const Color textPrimary = Color(0xFFF3F6FA);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  static const List<BeyColorOption> beybladeColorPalette = <BeyColorOption>[
    BeyColorOption(
      label: 'Azul fuerte',
      hex: '#1565C0',
      color: Color(0xFF1565C0),
    ),
    BeyColorOption(
      label: 'Azul claro',
      hex: '#29B6F6',
      color: Color(0xFF29B6F6),
    ),
    BeyColorOption(
      label: 'Verde claro',
      hex: '#66BB6A',
      color: Color(0xFF66BB6A),
    ),
    BeyColorOption(
      label: 'Verde oscuro',
      hex: '#1B5E20',
      color: Color(0xFF1B5E20),
    ),
    BeyColorOption(
      label: 'Amarillo',
      hex: '#FDD835',
      color: Color(0xFFFDD835),
    ),
    BeyColorOption(
      label: 'Morado',
      hex: '#8E24AA',
      color: Color(0xFF8E24AA),
    ),
    BeyColorOption(
      label: 'Rojo',
      hex: '#E53935',
      color: Color(0xFFE53935),
    ),
    BeyColorOption(
      label: 'Gris oscuro',
      hex: '#424242',
      color: Color(0xFF424242),
    ),
    BeyColorOption(
      label: 'Café',
      hex: '#6D4C41',
      color: Color(0xFF6D4C41),
    ),
  ];

  static Color parseColorHex(String? hexString, {Color? fallback}) {
    if (hexString != null && hexString.trim().isNotEmpty) {
      final cleaned = hexString.trim().toUpperCase().replaceAll('#', '');
      if (cleaned.length == 6) {
        final parsed = int.tryParse('FF$cleaned', radix: 16);
        if (parsed != null) return Color(parsed);
      } else if (cleaned.length == 8) {
        final parsed = int.tryParse(cleaned, radix: 16);
        if (parsed != null) return Color(parsed);
      }
    }
    return fallback ?? const Color(0xFF1565C0);
  }

  static Color accentForBeyblade(Beyblade beyblade) {
    return parseColorHex(
      beyblade.colorHex,
      fallback: colorForType(beyblade.type),
    );
  }

  static Color colorForType(BeybladeType type) {
    switch (type) {
      case BeybladeType.attack:
        return neonOrange;
      case BeybladeType.defense:
        return electricBlue;
      case BeybladeType.stamina:
        return emeraldGreen;
      case BeybladeType.balance:
        return cyberPurple;
    }
  }

  static Color colorForLine(BeybladeLine line) {
    switch (line) {
      case BeybladeLine.bx:
        return electricBlue;
      case BeybladeLine.ux:
        return neonOrange;
      case BeybladeLine.cx:
        return cyberPurple;
    }
  }

  static String assetForType(BeybladeType type) => type.assetPath;

  static IconData iconForType(BeybladeType type) {
    switch (type) {
      case BeybladeType.attack:
        return Icons.bolt_rounded;
      case BeybladeType.defense:
        return Icons.shield_rounded;
      case BeybladeType.stamina:
        return Icons.hourglass_top_rounded;
      case BeybladeType.balance:
        return Icons.auto_awesome_mosaic_rounded;
    }
  }

  static Widget buildTypeIcon(
    BeybladeType type, {
    double size = 20,
    Color? color,
  }) {
    final effectiveColor = color ?? colorForType(type);
    return Image.asset(
      type.assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      color: effectiveColor,
      colorBlendMode: BlendMode.srcIn,
      errorBuilder: (_, _, _) => Icon(
        iconForType(type),
        size: size,
        color: effectiveColor,
      ),
    );
  }

  static ThemeData get darkTheme {
    const colorScheme = ColorScheme.dark(
      brightness: Brightness.dark,
      primary: electricBlue,
      onPrimary: Color(0xFF04131A),
      secondary: neonOrange,
      onSecondary: Color(0xFF1F0900),
      tertiary: cyberPurple,
      surface: surface,
      onSurface: textPrimary,
      error: Color(0xFFEF4444),
      onError: Colors.white,
      outline: borderSubtle,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: borderSubtle, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        hintStyle: const TextStyle(color: textMuted, fontSize: 14),
        labelStyle: const TextStyle(color: textSecondary, fontSize: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderSubtle, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: electricBlue, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: electricBlue.withValues(alpha: 0.16),
        disabledColor: surface,
        side: const BorderSide(color: borderSubtle, width: 1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        labelStyle: const TextStyle(
          color: textSecondary,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: const TextStyle(
          color: textPrimary,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: neonOrange,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: electricBlue.withValues(alpha: 0.16),
        surfaceTintColor: Colors.transparent,
        height: 70,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            color: isSelected ? electricBlue : textSecondary,
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: isSelected ? electricBlue : textSecondary,
            size: 24,
          );
        }),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: borderSubtle,
        thickness: 1,
      ),
    );
  }
}
