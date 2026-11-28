import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/battle_record.dart';
import '../../models/beyblade.dart';
import '../../providers/beyblade_providers.dart';
import '../theme/app_theme.dart';

enum FinishType {
  spin('Spin Finish', '+1 Spin', 1),
  overOrBurst('Over / Burst Finish', '+2 Over/Burst', 2),
  xtreme('Xtreme Finish', '+3 Xtreme', 3);

  final String fullName;
  final String buttonLabel;
  final int points;

  const FinishType(this.fullName, this.buttonLabel, this.points);
}

class ScoreAction {
  final int playerNumber;
  final FinishType finishType;

  const ScoreAction({
    required this.playerNumber,
    required this.finishType,
  });
}

class StadiumBattleState {
  final int? beyblade1Id;
  final int? beyblade2Id;
  final int targetPoints;
  final int score1;
  final int score2;
  final List<ScoreAction> actionHistory;
  final bool victoryDialogTriggered;

  const StadiumBattleState({
    this.beyblade1Id,
    this.beyblade2Id,
    this.targetPoints = 4,
    this.score1 = 0,
    this.score2 = 0,
    this.actionHistory = const <ScoreAction>[],
    this.victoryDialogTriggered = false,
  });

  bool get canFight =>
      beyblade1Id != null &&
      beyblade2Id != null &&
      beyblade1Id != beyblade2Id;

  bool get hasReachedTarget =>
      canFight && (score1 >= targetPoints || score2 >= targetPoints);

  int? get leadingWinnerId {
    if (!hasReachedTarget) return null;
    if (score1 >= targetPoints && score1 > score2) return beyblade1Id;
    if (score2 >= targetPoints && score2 > score1) return beyblade2Id;
    return null;
  }

  StadiumBattleState copyWith({
    int? beyblade1Id,
    bool clearBeyblade1 = false,
    int? beyblade2Id,
    bool clearBeyblade2 = false,
    int? targetPoints,
    int? score1,
    int? score2,
    List<ScoreAction>? actionHistory,
    bool? victoryDialogTriggered,
  }) {
    return StadiumBattleState(
      beyblade1Id: clearBeyblade1 ? null : (beyblade1Id ?? this.beyblade1Id),
      beyblade2Id: clearBeyblade2 ? null : (beyblade2Id ?? this.beyblade2Id),
      targetPoints: targetPoints ?? this.targetPoints,
      score1: score1 ?? this.score1,
      score2: score2 ?? this.score2,
      actionHistory: actionHistory ?? this.actionHistory,
      victoryDialogTriggered:
          victoryDialogTriggered ?? this.victoryDialogTriggered,
    );
  }
}

class StadiumBattleNotifier extends Notifier<StadiumBattleState> {
  @override
  StadiumBattleState build() => const StadiumBattleState();

  void ensureDefaultSelection(List<Beyblade> beyblades) {
    if (beyblades.length < 2) return;

    final validIds = beyblades.map((b) => b.id).whereType<int>().toSet();
    final current1Valid =
        state.beyblade1Id != null && validIds.contains(state.beyblade1Id);
    final current2Valid =
        state.beyblade2Id != null && validIds.contains(state.beyblade2Id);

    if (current1Valid &&
        current2Valid &&
        state.beyblade1Id != state.beyblade2Id) {
      return;
    }

    final firstId = beyblades[0].id;
    final secondId = beyblades[1].id;
    if (firstId == null || secondId == null) return;

    state = state.copyWith(
      beyblade1Id: current1Valid ? state.beyblade1Id : firstId,
      beyblade2Id: current2Valid && state.beyblade2Id != firstId
          ? state.beyblade2Id
          : secondId,
      score1: 0,
      score2: 0,
      actionHistory: const <ScoreAction>[],
      victoryDialogTriggered: false,
    );
  }

  void selectBeyblade1(int? id) {
    if (id == null) return;
    if (id == state.beyblade2Id) {
      state = state.copyWith(
        beyblade1Id: id,
        beyblade2Id: state.beyblade1Id,
        score1: 0,
        score2: 0,
        actionHistory: const <ScoreAction>[],
        victoryDialogTriggered: false,
      );
      return;
    }
    state = state.copyWith(
      beyblade1Id: id,
      score1: 0,
      score2: 0,
      actionHistory: const <ScoreAction>[],
      victoryDialogTriggered: false,
    );
  }

