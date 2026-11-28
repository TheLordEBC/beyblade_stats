import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/beyblade.dart';
import '../../providers/beyblade_providers.dart';
import '../theme/app_theme.dart';

class CompareSelectionState {
  final int? beyblade1Id;
  final int? beyblade2Id;

  const CompareSelectionState({
    this.beyblade1Id,
    this.beyblade2Id,
  });

  CompareSelectionState copyWith({
    int? beyblade1Id,
    int? beyblade2Id,
  }) {
    return CompareSelectionState(
      beyblade1Id: beyblade1Id ?? this.beyblade1Id,
      beyblade2Id: beyblade2Id ?? this.beyblade2Id,
    );
  }
}

class CompareSelectionNotifier extends Notifier<CompareSelectionState> {
  @override
  CompareSelectionState build() => const CompareSelectionState();

  void ensureDefaults(List<Beyblade> beyblades) {
    if (beyblades.length < 2) return;
    final validIds = beyblades.map((b) => b.id).whereType<int>().toSet();
    final valid1 =
        state.beyblade1Id != null && validIds.contains(state.beyblade1Id);
    final valid2 =
        state.beyblade2Id != null && validIds.contains(state.beyblade2Id);

    if (valid1 && valid2 && state.beyblade1Id != state.beyblade2Id) {
      return;
    }

    final firstId = beyblades[0].id;
    final secondId = beyblades[1].id;
    if (firstId == null || secondId == null) return;

    state = CompareSelectionState(
      beyblade1Id: valid1 ? state.beyblade1Id : firstId,
      beyblade2Id: (valid2 && state.beyblade2Id != firstId)
          ? state.beyblade2Id
          : secondId,
    );
  }

  void selectBeyblade1(int? id) {
    if (id == null) return;
    if (id == state.beyblade2Id) {
      state = CompareSelectionState(
        beyblade1Id: id,
        beyblade2Id: state.beyblade1Id,
      );
      return;
    }
    state = state.copyWith(beyblade1Id: id);
  }

  void selectBeyblade2(int? id) {
    if (id == null) return;
    if (id == state.beyblade1Id) {
      state = CompareSelectionState(
        beyblade1Id: state.beyblade2Id,
        beyblade2Id: id,
      );
      return;
    }
    state = state.copyWith(beyblade2Id: id);
  }
}

final compareSelectionProvider =
    NotifierProvider<CompareSelectionNotifier, CompareSelectionState>(
  CompareSelectionNotifier.new,
);

class CompareScreen extends ConsumerWidget {
  const CompareScreen({super.key});

