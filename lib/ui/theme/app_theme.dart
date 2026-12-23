import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/beyblade.dart';
import '../widgets/type_icon.dart';

class UpperCaseTextFormatter extends TextInputFormatter {
  const UpperCaseTextFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return TextEditingValue(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
      composing: TextRange.empty,
    );
  }
}

class RatchetFormatter extends TextInputFormatter {
  const RatchetFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.length > 3) {
      digitsOnly = digitsOnly.substring(0, 3);
    }

    if (digitsOnly.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    // Si el usuario acaba de borrar el guion en "X-" (oldValue era "X-" y newValue es "X"),
    // vaciamos el primer dígito para que no se trabe al borrar.
    if (oldValue.text.endsWith('-') &&
        newValue.text.length == oldValue.text.length - 1 &&
        !newValue.text.contains('-') &&
        digitsOnly.length == 1) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final String formatted;
    if (digitsOnly.length == 1) {
      formatted = '$digitsOnly-';
    } else {
      formatted = '${digitsOnly.substring(0, 1)}-${digitsOnly.substring(1)}';
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
      composing: TextRange.empty,
    );
  }
}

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

  // Colores oficiales por Tipo de Beyblade
  static const Color attackTypeBlue = Color(0xFF1E88E5);
  static const Color defenseTypeGreen = Color(0xFF43A047);
  static const Color staminaTypeYellow = Color(0xFFFDD835);
  static const Color balanceTypeRed = Color(0xFFE53935);

  static const Color textPrimary = Color(0xFFF3F6FA);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  static const List<BeyColorOption> beybladeColorPalette = <BeyColorOption>[
    // Colores clásicos originales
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
      hex: '#EAB308',
      color: Color(0xFFEAB308),
    ),
    BeyColorOption(
      label: 'Morado clásico',
      hex: '#8E24AA',
      color: Color(0xFF8E24AA),
    ),
    BeyColorOption(
      label: 'Rojo clásico',
      hex: '#E53935',
      color: Color(0xFFE53935),
    ),
    BeyColorOption(
      label: 'Gris oscuro',
      hex: '#424242',
      color: Color(0xFF424242),
    ),
    BeyColorOption(
      label: 'Café / Marrón',
      hex: '#6D4C41',
      color: Color(0xFF6D4C41),
    ),
    // Colores brillantes de alto contraste
    BeyColorOption(
      label: 'Rojo Neón',
      hex: '#FF1744',
      color: Color(0xFFFF1744),
    ),
    BeyColorOption(
      label: 'Naranja Eléctrico',
      hex: '#FF6D00',
      color: Color(0xFFFF6D00),
    ),
    BeyColorOption(
      label: 'Verde Esmeralda Brillante',
      hex: '#00E676',
      color: Color(0xFF00E676),
    ),
    BeyColorOption(
      label: 'Cian Eléctrico',
      hex: '#00E5FF',
      color: Color(0xFF00E5FF),
    ),
    BeyColorOption(
      label: 'Azul Rey Brillante',
      hex: '#2979FF',
      color: Color(0xFF2979FF),
    ),
    BeyColorOption(
      label: 'Púrpura Neón',
      hex: '#D500F9',
      color: Color(0xFFD500F9),
    ),
    BeyColorOption(
      label: 'Rosa Fucsia',
      hex: '#FF4081',
      color: Color(0xFFFF4081),
    ),
    BeyColorOption(
      label: 'Blanco Hielo',
      hex: '#F5F5F5',
      color: Color(0xFFF5F5F5),
    ),
    BeyColorOption(
      label: 'Azul Verdoso',
      hex: '#0D9488',
      color: Color(0xFF0D9488),
    ),
    BeyColorOption(
      label: 'Violeta Real',
      hex: '#6D28D9',
      color: Color(0xFF6D28D9),
    ),
    BeyColorOption(
      label: 'Rojo Carmesí',
      hex: '#BE123C',
      color: Color(0xFFBE123C),
    ),
    BeyColorOption(
      label: 'Amarillo Verdoso',
      hex: '#84CC16',
      color: Color(0xFF84CC16),
    ),
    BeyColorOption(
      label: 'Ámbar Oscuro',
      hex: '#B45309',
      color: Color(0xFFB45309),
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
    return fallback ?? const Color(0xFF2979FF);
  }

  /// Devuelve color de texto/ícono oscuro o blanco automáticamente según la
  /// luminancia del color de fondo para garantizar legibilidad en tonos claros
  /// como Amarillo (#EAB308), Blanco Hielo (#F5F5F5) o Cian (#00E5FF).
  static Color foregroundForColor(Color backgroundColor) {
    return backgroundColor.computeLuminance() > 0.45
        ? const Color(0xFF0B0E14)
        : Colors.white;
  }

  static Color foregroundForHex(String? hexString) {
    return foregroundForColor(parseColorHex(hexString));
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
        return attackTypeBlue;
      case BeybladeType.defense:
        return defenseTypeGreen;
      case BeybladeType.stamina:
        return staminaTypeYellow;
      case BeybladeType.balance:
        return balanceTypeRed;
    }
  }

  static Color colorForLine(BeybladeLine line) {
    switch (line) {
      case BeybladeLine.bx:
        return attackTypeBlue;
      case BeybladeLine.ux:
        return neonOrange;
      case BeybladeLine.cx:
        return cyberPurple;
    }
  }

  static String assetForType(BeybladeType type) => TypeIcon.assetPathFor(type);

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
    double size = 24,
    Color? color,
  }) {
    return TypeIcon(
      type: type,
      size: size,
    );
  }

  static Widget buildSpinBadge(
    SpinDirection spinDirection, {
    bool showFullLabel = false,
  }) {
    final isRight = spinDirection == SpinDirection.right;
    final badgeColor = isRight ? electricBlue : cyberPurple;
    final iconData =
        isRight ? Icons.rotate_right_rounded : Icons.rotate_left_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: badgeColor.withValues(alpha: 0.55),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            iconData,
            size: 11,
            color: badgeColor,
          ),
          const SizedBox(width: 2),
          Text(
            showFullLabel
                ? spinDirection.displayName.toUpperCase()
                : spinDirection.shortCode,
            style: TextStyle(
              color: badgeColor,
              fontSize: 9.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.4,
            ),
          ),
        ],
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
