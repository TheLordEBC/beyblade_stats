import 'package:flutter/material.dart';

import '../../models/beyblade.dart';
import '../theme/app_theme.dart';

class TypeIcon extends StatelessWidget {
  final BeybladeType type;
  final double size;

  const TypeIcon({
    super.key,
    required this.type,
    this.size = 24,
  });

  static String assetPathFor(BeybladeType type) {
    switch (type) {
      case BeybladeType.attack:
        return 'assets/icons/attack.png';
      case BeybladeType.defense:
        return 'assets/icons/defense.png';
      case BeybladeType.stamina:
        return 'assets/icons/stamina.png';
      case BeybladeType.balance:
        return 'assets/icons/balance.png';
    }
  }

  @override
  Widget build(BuildContext context) {
    final path = assetPathFor(type);
    final devicePixelRatio = MediaQuery.maybeDevicePixelRatioOf(context) ?? 2.0;
    final targetCacheSize = (size * devicePixelRatio).round().clamp(32, 256);

    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        path,
        width: size,
        height: size,
        cacheWidth: targetCacheSize,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        errorBuilder: (context, error, stackTrace) {
          debugPrint('Error cargando asset "$path": $error');
          return Icon(
            AppTheme.iconForType(type),
            size: size,
            color: AppTheme.colorForType(type),
          );
        },
      ),
    );
  }
}