  void selectBeyblade2(int? id) {
    if (id == null) return;
    if (id == state.beyblade1Id) {
      state = state.copyWith(
        beyblade2Id: id,
        beyblade1Id: state.beyblade2Id,
        score1: 0,
        score2: 0,
        actionHistory: const <ScoreAction>[],
        victoryDialogTriggered: false,
      );
      return;
    }
    state = state.copyWith(
      beyblade2Id: id,
      score1: 0,
      score2: 0,
      actionHistory: const <ScoreAction>[],
      victoryDialogTriggered: false,
    );
  }

  void setTargetPoints(int target) {
    state = state.copyWith(
      targetPoints: target,
      victoryDialogTriggered: false,
    );
  }

  void addPoints(int playerNumber, FinishType finishType) {
    if (!state.canFight) return;

    final updatedScore1 =
        playerNumber == 1 ? state.score1 + finishType.points : state.score1;
    final updatedScore2 =
        playerNumber == 2 ? state.score2 + finishType.points : state.score2;

    final updatedHistory = <ScoreAction>[
      ...state.actionHistory,
      ScoreAction(playerNumber: playerNumber, finishType: finishType),
    ];

    state = state.copyWith(
      score1: updatedScore1,
      score2: updatedScore2,
      actionHistory: updatedHistory,
      victoryDialogTriggered: false,
    );
  }

  void undoLastPoint() {
    if (state.actionHistory.isEmpty) return;

    final lastAction = state.actionHistory.last;
    final updatedHistory =
        state.actionHistory.sublist(0, state.actionHistory.length - 1);

    final updatedScore1 = lastAction.playerNumber == 1
        ? (state.score1 - lastAction.finishType.points).clamp(0, 999)
        : state.score1;
    final updatedScore2 = lastAction.playerNumber == 2
        ? (state.score2 - lastAction.finishType.points).clamp(0, 999)
        : state.score2;

    state = state.copyWith(
      score1: updatedScore1,
      score2: updatedScore2,
      actionHistory: updatedHistory,
      victoryDialogTriggered: false,
    );
  }

  void resetScoreboard() {
    state = state.copyWith(
      score1: 0,
      score2: 0,
      actionHistory: const <ScoreAction>[],
      victoryDialogTriggered: false,
    );
  }

  void markVictoryDialogShown() {
    state = state.copyWith(victoryDialogTriggered: true);
  }
}

final stadiumBattleProvider =
    NotifierProvider<StadiumBattleNotifier, StadiumBattleState>(
  StadiumBattleNotifier.new,
);

class StadiumScreen extends ConsumerWidget {
  const StadiumScreen({super.key});

  static const List<int> _targetOptions = <int>[3, 4, 5, 7];

  Beyblade? _findById(List<Beyblade> list, int? id) {
    if (id == null) return null;
    for (final bey in list) {
      if (bey.id == id) return bey;
    }
    return null;
  }