  Beyblade? _findById(List<Beyblade> list, int? id) {
    if (id == null) return null;
    for (final b in list) {
      if (b.id == id) return b;
    }
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final beybladesAsync = ref.watch(beybladeListProvider);
    final selection = ref.watch(compareSelectionProvider);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: Image.asset(
                AppTheme.appLogoAsset,
                width: 26,
                height: 26,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.compare_arrows_rounded,
                  color: AppTheme.electricBlue,
                  size: 26,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Text('Comparar Beyblades'),
          ],
        ),
      ),
      body: beybladesAsync.when(
        data: (beyblades) {
          if (beyblades.length < 2) {
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.compare_arrows_rounded,
                        color: AppTheme.electricBlue,
                        size: 38,
                      ),
                      SizedBox(height: 14),
                      Text(
                        'Registra al menos 2 Beyblades',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Necesitas dos o más Beyblades en tu Garaje para comparar sus estadísticas cara a cara.',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 14,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          final found1 = _findById(beyblades, selection.beyblade1Id);
          final found2 = _findById(beyblades, selection.beyblade2Id);

          if (found1 == null || found2 == null || found1.id == found2.id) {
            Future<void>.microtask(() {
              ref
                  .read(compareSelectionProvider.notifier)
                  .ensureDefaults(beyblades);
            });
          }

          final bey1 = found1 ?? beyblades[0];
          final bey2 =
              (found2 != null && found2.id != bey1.id) ? found2 : beyblades[1];

          return SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _CompareBeyHeaderCard(
                        beyblade: bey1,
                        accentColor: AppTheme.accentForBeyblade(bey1),
                        allBeyblades: beyblades,
                        onSelect: (id) {
                          HapticFeedback.selectionClick();
                          ref
                              .read(compareSelectionProvider.notifier)
                              .selectBeyblade1(id);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _CompareBeyHeaderCard(
                        beyblade: bey2,
                        accentColor: AppTheme.accentForBeyblade(bey2),
                        allBeyblades: beyblades,
                        onSelect: (id) {
                          HapticFeedback.selectionClick();
                          ref
                              .read(compareSelectionProvider.notifier)
                              .selectBeyblade2(id);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'COMPARATIVA CARA A CARA',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _HeadToHeadMetricRow(
                        label: 'Ataque Total',
                        leftValue: bey1.totalAttack.toDouble(),
                        rightValue: bey2.totalAttack.toDouble(),
                        maxScale: 300,
                        leadingIcon: AppTheme.buildTypeIcon(
                          BeybladeType.attack,
                          size: 14,
                          color: AppTheme.neonOrange,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _HeadToHeadMetricRow(
                        label: 'Defensa Total',
                        leftValue: bey1.totalDefense.toDouble(),
                        rightValue: bey2.totalDefense.toDouble(),
                        maxScale: 300,
                        leadingIcon: AppTheme.buildTypeIcon(
                          BeybladeType.defense,
                          size: 14,
                          color: AppTheme.electricBlue,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _HeadToHeadMetricRow(
                        label: 'Resistencia Total',
                        leftValue: bey1.totalStamina.toDouble(),
                        rightValue: bey2.totalStamina.toDouble(),
                        maxScale: 300,
                        leadingIcon: AppTheme.buildTypeIcon(
                          BeybladeType.stamina,
                          size: 14,
                          color: AppTheme.emeraldGreen,
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        child: Divider(height: 1),
                      ),
                      _HeadToHeadMetricRow(
                        label: 'Altura del Trinquete',
                        leftValue: bey1.ratchetHeight.toDouble(),
                        rightValue: bey2.ratchetHeight.toDouble(),
                        maxScale: 100,
                        leadingIcon: const Icon(
                          Icons.height_rounded,
                          size: 14,
                          color: AppTheme.textMuted,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _HeadToHeadMetricRow(
                        label: 'Propulsión (Dash)',
                        leftValue: bey1.bitDash.toDouble(),
                        rightValue: bey2.bitDash.toDouble(),
                        maxScale: 100,
                        leadingIcon: const Icon(
                          Icons.speed_rounded,
                          size: 14,
                          color: AppTheme.textMuted,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _HeadToHeadMetricRow(
                        label: 'Explosión (Burst)',
                        leftValue: bey1.bitBurst.toDouble(),
                        rightValue: bey2.bitBurst.toDouble(),
                        maxScale: 100,
                        leadingIcon: const Icon(
                          Icons.auto_awesome_rounded,
                          size: 14,
                          color: AppTheme.textMuted,
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        child: Divider(height: 1),
                      ),
                      _HeadToHeadMetricRow(
                        label: 'Win Rate Real',
                        leftValue: bey1.winRate,
                        rightValue: bey2.winRate,
                        maxScale: 100,
                        isPercentage: true,
                        leadingIcon: const Icon(
                          Icons.emoji_events_rounded,
                          size: 14,
                          color: AppTheme.goldAccent,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppTheme.electricBlue),
        ),
        error: (err, _) => Center(
          child: Text(
            'Error al cargar comparativa: $err',
            style: const TextStyle(color: Color(0xFFEF4444)),
          ),
        ),
      ),
    );
  }
}

class _CompareBeyHeaderCard extends StatelessWidget {
  final Beyblade beyblade;
  final Color accentColor;
  final List<Beyblade> allBeyblades;
  final ValueChanged<int?> onSelect;

  const _CompareBeyHeaderCard({
    required this.beyblade,
    required this.accentColor,
    required this.allBeyblades,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final typeColor = AppTheme.colorForType(beyblade.type);
    final lineColor = AppTheme.colorForLine(beyblade.line);
    final hasValidPhoto = beyblade.imagePath != null &&
        beyblade.imagePath!.trim().isNotEmpty &&
        File(beyblade.imagePath!).existsSync();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.65),
          width: 1.4,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: beyblade.id,
              isExpanded: true,
              isDense: true,
              dropdownColor: AppTheme.surfaceElevated,
              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: accentColor,
              ),
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
              items: allBeyblades
                  .where((b) => b.id != null)
                  .map(
                    (b) => DropdownMenuItem<int>(
                      value: b.id,
                      child: Row(
                        children: <Widget>[
                          AppTheme.buildTypeIcon(
                            b.type,
                            size: 14,
                            color: AppTheme.colorForType(b.type),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              b.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
              onChanged: onSelect,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: accentColor,
                width: 1.8,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: hasValidPhoto
                ? Image.file(
                    File(beyblade.imagePath!),
                    fit: BoxFit.cover,
                  )
                : Center(
                    child: AppTheme.buildTypeIcon(
                      beyblade.type,
                      size: 32,
                      color: accentColor,
                    ),
                  ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: lineColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: lineColor.withValues(alpha: 0.5)),
                ),
                child: Text(
                  beyblade.line.code,
                  style: TextStyle(
                    color: lineColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 5),
              AppTheme.buildSpinBadge(beyblade.spinDirection),
              const SizedBox(width: 6),
              AppTheme.buildTypeIcon(
                beyblade.type,
                size: 13,
                color: typeColor,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  beyblade.type.displayName,
                  style: TextStyle(
                    color: typeColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.borderSubtle),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    AppTheme.buildTypeIcon(beyblade.type, size: 14),
                    const SizedBox(width: 6),
                    const Text(
                      'BLADE:',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        beyblade.blade.trim().isNotEmpty
                            ? beyblade.blade.trim()
                            : beyblade.name,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  children: <Widget>[
                    const SizedBox(width: 20),
                    const Text(
                      'RATCHET:',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        beyblade.ratchet.trim().isNotEmpty
                            ? beyblade.ratchet.trim()
                            : '-',
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  children: <Widget>[
                    AppTheme.buildTypeIcon(beyblade.bitType, size: 14),
                    const SizedBox(width: 6),
                    const Text(
                      'BIT:',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        beyblade.bit.trim().isNotEmpty
                            ? beyblade.bit.trim()
                            : '-',
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${beyblade.wins}W - ${beyblade.losses}L - ${beyblade.draws}D',
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeadToHeadMetricRow extends StatelessWidget {
  final String label;
  final double leftValue;
  final double rightValue;
  final double maxScale;
  final bool isPercentage;
  final Widget leadingIcon;

  const _HeadToHeadMetricRow({
    required this.label,
    required this.leftValue,
    required this.rightValue,
    required this.maxScale,
    this.isPercentage = false,
    required this.leadingIcon,
  });

  static const Color _winnerColor = AppTheme.emeraldGreen;
  static const Color _loserColor = Color(0xFFE11D48);
  static const Color _tieColor = AppTheme.textSecondary;

  String _formatValue(double val) {
    if (isPercentage) {
      return '${val.toStringAsFixed(1)}%';
    }
    return '${val.round()}';
  }

  @override
  Widget build(BuildContext context) {
    final leftWins = leftValue > rightValue;
    final rightWins = rightValue > leftValue;

    final leftColor =
        leftWins ? _winnerColor : (rightWins ? _loserColor : _tieColor);
    final rightColor =
        rightWins ? _winnerColor : (leftWins ? _loserColor : _tieColor);

    final leftFactor = (leftValue / maxScale).clamp(0.0, 1.0);
    final rightFactor = (rightValue / maxScale).clamp(0.0, 1.0);

    return Column(
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              _formatValue(leftValue),
              style: TextStyle(
                color: leftColor,
                fontSize: 14,
                fontWeight: leftWins ? FontWeight.w900 : FontWeight.w700,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                leadingIcon,
                const SizedBox(width: 5),
                Text(
                  label,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            Text(
              _formatValue(rightValue),
              style: TextStyle(
                color: rightColor,
                fontSize: 14,
                fontWeight: rightWins ? FontWeight.w900 : FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: Container(
                height: 9,
                decoration: const BoxDecoration(
                  color: AppTheme.background,
                  borderRadius: BorderRadius.horizontal(
                    left: Radius.circular(999),
                  ),
                ),
                alignment: Alignment.centerRight,
                child: FractionallySizedBox(
                  widthFactor: leftFactor,
                  child: Container(
                    decoration: BoxDecoration(
                      color: leftColor,
                      borderRadius: const BorderRadius.horizontal(
                        left: Radius.circular(999),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Container(
              width: 2,
              height: 13,
              color: AppTheme.borderSubtle,
              margin: const EdgeInsets.symmetric(horizontal: 4),
            ),
            Expanded(
              child: Container(
                height: 9,
                decoration: const BoxDecoration(
                  color: AppTheme.background,
                  borderRadius: BorderRadius.horizontal(
                    right: Radius.circular(999),
                  ),
                ),
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: rightFactor,
                  child: Container(
                    decoration: BoxDecoration(
                      color: rightColor,
                      borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(999),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
