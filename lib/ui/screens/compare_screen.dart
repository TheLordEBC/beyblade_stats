import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/battle_record.dart';
import '../../models/beyblade.dart';
import '../../providers/beyblade_providers.dart';
import '../theme/app_theme.dart';
import '../widgets/beyblade_image_dialog.dart';
import 'stadium_screen.dart';

enum CompareSyncMode {
  stadium('Estadio', Icons.bolt_rounded),
  free('Libre', Icons.tune_rounded);

  final String label;
  final IconData icon;

  const CompareSyncMode(this.label, this.icon);
}

class CompareSelectionState {
  final CompareSyncMode mode;
  final int? beyblade1Id;
  final int? beyblade2Id;

  const CompareSelectionState({
    this.mode = CompareSyncMode.stadium,
    this.beyblade1Id,
    this.beyblade2Id,
  });

  bool get isStadiumMode => mode == CompareSyncMode.stadium;

  CompareSelectionState copyWith({
    CompareSyncMode? mode,
    int? beyblade1Id,
    int? beyblade2Id,
  }) {
    return CompareSelectionState(
      mode: mode ?? this.mode,
      beyblade1Id: beyblade1Id ?? this.beyblade1Id,
      beyblade2Id: beyblade2Id ?? this.beyblade2Id,
    );
  }
}

class CompareSelectionNotifier extends Notifier<CompareSelectionState> {
  @override
  CompareSelectionState build() {
    final stadiumState = ref.read(stadiumBattleProvider);
    return CompareSelectionState(
      mode: CompareSyncMode.stadium,
      beyblade1Id: stadiumState.beyblade1Id,
      beyblade2Id: stadiumState.beyblade2Id,
    );
  }

  void setMode(
    CompareSyncMode newMode, {
    int? stadiumBey1Id,
    int? stadiumBey2Id,
  }) {
    if (newMode == CompareSyncMode.stadium) {
      state = CompareSelectionState(
        mode: CompareSyncMode.stadium,
        beyblade1Id: stadiumBey1Id ?? state.beyblade1Id,
        beyblade2Id: stadiumBey2Id ?? state.beyblade2Id,
      );
    } else {
      state = state.copyWith(mode: CompareSyncMode.free);
    }
  }

  /// Fuerza el regreso inmediato al modo `Estadio`, sincronizando los dos
  /// Beyblades con los que están seleccionados actualmente en el Estadio.
  void resetToStadiumMode() {
    final stadiumState = ref.read(stadiumBattleProvider);
    state = CompareSelectionState(
      mode: CompareSyncMode.stadium,
      beyblade1Id: stadiumState.beyblade1Id ?? state.beyblade1Id,
      beyblade2Id: stadiumState.beyblade2Id ?? state.beyblade2Id,
    );
  }

  void syncFromStadiumIfStadiumMode({
    required int? stadiumBey1Id,
    required int? stadiumBey2Id,
  }) {
    if (!state.isStadiumMode) return;
    if (stadiumBey1Id == null ||
        stadiumBey2Id == null ||
        stadiumBey1Id == stadiumBey2Id) {
      return;
    }
    if (state.beyblade1Id == stadiumBey1Id &&
        state.beyblade2Id == stadiumBey2Id) {
      return;
    }
    state = CompareSelectionState(
      mode: CompareSyncMode.stadium,
      beyblade1Id: stadiumBey1Id,
      beyblade2Id: stadiumBey2Id,
    );
  }

