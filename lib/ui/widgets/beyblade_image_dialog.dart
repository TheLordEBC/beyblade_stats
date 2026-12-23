import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/beyblade.dart';
import '../theme/app_theme.dart';

Future<void> showBeybladeImageDialog(
  BuildContext context,
  Beyblade beyblade,
) async {
  HapticFeedback.selectionClick();
  final beyAccent = AppTheme.accentForBeyblade(beyblade);
  final path = beyblade.imagePath;
  final hasValidPhoto =
      path != null && path.trim().isNotEmpty && File(path).existsSync();

  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black.withValues(alpha: 0.88),
    builder: (dialogContext) {
      final size = MediaQuery.sizeOf(dialogContext);
      final maxDim = (size.shortestSide * 0.86).clamp(240.0, 480.0);

      return Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.of(dialogContext).pop(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Align(
                alignment: Alignment.centerRight,
                child: Material(
                  color: AppTheme.surface.withValues(alpha: 0.85),
                  shape: const CircleBorder(),
                  child: IconButton(
                    tooltip: 'Cerrar',
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppTheme.textPrimary,
                      size: 22,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () {},
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: maxDim,
                    maxHeight: maxDim,
                  ),
                  child: InteractiveViewer(
                    minScale: 0.9,
                    maxScale: 3.5,
                    child: hasValidPhoto
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: Image.file(
                              File(path),
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => _FallbackLargeIcon(
                                beyblade: beyblade,
                                accentColor: beyAccent,
                              ),
                            ),
                          )
                        : _FallbackLargeIcon(
                            beyblade: beyblade,
                            accentColor: beyAccent,
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () {},
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.surface.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: beyAccent.withValues(alpha: 0.65),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      AppTheme.buildTypeIcon(
                        beyblade.type,
                        size: 16,
                        color: AppTheme.colorForType(beyblade.type),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          beyblade.name,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.2,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _FallbackLargeIcon extends StatelessWidget {
  final Beyblade beyblade;
  final Color accentColor;

  const _FallbackLargeIcon({
    required this.beyblade,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240,
      height: 240,
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.75),
          width: 2,
        ),
      ),
      child: Center(
        child: AppTheme.buildTypeIcon(
          beyblade.type,
          size: 112,
          color: accentColor,
        ),
      ),
    );
  }
}
