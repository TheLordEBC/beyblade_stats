import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/beyblade.dart';
import '../theme/app_theme.dart';
import 'beyblade_image_dialog.dart';

class BeybladeCard extends StatelessWidget {
  final Beyblade beyblade;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  const BeybladeCard({
    super.key,
    required this.beyblade,
    this.onTap,
    this.onDelete,
  });

  Widget _buildPartsHeadline() {
    final hasBlade = beyblade.blade.trim().isNotEmpty;
    final hasRatchet = beyblade.ratchet.trim().isNotEmpty;
    final hasBit = beyblade.bit.trim().isNotEmpty;

    if (!hasBlade && !hasRatchet && !hasBit) {
      return Text(
        beyblade.name.toUpperCase(),
        style: const TextStyle(
          color: AppTheme.textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    return SizedBox(
      width: double.infinity,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (hasBlade) ...<Widget>[
              AppTheme.buildTypeIcon(beyblade.type, size: 17),
              const SizedBox(width: 5),
              Text(
                beyblade.blade.trim().toUpperCase(),
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
            ],
            if (hasBlade && (hasRatchet || hasBit))
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 7),
                child: Text(
                  '•',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            if (hasRatchet)
              Text(
                beyblade.ratchet.trim().toUpperCase(),
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
            if (hasRatchet && hasBit)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 7),
                child: Text(
                  '•',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            if (hasBit) ...<Widget>[
              AppTheme.buildTypeIcon(beyblade.bitType, size: 17),
              const SizedBox(width: 5),
              Text(
                beyblade.bit.trim().toUpperCase(),
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar(BuildContext context, Color accentColor) {
    final path = beyblade.imagePath;
    final hasValidFile =
        path != null && path.trim().isNotEmpty && File(path).existsSync();

    return GestureDetector(
      onTap: () => showBeybladeImageDialog(context, beyblade),
      child: Container(
        width: 54,
        height: 54,
        decoration: BoxDecoration(
          color: accentColor.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: accentColor.withValues(alpha: 0.75),
            width: 1.5,
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: accentColor.withValues(alpha: 0.25),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: hasValidFile
            ? Image.file(
                File(path),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Center(
                  child: AppTheme.buildTypeIcon(
                    beyblade.type,
                    size: 26,
                    color: accentColor,
                  ),
                ),
              )
            : Center(
                child: AppTheme.buildTypeIcon(
                  beyblade.type,
                  size: 26,
                  color: accentColor,
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final beyAccent = AppTheme.accentForBeyblade(beyblade);
    final typeColor = AppTheme.colorForType(beyblade.type);
    final lineColor = AppTheme.colorForLine(beyblade.line);
    final winRateClamped = (beyblade.winRate / 100.0).clamp(0.0, 1.0);
    final winRateText = '${beyblade.winRate.toStringAsFixed(1)}%';

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: beyAccent.withValues(alpha: 0.65),
          width: 1.4,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: beyAccent.withValues(alpha: 0.12),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onTap!();
                },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    _buildAvatar(context, beyAccent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          // Fila superior limpia: solo BX/UX/CX, L/R, badge de tipo y botón de eliminar
                          Row(
                            children: <Widget>[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: lineColor.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: lineColor.withValues(alpha: 0.55),
                                    width: 1,
                                  ),
                                ),
                                child: Text(
                                  beyblade.line.code,
                                  style: TextStyle(
                                    color: lineColor,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              AppTheme.buildSpinBadge(beyblade.spinDirection),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: typeColor.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: typeColor.withValues(alpha: 0.45),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    AppTheme.buildTypeIcon(
                                      beyblade.type,
                                      size: 13,
                                      color: typeColor,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      beyblade.type.displayName.toUpperCase(),
                                      style: TextStyle(
                                        color: typeColor,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (onDelete != null) ...<Widget>[
                                const SizedBox(width: 4),
                                IconButton(
                                  onPressed: () {
                                    HapticFeedback.lightImpact();
                                    onDelete!();
                                  },
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 20,
                                    color: AppTheme.textMuted,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  tooltip: 'Eliminar Beyblade',
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 8),
                          // Debajo de la fila superior: piezas completas en una sola línea horizontal grande y en negrita
                          _buildPartsHeadline(),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: _TotalStatBadge(
                          label: 'ATQ TOTAL',
                          value: beyblade.totalAttack,
                          maxReference: 300,
                          color: AppTheme.attackTypeBlue,
                          typeForAsset: BeybladeType.attack,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 26,
                        color: AppTheme.borderSubtle,
                        margin: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      Expanded(
                        child: _TotalStatBadge(
                          label: 'DEF TOTAL',
                          value: beyblade.totalDefense,
                          maxReference: 300,
                          color: AppTheme.defenseTypeGreen,
                          typeForAsset: BeybladeType.defense,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 26,
                        color: AppTheme.borderSubtle,
                        margin: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      Expanded(
                        child: _TotalStatBadge(
                          label: 'RES TOTAL',
                          value: beyblade.totalStamina,
                          maxReference: 300,
                          color: AppTheme.staminaTypeYellow,
                          typeForAsset: BeybladeType.stamina,
                        ),
                      ),
                    ],
                  ),
                ),
                if (beyblade.notes.trim().isNotEmpty) ...<Widget>[
                  const SizedBox(height: 10),
                  Text(
                    beyblade.notes.trim(),
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        _RecordPill(
                          label: 'W',
                          value: beyblade.wins,
                          color: AppTheme.emeraldGreen,
                        ),
                        const SizedBox(width: 6),
                        _RecordPill(
                          label: 'L',
                          value: beyblade.losses,
                          color: AppTheme.neonOrange,
                        ),
                        const SizedBox(width: 6),
                        _RecordPill(
                          label: 'D',
                          value: beyblade.draws,
                          color: AppTheme.textSecondary,
                        ),
                      ],
                    ),
                    Row(
                      children: <Widget>[
                        const Text(
                          'WIN RATE',
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          winRateText,
                          style: TextStyle(
                            color: beyblade.totalMatches == 0
                                ? AppTheme.textSecondary
                                : beyAccent,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: winRateClamped),
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOutCubic,
                    builder: (context, animatedValue, _) {
                      return LinearProgressIndicator(
                        value: animatedValue,
                        minHeight: 7,
                        backgroundColor: AppTheme.background,
                        valueColor: AlwaysStoppedAnimation<Color>(beyAccent),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TotalStatBadge extends StatelessWidget {
  final String label;
  final int value;
  final int maxReference;
  final Color color;
  final BeybladeType typeForAsset;

  const _TotalStatBadge({
    required this.label,
    required this.value,
    required this.maxReference,
    required this.color,
    required this.typeForAsset,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (value / maxReference).clamp(0.0, 1.0);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                AppTheme.buildTypeIcon(
                  typeForAsset,
                  size: 12,
                  color: color,
                ),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
            Text(
              '$value',
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 4,
            backgroundColor: AppTheme.surface,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _RecordPill extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _RecordPill({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: color.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            '$label:',
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            '$value',
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