  Future<void> _openBitBeastPickerModal({
    required BuildContext context,
    required int playerNumber,
    required List<Beyblade> beyblades,
    required int? selectedId,
    required int? opponentId,
    required ValueChanged<int> onSelected,
  }) async {
    HapticFeedback.mediumImpact();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppTheme.surface,
      builder: (sheetContext) {
        return _BitBeastPickerModal(
          playerNumber: playerNumber,
          beyblades: beyblades,
          selectedId: selectedId,
          opponentId: opponentId,
          onSelected: (id) {
            onSelected(id);
            Navigator.of(sheetContext).pop();
          },
        );
      },
    );
  }

  Future<void> _showVictoryDialog({
    required BuildContext context,
    required WidgetRef ref,
    required Beyblade bey1,
    required Beyblade bey2,
    required StadiumBattleState battleState,
  }) async {
    final winnerId = battleState.leadingWinnerId;
    final winnerBey = winnerId == bey1.id ? bey1 : bey2;
    final winnerColor = AppTheme.accentForBeyblade(winnerBey);
    final bey1Color = AppTheme.accentForBeyblade(bey1);
    final bey2Color = AppTheme.accentForBeyblade(bey2);

    HapticFeedback.heavyImpact();

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppTheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(
              color: winnerColor.withValues(alpha: 0.75),
              width: 1.6,
            ),
          ),
          title: Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: winnerColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.all(8),
                child: AppTheme.buildTypeIcon(
                  winnerBey.type,
                  size: 24,
                  color: winnerColor,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  '¡Victoria en el Estadio!',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${winnerBey.name} alcanzó la meta de ${battleState.targetPoints} puntos.',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              bey1.name,
                              style: TextStyle(
                                color: winnerId == bey1.id
                                    ? bey1Color
                                    : AppTheme.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${battleState.score1} pts',
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          'VS',
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: <Widget>[
                            Text(
                              bey2.name,
                              style: TextStyle(
                                color: winnerId == bey2.id
                                    ? bey2Color
                                    : AppTheme.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.right,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${battleState.score2} pts',
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                Navigator.of(dialogContext).pop();
              },
              child: const Text(
                'Seguir editando',
                style: TextStyle(color: AppTheme.textSecondary),
              ),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: winnerColor,
                foregroundColor: winnerBey.colorHex == '#FDD835'
                    ? Colors.black87
                    : Colors.white,
              ),
              onPressed: () async {
                final id1 = bey1.id;
                final id2 = bey2.id;
                if (id1 == null || id2 == null) return;

                HapticFeedback.mediumImpact();
                final record = BattleRecord(
                  beyblade1Id: id1,
                  beyblade2Id: id2,
                  beyblade1Name: bey1.name,
                  beyblade2Name: bey2.name,
                  score1: battleState.score1,
                  score2: battleState.score2,
                  winnerId: winnerId,
                  timestamp: DateTime.now(),
                );

                await ref
                    .read(battleHistoryProvider.notifier)
                    .recordBattle(record);
                ref.read(stadiumBattleProvider.notifier).resetScoreboard();

                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: AppTheme.surfaceElevated,
                      behavior: SnackBarBehavior.floating,
                      content: Text(
                        'Batalla guardada: victoria para ${winnerBey.name}',
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.save_rounded, size: 18),
              label: const Text(
                'Guardar Batalla',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final beybladesAsync = ref.watch(beybladeListProvider);
    final battleState = ref.watch(stadiumBattleProvider);

    ref.listen<StadiumBattleState>(stadiumBattleProvider, (previous, next) {
      if (next.hasReachedTarget &&
          !next.victoryDialogTriggered &&
          next.leadingWinnerId != null) {
        final beyblades = beybladesAsync.valueOrNull;
        if (beyblades == null) return;

        final bey1 = _findById(beyblades, next.beyblade1Id);
        final bey2 = _findById(beyblades, next.beyblade2Id);
        if (bey1 == null || bey2 == null) return;

        Future<void>.microtask(() {
          ref.read(stadiumBattleProvider.notifier).markVictoryDialogShown();
          if (context.mounted) {
            _showVictoryDialog(
              context: context,
              ref: ref,
              bey1: bey1,
              bey2: bey2,
              battleState: next,
            );
          }
        });
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: Image.asset(
                AppTheme.appLogoAsset,
                width: 24,
                height: 24,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.bolt_rounded,
                  color: AppTheme.neonOrange,
                  size: 24,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Flexible(
              child: Text(
                'Estadio',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Text(
                  'META:',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(width: 5),
                for (final pts in _targetOptions) ...<Widget>[
                  _TargetPointChip(
                    points: pts,
                    isSelected: battleState.targetPoints == pts,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      ref
                          .read(stadiumBattleProvider.notifier)
                          .setTargetPoints(pts);
                    },
                  ),
                  const SizedBox(width: 4),
                ],
              ],
            ),
          ),
        ],
      ),
      body: beybladesAsync.when(
        data: (beyblades) {
          if (beyblades.length < 2) {
            return const _NotEnoughBeybladesView();
          }

          final valid1 = _findById(beyblades, battleState.beyblade1Id);
          final valid2 = _findById(beyblades, battleState.beyblade2Id);
          if (valid1 == null || valid2 == null || valid1.id == valid2.id) {
            Future<void>.microtask(() {
              ref
                  .read(stadiumBattleProvider.notifier)
                  .ensureDefaultSelection(beyblades);
            });
          }

          final bey1 = valid1 ?? beyblades[0];
          final bey2 =
              (valid2 != null && valid2.id != bey1.id) ? valid2 : beyblades[1];

          final bey1Accent = AppTheme.accentForBeyblade(bey1);
          final bey2Accent = AppTheme.accentForBeyblade(bey2);

          final lastAction = battleState.actionHistory.isNotEmpty
              ? battleState.actionHistory.last
              : null;

          return SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isCompactHeight = constraints.maxHeight < 560;

                return Padding(
                  padding: EdgeInsets.fromLTRB(
                    12,
                    isCompactHeight ? 4 : 6,
                    12,
                    isCompactHeight ? 8 : 12,
                  ),
                  child: Column(
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: _BitBeastAvatarSelectorCard(
                              playerLabel: 'BLADER 1',
                              beyblade: bey1,
                              accentColor: bey1Accent,
                              isCompact: isCompactHeight,
                              onTap: () => _openBitBeastPickerModal(
                                context: context,
                                playerNumber: 1,
                                beyblades: beyblades,
                                selectedId: bey1.id,
                                opponentId: bey2.id,
                                onSelected: (id) {
                                  ref
                                      .read(stadiumBattleProvider.notifier)
                                      .selectBeyblade1(id);
                                },
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.surface,
                                borderRadius: BorderRadius.circular(10),
                                border:
                                    Border.all(color: AppTheme.borderSubtle),
                              ),
                              child: const Text(
                                'VS',
                                style: TextStyle(
                                  color: AppTheme.textMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: _BitBeastAvatarSelectorCard(
                              playerLabel: 'BLADER 2',
                              beyblade: bey2,
                              accentColor: bey2Accent,
                              isCompact: isCompactHeight,
                              onTap: () => _openBitBeastPickerModal(
                                context: context,
                                playerNumber: 2,
                                beyblades: beyblades,
                                selectedId: bey2.id,
                                opponentId: bey1.id,
                                onSelected: (id) {
                                  ref
                                      .read(stadiumBattleProvider.notifier)
                                      .selectBeyblade2(id);
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: isCompactHeight ? 8 : 10),
                      Expanded(
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: _CombatantScorePanel(
                                playerNumber: 1,
                                beyblade: bey1,
                                score: battleState.score1,
                                targetPoints: battleState.targetPoints,
                                panelAccent: bey1Accent,
                                onScoreFinish: (finishType) {
                                  HapticFeedback.mediumImpact();
                                  ref
                                      .read(stadiumBattleProvider.notifier)
                                      .addPoints(1, finishType);
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _CombatantScorePanel(
                                playerNumber: 2,
                                beyblade: bey2,
                                score: battleState.score2,
                                targetPoints: battleState.targetPoints,
                                panelAccent: bey2Accent,
                                onScoreFinish: (finishType) {
                                  HapticFeedback.mediumImpact();
                                  ref
                                      .read(stadiumBattleProvider.notifier)
                                      .addPoints(2, finishType);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: isCompactHeight ? 8 : 10),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: isCompactHeight ? 8 : 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.borderSubtle),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            if (lastAction != null) ...<Widget>[
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: <Widget>[
                                  const Icon(
                                    Icons.auto_awesome_rounded,
                                    size: 14,
                                    color: AppTheme.electricBlue,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'Último: ${lastAction.playerNumber == 1 ? bey1.name : bey2.name} (${lastAction.finishType.buttonLabel})',
                                      style: const TextStyle(
                                        color: AppTheme.textSecondary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                            ],
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppTheme.textPrimary,
                                      side: const BorderSide(
                                        color: AppTheme.borderSubtle,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
                                      visualDensity: VisualDensity.compact,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    onPressed: battleState.actionHistory.isEmpty
                                        ? null
                                        : () {
                                            HapticFeedback.mediumImpact();
                                            ref
                                                .read(
                                                  stadiumBattleProvider
                                                      .notifier,
                                                )
                                                .undoLastPoint();
                                          },
                                    icon: const Icon(
                                      Icons.undo_rounded,
                                      size: 16,
                                    ),
                                    label: const Text(
                                      'Deshacer',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppTheme.neonOrange,
                                      side: BorderSide(
                                        color: AppTheme.neonOrange.withValues(
                                          alpha: 0.45,
                                        ),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
                                      visualDensity: VisualDensity.compact,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    onPressed: (battleState.score1 == 0 &&
                                            battleState.score2 == 0)
                                        ? null
                                        : () {
                                            HapticFeedback.mediumImpact();
                                            ref
                                                .read(
                                                  stadiumBattleProvider
                                                      .notifier,
                                                )
                                                .resetScoreboard();
                                          },
                                    icon: const Icon(
                                      Icons.restart_alt_rounded,
                                      size: 16,
                                    ),
                                    label: const Text(
                                      'Reiniciar',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                                if (battleState.score1 > 0 ||
                                    battleState.score2 > 0) ...<Widget>[
                                  const SizedBox(width: 8),
                                  FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppTheme.emeraldGreen,
                                      foregroundColor: const Color(0xFF031811),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 10,
                                      ),
                                      visualDensity: VisualDensity.compact,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    onPressed: () async {
                                      final id1 = bey1.id;
                                      final id2 = bey2.id;
                                      if (id1 == null || id2 == null) return;

                                      HapticFeedback.mediumImpact();
                                      final int? manualWinnerId =
                                          battleState.score1 >
                                                  battleState.score2
                                              ? id1
                                              : (battleState.score2 >
                                                      battleState.score1
                                                  ? id2
                                                  : null);

                                      final record = BattleRecord(
                                        beyblade1Id: id1,
                                        beyblade2Id: id2,
                                        beyblade1Name: bey1.name,
                                        beyblade2Name: bey2.name,
                                        score1: battleState.score1,
                                        score2: battleState.score2,
                                        winnerId: manualWinnerId,
                                        timestamp: DateTime.now(),
                                      );

                                      await ref
                                          .read(battleHistoryProvider.notifier)
                                          .recordBattle(record);
                                      ref
                                          .read(stadiumBattleProvider.notifier)
                                          .resetScoreboard();

                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            backgroundColor:
                                                AppTheme.surfaceElevated,
                                            behavior: SnackBarBehavior.floating,
                                            content: Text(
                                              'Batalla guardada en el historial.',
                                              style: TextStyle(
                                                color: AppTheme.textPrimary,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                    icon: const Icon(
                                      Icons.save_rounded,
                                      size: 16,
                                    ),
                                    label: const Text(
                                      'Guardar',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppTheme.electricBlue),
        ),
        error: (error, _) => Center(
          child: Text(
            'Error al cargar el Estadio: $error',
            style: const TextStyle(color: Color(0xFFEF4444)),
          ),
        ),
      ),
    );
  }
}

class _BitBeastAvatarSelectorCard extends StatelessWidget {
  final String playerLabel;
  final Beyblade beyblade;
  final Color accentColor;
  final bool isCompact;
  final VoidCallback onTap;

  const _BitBeastAvatarSelectorCard({
    required this.playerLabel,
    required this.beyblade,
    required this.accentColor,
    required this.isCompact,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final lineColor = AppTheme.colorForLine(beyblade.line);
    final hasValidPhoto = beyblade.imagePath != null &&
        beyblade.imagePath!.trim().isNotEmpty &&
        File(beyblade.imagePath!).existsSync();
    final avatarSize = isCompact ? 42.0 : 50.0;

    return Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.all(isCompact ? 8 : 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: accentColor.withValues(alpha: 0.75),
              width: 1.4,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: accentColor.withValues(alpha: 0.18),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: avatarSize,
                height: avatarSize,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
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
                          size: isCompact ? 22 : 24,
                          color: accentColor,
                        ),
                      ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            playerLabel,
                            style: TextStyle(
                              color: accentColor,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            AppTheme.buildSpinBadge(beyblade.spinDirection),
                            const SizedBox(width: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: lineColor.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(
                                  color: lineColor.withValues(alpha: 0.55),
                                ),
                              ),
                              child: Text(
                                beyblade.line.code,
                                style: TextStyle(
                                  color: lineColor,
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      beyblade.name,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 1),
                    Row(
                      children: <Widget>[
                        const Flexible(
                          child: Text(
                            'Cambiar',
                            style: TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.swap_horiz_rounded,
                          size: 12,
                          color: accentColor,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BitBeastPickerModal extends StatelessWidget {
  final int playerNumber;
  final List<Beyblade> beyblades;
  final int? selectedId;
  final int? opponentId;
  final ValueChanged<int> onSelected;

  const _BitBeastPickerModal({
    required this.playerNumber,
    required this.beyblades,
    required this.selectedId,
    required this.opponentId,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final availableBeyblades = beyblades
        .where((b) => b.id != null && b.id != opponentId)
        .toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.68,
      minChildSize: 0.45,
      maxChildSize: 0.9,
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
              Text(
                'Elegir Bestia Bit • Blader $playerNumber',
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Toca un Beyblade para enviarlo al Estadio con su color de combate.',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: GridView.builder(
                  controller: scrollController,
                  itemCount: availableBeyblades.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.9,
                  ),
                  itemBuilder: (context, index) {
                    final bey = availableBeyblades[index];
                    final isSelected = bey.id == selectedId;
                    final beyAccent = AppTheme.accentForBeyblade(bey);
                    final lineColor = AppTheme.colorForLine(bey.line);
                    final hasPhoto = bey.imagePath != null &&
                        bey.imagePath!.trim().isNotEmpty &&
                        File(bey.imagePath!).existsSync();

                    return Material(
                      color: AppTheme.background,
                      borderRadius: BorderRadius.circular(18),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onSelected(bey.id!);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isSelected
                                  ? beyAccent
                                  : beyAccent.withValues(alpha: 0.45),
                              width: isSelected ? 2.2 : 1.2,
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Expanded(
                                child: Container(
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: beyAccent.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: beyAccent.withValues(alpha: 0.8),
                                      width: 1.4,
                                    ),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: hasPhoto
                                      ? Image.file(
                                          File(bey.imagePath!),
                                          fit: BoxFit.cover,
                                        )
                                      : Center(
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: <Widget>[
                                              AppTheme.buildTypeIcon(
                                                bey.type,
                                                size: 32,
                                                color: beyAccent,
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                bey.type.displayName
                                                    .toUpperCase(),
                                                style: TextStyle(
                                                  color: beyAccent,
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ),
                                        ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                bey.name,
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 4),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: <Widget>[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 1.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: lineColor.withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(5),
                                      border: Border.all(
                                        color:
                                            lineColor.withValues(alpha: 0.55),
                                      ),
                                    ),
                                    child: Text(
                                      bey.line.code,
                                      style: TextStyle(
                                        color: lineColor,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      '${bey.wins}W-${bey.losses}L',
                                      style: const TextStyle(
                                        color: AppTheme.textSecondary,
                                        fontSize: 10.5,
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

class _TargetPointChip extends StatelessWidget {
  final int points;
  final bool isSelected;
  final VoidCallback onTap;

  const _TargetPointChip({
    required this.points,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.neonOrange.withValues(alpha: 0.2)
              : AppTheme.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? AppTheme.neonOrange : AppTheme.borderSubtle,
            width: 1,
          ),
        ),
        child: Text(
          '${points}P',
          style: TextStyle(
            color: isSelected ? AppTheme.neonOrange : AppTheme.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _CombatantScorePanel extends StatelessWidget {
  final int playerNumber;
  final Beyblade beyblade;
  final int score;
  final int targetPoints;
  final Color panelAccent;
  final ValueChanged<FinishType> onScoreFinish;

  const _CombatantScorePanel({
    required this.playerNumber,
    required this.beyblade,
    required this.score,
    required this.targetPoints,
    required this.panelAccent,
    required this.onScoreFinish,
  });

  String _formatParts() {
    final parts = <String>[
      if (beyblade.blade.trim().isNotEmpty) beyblade.blade.trim(),
      if (beyblade.ratchet.trim().isNotEmpty) beyblade.ratchet.trim(),
      if (beyblade.bit.trim().isNotEmpty) beyblade.bit.trim(),
    ];
    if (parts.isEmpty) return beyblade.type.displayName;
    return parts.join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    final typeColor = AppTheme.colorForType(beyblade.type);
    final progress = (score / targetPoints).clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isTight = constraints.maxHeight < 290;
        final buttonVerticalPadding = isTight ? 7.0 : 10.0;
        final buttonSpacing = isTight ? 5.0 : 7.0;

        return Container(
          padding: EdgeInsets.all(isTight ? 10 : 12),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: panelAccent.withValues(alpha: 0.7),
              width: 1.5,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: panelAccent.withValues(alpha: 0.12),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: typeColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          AppTheme.buildTypeIcon(
                            beyblade.type,
                            size: 13,
                            color: typeColor,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              beyblade.type.displayName.toUpperCase(),
                              style: TextStyle(
                                color: typeColor,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.4,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      AppTheme.buildSpinBadge(beyblade.spinDirection),
                      const SizedBox(width: 5),
                      Text(
                        '$score/$targetPoints',
                        style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              SizedBox(height: isTight ? 4 : 6),
              Text(
                beyblade.name,
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: isTight ? 14.5 : 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 1),
              Text(
                _formatParts(),
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              SizedBox(height: isTight ? 4 : 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 4,
                  backgroundColor: AppTheme.background,
                  valueColor: AlwaysStoppedAnimation<Color>(panelAccent),
                ),
              ),
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        '$score',
                        style: TextStyle(
                          color: panelAccent,
                          fontSize: 68,
                          fontWeight: FontWeight.w900,
                          height: 1.0,
                          shadows: <Shadow>[
                            Shadow(
                              color: panelAccent.withValues(alpha: 0.45),
                              blurRadius: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              _FinishActionButton(
                label: FinishType.spin.buttonLabel,
                accentColor: AppTheme.emeraldGreen,
                verticalPadding: buttonVerticalPadding,
                onPressed: () => onScoreFinish(FinishType.spin),
              ),
              SizedBox(height: buttonSpacing),
              _FinishActionButton(
                label: FinishType.overOrBurst.buttonLabel,
                accentColor: AppTheme.electricBlue,
                verticalPadding: buttonVerticalPadding,
                onPressed: () => onScoreFinish(FinishType.overOrBurst),
              ),
              SizedBox(height: buttonSpacing),
              _FinishActionButton(
                label: FinishType.xtreme.buttonLabel,
                accentColor: AppTheme.neonOrange,
                verticalPadding: buttonVerticalPadding,
                onPressed: () => onScoreFinish(FinishType.xtreme),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FinishActionButton extends StatelessWidget {
  final String label;
  final Color accentColor;
  final double verticalPadding;
  final VoidCallback onPressed;

  const _FinishActionButton({
    required this.label,
    required this.accentColor,
    required this.verticalPadding,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.background,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: onPressed,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: 8,
            vertical: verticalPadding,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: accentColor.withValues(alpha: 0.55),
              width: 1.2,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: accentColor,
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );
  }
}

class _NotEnoughBeybladesView extends StatelessWidget {
  const _NotEnoughBeybladesView();

  @override
  Widget build(BuildContext context) {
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppTheme.neonOrange.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.all(10),
                child: Image.asset(
                  AppTheme.appLogoAsset,
                  width: 32,
                  height: 32,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.sports_mma_rounded,
                    color: AppTheme.neonOrange,
                    size: 32,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Se necesitan al menos 2 Beyblades',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Ve a la pestaña Garaje y registra dos o más Beyblades para iniciar un combate en el Estadio.',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13.5,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