  void ensureDefaults(
    List<Beyblade> beyblades, {
    int? stadiumBey1Id,
    int? stadiumBey2Id,
  }) {
    if (beyblades.length < 2) return;
    final validIds = beyblades.map((b) => b.id).whereType<int>().toSet();

    if (state.isStadiumMode &&
        stadiumBey1Id != null &&
        stadiumBey2Id != null &&
        stadiumBey1Id != stadiumBey2Id &&
        validIds.contains(stadiumBey1Id) &&
        validIds.contains(stadiumBey2Id)) {
      if (state.beyblade1Id != stadiumBey1Id ||
          state.beyblade2Id != stadiumBey2Id) {
        state = CompareSelectionState(
          mode: CompareSyncMode.stadium,
          beyblade1Id: stadiumBey1Id,
          beyblade2Id: stadiumBey2Id,
        );
      }
      return;
    }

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
      mode: state.mode,
      beyblade1Id: valid1 ? state.beyblade1Id : firstId,
      beyblade2Id: (valid2 && state.beyblade2Id != firstId)
          ? state.beyblade2Id
          : secondId,
    );
  }

  void selectBeyblade1(int? id, {int? currentEffectiveBey2Id}) {
    if (id == null) return;
    final current2 = currentEffectiveBey2Id ?? state.beyblade2Id;
    if (id == current2) {
      state = CompareSelectionState(
        mode: CompareSyncMode.free,
        beyblade1Id: id,
        beyblade2Id: state.beyblade1Id,
      );
      return;
    }
    state = CompareSelectionState(
      mode: CompareSyncMode.free,
      beyblade1Id: id,
      beyblade2Id: current2,
    );
  }

  void selectBeyblade2(int? id, {int? currentEffectiveBey1Id}) {
    if (id == null) return;
    final current1 = currentEffectiveBey1Id ?? state.beyblade1Id;
    if (id == current1) {
      state = CompareSelectionState(
        mode: CompareSyncMode.free,
        beyblade1Id: state.beyblade2Id,
        beyblade2Id: id,
      );
      return;
    }
    state = CompareSelectionState(
      mode: CompareSyncMode.free,
      beyblade1Id: current1,
      beyblade2Id: id,
    );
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

  Future<void> _openDirectBattlesModal({
    required BuildContext context,
    required Beyblade bey1,
    required Beyblade bey2,
    required List<BattleRecord> directBattles,
  }) async {
    HapticFeedback.mediumImpact();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppTheme.surface,
      builder: (sheetContext) {
        return _DirectMatchupsBottomSheet(
          bey1: bey1,
          bey2: bey2,
          directBattles: directBattles,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final beybladesAsync = ref.watch(beybladeListProvider);
    final battlesAsync = ref.watch(battleHistoryProvider);
    final selection = ref.watch(compareSelectionProvider);
    final stadiumState = ref.watch(stadiumBattleProvider);

    ref.listen<StadiumBattleState>(stadiumBattleProvider, (previous, next) {
      ref
          .read(compareSelectionProvider.notifier)
          .syncFromStadiumIfStadiumMode(
            stadiumBey1Id: next.beyblade1Id,
            stadiumBey2Id: next.beyblade2Id,
          );
    });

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

          final shouldSyncDefaults = found1 == null ||
              found2 == null ||
              found1.id == found2.id ||
              (selection.isStadiumMode &&
                  stadiumState.beyblade1Id != null &&
                  stadiumState.beyblade2Id != null &&
                  stadiumState.beyblade1Id != stadiumState.beyblade2Id &&
                  (selection.beyblade1Id != stadiumState.beyblade1Id ||
                      selection.beyblade2Id != stadiumState.beyblade2Id));

          if (shouldSyncDefaults) {
            Future<void>.microtask(() {
              ref.read(compareSelectionProvider.notifier).ensureDefaults(
                    beyblades,
                    stadiumBey1Id: stadiumState.beyblade1Id,
                    stadiumBey2Id: stadiumState.beyblade2Id,
                  );
            });
          }

          final stadium1 = _findById(beyblades, stadiumState.beyblade1Id);
          final stadium2 = _findById(beyblades, stadiumState.beyblade2Id);

          final bey1 = (selection.isStadiumMode && stadium1 != null)
              ? stadium1
              : (found1 ?? beyblades[0]);
          final candidate2 = (selection.isStadiumMode &&
                  stadium2 != null &&
                  stadium2.id != bey1.id)
              ? stadium2
              : found2;
          final bey2 = (candidate2 != null && candidate2.id != bey1.id)
              ? candidate2
              : beyblades.firstWhere(
                  (b) => b.id != bey1.id,
                  orElse: () => beyblades[1],
                );

          final allBattles = battlesAsync.valueOrNull ?? const <BattleRecord>[];
          // Enfrentamiento Directo (H2H) contabiliza únicamente batallas 1v1 (modo 2J)
          final directBattles = (bey1.id != null && bey2.id != null)
              ? allBattles
                  .where(
                    (b) =>
                        !b.isThreePlayer && b.involvesBoth(bey1.id!, bey2.id!),
                  )
                  .toList()
              : const <BattleRecord>[];

          return SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < 380;
                final horizontalPad = isCompact ? 14.0 : 20.0;

                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPad,
                        8,
                        horizontalPad,
                        32,
                      ),
                      children: <Widget>[
                        // Selector de modo: "Estadio" (sincronizado en vivo) vs "Libre" (manual)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppTheme.borderSubtle),
                          ),
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 8,
                            children: <Widget>[
                              const Text(
                                'MODO DE COMPARACIÓN',
                                style: TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              SegmentedButton<CompareSyncMode>(
                                showSelectedIcon: false,
                                style: const ButtonStyle(
                                  visualDensity: VisualDensity.compact,
                                ),
                                segments: CompareSyncMode.values.map((mode) {
                                  return ButtonSegment<CompareSyncMode>(
                                    value: mode,
                                    icon: Icon(mode.icon, size: 15),
                                    label: Text(
                                      mode.label,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  );
                                }).toList(),
                                selected: <CompareSyncMode>{selection.mode},
                                onSelectionChanged: (newSet) {
                                  if (newSet.isEmpty) return;
                                  HapticFeedback.selectionClick();
                                  ref
                                      .read(compareSelectionProvider.notifier)
                                      .setMode(
                                        newSet.first,
                                        stadiumBey1Id: stadium1?.id ?? bey1.id,
                                        stadiumBey2Id: stadium2?.id ?? bey2.id,
                                      );
                                },
                              ),
                            ],
                          ),
                        ),
                const SizedBox(height: 12),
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
                              .selectBeyblade1(
                                id,
                                currentEffectiveBey2Id: bey2.id,
                              );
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
                              .selectBeyblade2(
                                id,
                                currentEffectiveBey1Id: bey1.id,
                              );
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _HeadToHeadDirectMatchupCard(
                  bey1: bey1,
                  bey2: bey2,
                  directBattles: directBattles,
                  onTap: () => _openDirectBattlesModal(
                    context: context,
                    bey1: bey1,
                    bey2: bey2,
                    directBattles: directBattles,
                  ),
                ),
                const SizedBox(height: 16),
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
                        label: 'Win Rate General',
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
            ),
            );
            },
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

class _HeadToHeadDirectMatchupCard extends StatelessWidget {
  final Beyblade bey1;
  final Beyblade bey2;
  final List<BattleRecord> directBattles;
  final VoidCallback onTap;

  const _HeadToHeadDirectMatchupCard({
    required this.bey1,
    required this.bey2,
    required this.directBattles,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final totalDirect = directBattles.length;
    var bey1Wins = 0;
    var bey2Wins = 0;
    var draws = 0;

    for (final battle in directBattles) {
      final winner = battle.resolvedWinnerId;
      if (winner == bey1.id) {
        bey1Wins++;
      } else if (winner == bey2.id) {
        bey2Wins++;
      } else {
        draws++;
      }
    }

    final bey1DirectRate =
        totalDirect == 0 ? 0.0 : (bey1Wins / totalDirect) * 100.0;
    final bey2DirectRate =
        totalDirect == 0 ? 0.0 : (bey2Wins / totalDirect) * 100.0;

    final bey1Color = AppTheme.accentForBeyblade(bey1);
    final bey2Color = AppTheme.accentForBeyblade(bey2);

    return Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppTheme.electricBlue.withValues(alpha: 0.45),
              width: 1.2,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  const Expanded(
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.sports_mma_rounded,
                          size: 16,
                          color: AppTheme.electricBlue,
                        ),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'ENFRENTAMIENTO DIRECTO (HEAD-TO-HEAD)',
                            style: TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.electricBlue.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppTheme.electricBlue.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          totalDirect > 0
                              ? 'Ver combates ($totalDirect)'
                              : 'Ver combates',
                          style: const TextStyle(
                            color: AppTheme.electricBlue,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 15,
                          color: AppTheme.electricBlue,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (totalDirect == 0)
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  child: const Text(
                    'Sin enfrentamientos directos aún',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                )
              else ...<Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '${bey1DirectRate.toStringAsFixed(1)}%',
                          style: TextStyle(
                            color: bey1Wins >= bey2Wins
                                ? AppTheme.emeraldGreen
                                : AppTheme.textSecondary,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          '$bey1Wins victorias',
                          style: TextStyle(
                            color: bey1Color,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    if (draws > 0)
                      Text(
                        '$draws empates',
                        style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    else
                      const Text(
                        'TOCA PARA VER HISTORIAL',
                        style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        Text(
                          '${bey2DirectRate.toStringAsFixed(1)}%',
                          style: TextStyle(
                            color: bey2Wins >= bey1Wins
                                ? AppTheme.emeraldGreen
                                : AppTheme.textSecondary,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          '$bey2Wins victorias',
                          style: TextStyle(
                            color: bey2Color,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: SizedBox(
                    height: 9,
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          flex: bey1Wins == 0 && bey2Wins == 0 ? 1 : bey1Wins,
                          child: Container(
                            color: bey1Wins >= bey2Wins
                                ? AppTheme.emeraldGreen
                                : const Color(0xFFE11D48),
                          ),
                        ),
                        Container(width: 2, color: AppTheme.background),
                        Expanded(
                          flex: bey1Wins == 0 && bey2Wins == 0 ? 1 : bey2Wins,
                          child: Container(
                            color: bey2Wins >= bey1Wins
                                ? AppTheme.emeraldGreen
                                : const Color(0xFFE11D48),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DirectMatchupsBottomSheet extends StatelessWidget {
  final Beyblade bey1;
  final Beyblade bey2;
  final List<BattleRecord> directBattles;

  const _DirectMatchupsBottomSheet({
    required this.bey1,
    required this.bey2,
    required this.directBattles,
  });

  int _scoreForBey(BattleRecord battle, int? beyId) {
    if (beyId == null) return 0;
    if (battle.beyblade1Id == beyId) return battle.score1;
    if (battle.beyblade2Id == beyId) return battle.score2;
    if (battle.isThreePlayer && battle.beyblade3Id == beyId) {
      return battle.score3 ?? 0;
    }
    return 0;
  }

  static const Color _perfectGoldColor = Color(0xFFFFD700);

  List<Widget> _buildFinishPillsFor(
    String beyName,
    PlayerFinishBreakdown breakdown,
    Color accentColor, {
    bool isPerfectGold = false,
  }) {
    if (breakdown.totalFinishes == 0) return const <Widget>[];
    final effectiveLabelColor = isPerfectGold ? _perfectGoldColor : accentColor;
    return <Widget>[
      Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            '$beyName:',
            style: TextStyle(
              color: effectiveLabelColor,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Wrap(
              spacing: 5,
              runSpacing: 4,
              children: <Widget>[
                if (breakdown.spinCount > 0)
                  _MiniFinishChip(
                    label: '${breakdown.spinCount}x Spin',
                    color: isPerfectGold
                        ? _perfectGoldColor
                        : AppTheme.emeraldGreen,
                  ),
                if (breakdown.overCount > 0)
                  _MiniFinishChip(
                    label: '${breakdown.overCount}x Over',
                    color: isPerfectGold
                        ? _perfectGoldColor
                        : AppTheme.electricBlue,
                  ),
                if (breakdown.burstCount > 0)
                  _MiniFinishChip(
                    label: '${breakdown.burstCount}x Burst',
                    color: isPerfectGold
                        ? _perfectGoldColor
                        : AppTheme.goldAccent,
                  ),
                if (breakdown.xtremeCount > 0)
                  _MiniFinishChip(
                    label: '${breakdown.xtremeCount}x Xtreme',
                    color: isPerfectGold
                        ? _perfectGoldColor
                        : AppTheme.neonOrange,
                  ),
              ],
            ),
          ),
        ],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final bey1Color = AppTheme.accentForBeyblade(bey1);
    final bey2Color = AppTheme.accentForBeyblade(bey2);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.borderSubtle,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Combates Directos (Head-to-Head)',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${bey1.name} vs ${bey2.name} • ${directBattles.length} combates registrados',
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 14),
              Expanded(
                child: directBattles.isEmpty
                    ? Center(
                        child: Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: AppTheme.background,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppTheme.borderSubtle),
                          ),
                          child: const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                Icons.sports_mma_rounded,
                                color: AppTheme.textMuted,
                                size: 34,
                              ),
                              SizedBox(height: 10),
                              Text(
                                'Sin combates registrados entre estos dos Beyblades',
                                style: TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Cuando ambos se enfrenten en el Estadio y guardes la batalla, aparecerán aquí todos los detalles.',
                                style: TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 12.5,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        itemCount: directBattles.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final battle = directBattles[index];
                          final formattedDate =
                              DateFormat('dd/MM/yyyy • HH:mm')
                                  .format(battle.timestamp);
                          final winnerId = battle.resolvedWinnerId;
                          final isBey1Winner =
                              bey1.id != null && winnerId == bey1.id;
                          final isBey2Winner =
                              bey2.id != null && winnerId == bey2.id;
                          final isPerfectVictory = battle.isPerfectVictory;

                          final String winnerName;
                          final Color baseWinnerAccent;
                          if (isBey1Winner) {
                            winnerName = bey1.name;
                            baseWinnerAccent = bey1Color;
                          } else if (isBey2Winner) {
                            winnerName = bey2.name;
                            baseWinnerAccent = bey2Color;
                          } else if (winnerId != null &&
                              battle.isThreePlayer &&
                              battle.beyblade3Id == winnerId) {
                            winnerName = battle.beyblade3Name ?? 'BLADER 3';
                            baseWinnerAccent = AppTheme.emeraldGreen;
                          } else {
                            winnerName = '';
                            baseWinnerAccent = AppTheme.textSecondary;
                          }

                          final String winnerText = winnerId == null
                              ? 'EMPATE'
                              : isPerfectVictory
                                  ? 'VICTORIA PERFECTA • $winnerName'
                                  : 'GANADOR: $winnerName';
                          final Color winnerAccent = isPerfectVictory
                              ? _perfectGoldColor
                              : baseWinnerAccent;

                          final s1 = _scoreForBey(battle, bey1.id);
                          final s2 = _scoreForBey(battle, bey2.id);

                          final f1 = bey1.id != null
                              ? battle.finishesForBeyblade(bey1.id!)
                              : const PlayerFinishBreakdown();
                          final f2 = bey2.id != null
                              ? battle.finishesForBeyblade(bey2.id!)
                              : const PlayerFinishBreakdown();

                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppTheme.background,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isPerfectVictory
                                    ? _perfectGoldColor.withValues(alpha: 0.75)
                                    : winnerAccent.withValues(alpha: 0.45),
                                width: isPerfectVictory ? 1.5 : 1.0,
                              ),
                              boxShadow: isPerfectVictory
                                  ? <BoxShadow>[
                                      BoxShadow(
                                        color: _perfectGoldColor
                                            .withValues(alpha: 0.14),
                                        blurRadius: 12,
                                        offset: const Offset(0, 3),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: <Widget>[
                                    Row(
                                      children: <Widget>[
                                        const Icon(
                                          Icons.schedule_rounded,
                                          size: 13,
                                          color: AppTheme.textMuted,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          formattedDate,
                                          style: const TextStyle(
                                            color: AppTheme.textMuted,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: winnerAccent.withValues(
                                            alpha: 0.16,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          border: Border.all(
                                            color: winnerAccent.withValues(
                                              alpha: 0.55,
                                            ),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: <Widget>[
                                            if (winnerId != null) ...<Widget>[
                                              Icon(
                                                isPerfectVictory
                                                    ? Icons
                                                        .workspace_premium_rounded
                                                    : Icons
                                                        .emoji_events_rounded,
                                                size: 12,
                                                color: winnerAccent,
                                              ),
                                              const SizedBox(width: 4),
                                            ],
                                            Flexible(
                                              child: Text(
                                                winnerText,
                                                style: TextStyle(
                                                  color: winnerAccent,
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w900,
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
                                const SizedBox(height: 10),
                                Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: Text(
                                        bey1.name,
                                        style: TextStyle(
                                          color: isBey1Winner
                                              ? (isPerfectVictory
                                                  ? _perfectGoldColor
                                                  : bey1Color)
                                              : AppTheme.textPrimary,
                                          fontSize: 14,
                                          fontWeight: isBey1Winner
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.surface,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: isPerfectVictory
                                              ? _perfectGoldColor
                                                  .withValues(alpha: 0.6)
                                              : AppTheme.borderSubtle,
                                        ),
                                      ),
                                      child: Text(
                                        '$s1  -  $s2',
                                        style: TextStyle(
                                          color: isPerfectVictory
                                              ? _perfectGoldColor
                                              : AppTheme.textPrimary,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        bey2.name,
                                        style: TextStyle(
                                          color: isBey2Winner
                                              ? (isPerfectVictory
                                                  ? _perfectGoldColor
                                                  : bey2Color)
                                              : AppTheme.textPrimary,
                                          fontSize: 14,
                                          fontWeight: isBey2Winner
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.right,
                                      ),
                                    ),
                                  ],
                                ),
                                if (f1.totalFinishes > 0 ||
                                    f2.totalFinishes > 0) ...<Widget>[
                                  const SizedBox(height: 10),
                                  const Divider(height: 1),
                                  const SizedBox(height: 8),
                                  ..._buildFinishPillsFor(
                                    bey1.name,
                                    f1,
                                    bey1Color,
                                    isPerfectGold:
                                        isBey1Winner && isPerfectVictory,
                                  ),
                                  if (f1.totalFinishes > 0 &&
                                      f2.totalFinishes > 0)
                                    const SizedBox(height: 5),
                                  ..._buildFinishPillsFor(
                                    bey2.name,
                                    f2,
                                    bey2Color,
                                    isPerfectGold:
                                        isBey2Winner && isPerfectVictory,
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MiniFinishChip extends StatelessWidget {
  final String label;
  final Color color;

  const _MiniFinishChip({
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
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
          GestureDetector(
            onTap: () => showBeybladeImageDialog(context, beyblade),
            child: Container(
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
                    AppTheme.buildTypeIcon(
                      beyblade.bladeType,
                      size: 14,
                      color: AppTheme.colorForType(beyblade.bladeType),
                    ),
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
                    AppTheme.buildTypeIcon(
                      beyblade.bitType,
                      size: 14,
                      color: AppTheme.colorForType(beyblade.bitType),
                    ),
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
  final Widget? leadingIcon;

  const _HeadToHeadMetricRow({
    required this.label,
    required this.leftValue,
    required this.rightValue,
    required this.maxScale,
    this.isPercentage = false,
    this.leadingIcon,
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
                if (leadingIcon != null) ...<Widget>[
                  leadingIcon!,
                  const SizedBox(width: 5),
                ],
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
