import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/battle_record.dart';
import '../../models/beyblade.dart';
import '../../providers/beyblade_providers.dart';
import '../theme/app_theme.dart';
import '../widgets/auto_scroll_marquee_text.dart';

enum FinishType {
  spin('Spin Finish', '+1 Spin', 1),
  over('Over Finish', '+2 Over', 2),
  burst('Burst Finish', '+2 Burst', 2),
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
  final int playerCount;
  final int? beyblade1Id;
  final int? beyblade2Id;
  final int? beyblade3Id;
  final int targetPoints;
  final int score1;
  final int score2;
  final int score3;
  final List<ScoreAction> actionHistory;
  final bool victoryDialogTriggered;

  const StadiumBattleState({
    this.playerCount = 2,
    this.beyblade1Id,
    this.beyblade2Id,
    this.beyblade3Id,
    this.targetPoints = 5,
    this.score1 = 0,
    this.score2 = 0,
    this.score3 = 0,
    this.actionHistory = const <ScoreAction>[],
    this.victoryDialogTriggered = false,
  });

  bool get isThreePlayer => playerCount == 3;

  bool get canFight {
    if (beyblade1Id == null || beyblade2Id == null) return false;
    if (beyblade1Id == beyblade2Id) return false;
    if (isThreePlayer) {
      if (beyblade3Id == null) return false;
      if (beyblade3Id == beyblade1Id || beyblade3Id == beyblade2Id) {
        return false;
      }
    }
    return true;
  }

  bool get hasReachedTarget {
    if (!canFight) return false;
    if (isThreePlayer) {
      return score1 >= targetPoints ||
          score2 >= targetPoints ||
          score3 >= targetPoints;
    }
    return score1 >= targetPoints || score2 >= targetPoints;
  }

  int? get leadingWinnerId {
    if (!hasReachedTarget) return null;
    if (isThreePlayer) {
      if (score1 >= targetPoints && score1 > score2 && score1 > score3) {
        return beyblade1Id;
      }
      if (score2 >= targetPoints && score2 > score1 && score2 > score3) {
        return beyblade2Id;
      }
      if (score3 >= targetPoints && score3 > score1 && score3 > score2) {
        return beyblade3Id;
      }
      return null;
    } else {
      if (score1 >= targetPoints && score1 > score2) return beyblade1Id;
      if (score2 >= targetPoints && score2 > score1) return beyblade2Id;
      return null;
    }
  }

  StadiumBattleState copyWith({
    int? playerCount,
    int? beyblade1Id,
    bool clearBeyblade1 = false,
    int? beyblade2Id,
    bool clearBeyblade2 = false,
    int? beyblade3Id,
    bool clearBeyblade3 = false,
    int? targetPoints,
    int? score1,
    int? score2,
    int? score3,
    List<ScoreAction>? actionHistory,
    bool? victoryDialogTriggered,
  }) {
    return StadiumBattleState(
      playerCount: playerCount ?? this.playerCount,
      beyblade1Id: clearBeyblade1 ? null : (beyblade1Id ?? this.beyblade1Id),
      beyblade2Id: clearBeyblade2 ? null : (beyblade2Id ?? this.beyblade2Id),
      beyblade3Id: clearBeyblade3 ? null : (beyblade3Id ?? this.beyblade3Id),
      targetPoints: targetPoints ?? this.targetPoints,
      score1: score1 ?? this.score1,
      score2: score2 ?? this.score2,
      score3: score3 ?? this.score3,
      actionHistory: actionHistory ?? this.actionHistory,
      victoryDialogTriggered:
          victoryDialogTriggered ?? this.victoryDialogTriggered,
    );
  }
}

class StadiumBattleNotifier extends Notifier<StadiumBattleState> {
  @override
  StadiumBattleState build() => const StadiumBattleState();

  void setPlayerCount(int count, List<Beyblade> beyblades) {
    if (count != 2 && count != 3) return;
    state = state.copyWith(
      playerCount: count,
      score1: 0,
      score2: 0,
      score3: 0,
      actionHistory: const <ScoreAction>[],
      victoryDialogTriggered: false,
    );
    ensureDefaultSelection(beyblades);
  }

  void ensureDefaultSelection(List<Beyblade> beyblades) {
    final validIds = beyblades.map((b) => b.id).whereType<int>().toList();
    if (validIds.length < 2) return;

    final validSet = validIds.toSet();
    int? id1 = (state.beyblade1Id != null && validSet.contains(state.beyblade1Id))
        ? state.beyblade1Id
        : null;
    int? id2 = (state.beyblade2Id != null && validSet.contains(state.beyblade2Id))
        ? state.beyblade2Id
        : null;
    int? id3 = (state.beyblade3Id != null && validSet.contains(state.beyblade3Id))
        ? state.beyblade3Id
        : null;

    id1 ??= validIds[0];
    if (id2 == null || id2 == id1) {
      id2 = validIds.firstWhere((id) => id != id1, orElse: () => validIds[0]);
    }

    if (state.isThreePlayer && validIds.length >= 3) {
      if (id3 == null || id3 == id1 || id3 == id2) {
        id3 = validIds.firstWhere(
          (id) => id != id1 && id != id2,
          orElse: () => validIds[0],
        );
      }
    }

    if (id1 == state.beyblade1Id &&
        id2 == state.beyblade2Id &&
        id3 == state.beyblade3Id) {
      return;
    }

    state = state.copyWith(
      beyblade1Id: id1,
      beyblade2Id: id2,
      beyblade3Id: id3,
      score1: 0,
      score2: 0,
      score3: 0,
      actionHistory: const <ScoreAction>[],
      victoryDialogTriggered: false,
    );
  }

  void selectBeybladeForPlayer(int playerNumber, int? id) {
    if (id == null) return;

    int? id1 = state.beyblade1Id;
    int? id2 = state.beyblade2Id;
    int? id3 = state.beyblade3Id;

    if (playerNumber == 1) {
      if (id == id2) id2 = id1;
      if (id == id3) id3 = id1;
      id1 = id;
    } else if (playerNumber == 2) {
      if (id == id1) id1 = id2;
      if (id == id3) id3 = id2;
      id2 = id;
    } else if (playerNumber == 3) {
      if (id == id1) id1 = id3;
      if (id == id2) id2 = id3;
      id3 = id;
    }

    state = state.copyWith(
      beyblade1Id: id1,
      beyblade2Id: id2,
      beyblade3Id: id3,
      score1: 0,
      score2: 0,
      score3: 0,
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
    final updatedScore3 =
        playerNumber == 3 ? state.score3 + finishType.points : state.score3;

    final updatedHistory = <ScoreAction>[
      ...state.actionHistory,
      ScoreAction(playerNumber: playerNumber, finishType: finishType),
    ];

    state = state.copyWith(
      score1: updatedScore1,
      score2: updatedScore2,
      score3: updatedScore3,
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
    final updatedScore3 = lastAction.playerNumber == 3
        ? (state.score3 - lastAction.finishType.points).clamp(0, 999)
        : state.score3;

    state = state.copyWith(
      score1: updatedScore1,
      score2: updatedScore2,
      score3: updatedScore3,
      actionHistory: updatedHistory,
      victoryDialogTriggered: false,
    );
  }

  void resetScoreboard() {
    state = state.copyWith(
      score1: 0,
      score2: 0,
      score3: 0,
      actionHistory: const <ScoreAction>[],
      victoryDialogTriggered: false,
    );
  }

  void swapSides() {
    if (!state.canFight) return;

    if (!state.isThreePlayer) {
      final swappedActions = state.actionHistory.map((action) {
        final newPlayer = action.playerNumber == 1
            ? 2
            : (action.playerNumber == 2 ? 1 : action.playerNumber);
        return ScoreAction(
          playerNumber: newPlayer,
          finishType: action.finishType,
        );
      }).toList();

      state = state.copyWith(
        beyblade1Id: state.beyblade2Id,
        beyblade2Id: state.beyblade1Id,
        score1: state.score2,
        score2: state.score1,
        actionHistory: swappedActions,
      );
    } else {
      // Rotación 1 -> 2 -> 3 -> 1
      final rotatedActions = state.actionHistory.map((action) {
        final newPlayer = action.playerNumber == 1
            ? 2
            : (action.playerNumber == 2 ? 3 : 1);
        return ScoreAction(
          playerNumber: newPlayer,
          finishType: action.finishType,
        );
      }).toList();

      state = state.copyWith(
        beyblade1Id: state.beyblade3Id,
        beyblade2Id: state.beyblade1Id,
        beyblade3Id: state.beyblade2Id,
        score1: state.score3,
        score2: state.score1,
        score3: state.score2,
        actionHistory: rotatedActions,
      );
    }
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
    required Set<int> excludedIds,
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
          excludedIds: excludedIds,
          onSelected: (id) {
            onSelected(id);
            Navigator.of(sheetContext).pop();
          },
        );
      },
    );
  }

  Future<void> _saveCurrentBattle({
    required BuildContext context,
    required WidgetRef ref,
    required Beyblade bey1,
    required Beyblade bey2,
    Beyblade? bey3,
    required StadiumBattleState battleState,
    int? explicitWinnerId,
  }) async {
    final id1 = bey1.id;
    final id2 = bey2.id;
    if (id1 == null || id2 == null) return;
    if (battleState.isThreePlayer && bey3?.id == null) return;

    int? resolvedWinnerId = explicitWinnerId;
    if (resolvedWinnerId == null) {
      if (battleState.isThreePlayer && bey3 != null) {
        final s1 = battleState.score1;
        final s2 = battleState.score2;
        final s3 = battleState.score3;
        if (s1 > s2 && s1 > s3) {
          resolvedWinnerId = id1;
        } else if (s2 > s1 && s2 > s3) {
          resolvedWinnerId = id2;
        } else if (s3 > s1 && s3 > s2) {
          resolvedWinnerId = bey3.id;
        }
      } else {
        if (battleState.score1 > battleState.score2) {
          resolvedWinnerId = id1;
        } else if (battleState.score2 > battleState.score1) {
          resolvedWinnerId = id2;
        }
      }
    }

    int countFinish(int playerNum, FinishType type) {
      var total = 0;
      for (final action in battleState.actionHistory) {
        if (action.playerNumber == playerNum && action.finishType == type) {
          total++;
        }
      }
      return total;
    }

    final record = BattleRecord(
      beyblade1Id: id1,
      beyblade2Id: id2,
      beyblade3Id: battleState.isThreePlayer ? bey3?.id : null,
      beyblade1Name: bey1.name,
      beyblade2Name: bey2.name,
      beyblade3Name: battleState.isThreePlayer ? bey3?.name : null,
      score1: battleState.score1,
      score2: battleState.score2,
      score3: battleState.isThreePlayer ? battleState.score3 : null,
      winnerId: resolvedWinnerId,
      timestamp: DateTime.now(),
      p1Spin: countFinish(1, FinishType.spin),
      p1Over: countFinish(1, FinishType.over),
      p1Burst: countFinish(1, FinishType.burst),
      p1Xtreme: countFinish(1, FinishType.xtreme),
      p2Spin: countFinish(2, FinishType.spin),
      p2Over: countFinish(2, FinishType.over),
      p2Burst: countFinish(2, FinishType.burst),
      p2Xtreme: countFinish(2, FinishType.xtreme),
      p3Spin: countFinish(3, FinishType.spin),
      p3Over: countFinish(3, FinishType.over),
      p3Burst: countFinish(3, FinishType.burst),
      p3Xtreme: countFinish(3, FinishType.xtreme),
    );

    await ref.read(battleHistoryProvider.notifier).recordBattle(record);
    ref.read(stadiumBattleProvider.notifier).resetScoreboard();

    if (context.mounted) {
      final winnerName = resolvedWinnerId == id1
          ? bey1.name
          : (resolvedWinnerId == id2
              ? bey2.name
              : (resolvedWinnerId == bey3?.id ? bey3?.name : null));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.surfaceElevated,
          behavior: SnackBarBehavior.floating,
          content: Text(
            winnerName != null
                ? 'Batalla guardada: victoria para $winnerName'
                : 'Batalla guardada en el historial.',
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }
  }

  Future<void> _showVictoryDialog({
    required BuildContext context,
    required WidgetRef ref,
    required Beyblade bey1,
    required Beyblade bey2,
    Beyblade? bey3,
    required StadiumBattleState battleState,
  }) async {
    final winnerId = battleState.leadingWinnerId;
    final winnerBey = winnerId == bey1.id
        ? bey1
        : (winnerId == bey2.id ? bey2 : (bey3 ?? bey1));
    final winnerColor = AppTheme.accentForBeyblade(winnerBey);
    final bey1Color = AppTheme.accentForBeyblade(bey1);
    final bey2Color = AppTheme.accentForBeyblade(bey2);
    final bey3Color =
        bey3 != null ? AppTheme.accentForBeyblade(bey3) : AppTheme.electricBlue;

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
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      _DialogScoreRow(
                        name: bey1.name,
                        score: battleState.score1,
                        isWinner: winnerId == bey1.id,
                        accentColor: bey1Color,
                      ),
                      const Divider(height: 14),
                      _DialogScoreRow(
                        name: bey2.name,
                        score: battleState.score2,
                        isWinner: winnerId == bey2.id,
                        accentColor: bey2Color,
                      ),
                      if (battleState.isThreePlayer && bey3 != null) ...<Widget>[
                        const Divider(height: 14),
                        _DialogScoreRow(
                          name: bey3.name,
                          score: battleState.score3,
                          isWinner: winnerId == bey3.id,
                          accentColor: bey3Color,
                        ),
                      ],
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
                foregroundColor: AppTheme.foregroundForColor(winnerColor),
              ),
              onPressed: () async {
                HapticFeedback.mediumImpact();
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
                await _saveCurrentBattle(
                  context: context,
                  ref: ref,
                  bey1: bey1,
                  bey2: bey2,
                  bey3: bey3,
                  battleState: battleState,
                  explicitWinnerId: winnerId,
                );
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
    final finishLeaders = ref.watch(topFinishLeadersProvider);

    ref.listen<StadiumBattleState>(stadiumBattleProvider, (previous, next) {
      if (next.hasReachedTarget &&
          !next.victoryDialogTriggered &&
          next.leadingWinnerId != null) {
        final beyblades = beybladesAsync.valueOrNull;
        if (beyblades == null) return;

        final bey1 = _findById(beyblades, next.beyblade1Id);
        final bey2 = _findById(beyblades, next.beyblade2Id);
        final bey3 =
            next.isThreePlayer ? _findById(beyblades, next.beyblade3Id) : null;
        if (bey1 == null || bey2 == null) return;
        if (next.isThreePlayer && bey3 == null) return;

        Future<void>.microtask(() {
          ref.read(stadiumBattleProvider.notifier).markVictoryDialogShown();
          if (context.mounted) {
            _showVictoryDialog(
              context: context,
              ref: ref,
              bey1: bey1,
              bey2: bey2,
              bey3: bey3,
              battleState: next,
            );
          }
        });
      }
    });

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 14,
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
            const SizedBox(width: 10),
            _PlayerCountToggle(
              playerCount: battleState.playerCount,
              onChanged: (count) {
                HapticFeedback.selectionClick();
                final list = beybladesAsync.valueOrNull ?? const <Beyblade>[];
                ref
                    .read(stadiumBattleProvider.notifier)
                    .setPlayerCount(count, list);
              },
            ),
          ],
        ),
        actions: <Widget>[
          IconButton(
            tooltip: battleState.isThreePlayer
                ? 'Rotar posiciones (1 → 2 → 3)'
                : 'Intercambiar lados',
            visualDensity: VisualDensity.compact,
            onPressed: !battleState.canFight
                ? null
                : () {
                    HapticFeedback.mediumImpact();
                    ref.read(stadiumBattleProvider.notifier).swapSides();
                  },
            icon: Icon(
              battleState.isThreePlayer
                  ? Icons.swap_vert_rounded
                  : Icons.swap_horiz_rounded,
              color: AppTheme.electricBlue,
              size: 22,
            ),
          ),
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
                const SizedBox(width: 4),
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
                  const SizedBox(width: 3),
                ],
              ],
            ),
          ),
        ],
      ),
      body: beybladesAsync.when(
        data: (beyblades) {
          final requiredCount = battleState.isThreePlayer ? 3 : 2;
          if (beyblades.length < requiredCount) {
            return _NotEnoughBeybladesView(
              requiredCount: requiredCount,
              canSwitchToTwoPlayers:
                  battleState.isThreePlayer && beyblades.length >= 2,
              onSwitchToTwoPlayers: () {
                ref
                    .read(stadiumBattleProvider.notifier)
                    .setPlayerCount(2, beyblades);
              },
            );
          }

          final valid1 = _findById(beyblades, battleState.beyblade1Id);
          final valid2 = _findById(beyblades, battleState.beyblade2Id);
          final valid3 = battleState.isThreePlayer
              ? _findById(beyblades, battleState.beyblade3Id)
              : null;

          final needsDefaultInit = valid1 == null ||
              valid2 == null ||
              valid1.id == valid2.id ||
              (battleState.isThreePlayer &&
                  (valid3 == null ||
                      valid3.id == valid1.id ||
                      valid3.id == valid2.id));

          if (needsDefaultInit) {
            Future<void>.microtask(() {
              ref
                  .read(stadiumBattleProvider.notifier)
                  .ensureDefaultSelection(beyblades);
            });
          }

          final bey1 = valid1 ?? beyblades[0];
          final bey2 =
              (valid2 != null && valid2.id != bey1.id) ? valid2 : beyblades[1];
          final bey3 = battleState.isThreePlayer
              ? ((valid3 != null &&
                      valid3.id != bey1.id &&
                      valid3.id != bey2.id)
                  ? valid3
                  : beyblades.firstWhere(
                      (b) => b.id != bey1.id && b.id != bey2.id,
                      orElse: () => beyblades.last,
                    ))
              : null;

          final bey1Accent = AppTheme.accentForBeyblade(bey1);
          final bey2Accent = AppTheme.accentForBeyblade(bey2);
          final bey3Accent = bey3 != null
              ? AppTheme.accentForBeyblade(bey3)
              : AppTheme.emeraldGreen;

          final lastAction = battleState.actionHistory.isNotEmpty
              ? battleState.actionHistory.last
              : null;

          final hasAnyScore = battleState.score1 > 0 ||
              battleState.score2 > 0 ||
              (battleState.isThreePlayer && battleState.score3 > 0);

          String lastPlayerName(int pNum) {
            if (pNum == 1) return bey1.name;
            if (pNum == 2) return bey2.name;
            return bey3?.name ?? 'Blader 3';
          }

          return SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isCompactHeight = constraints.maxHeight < 580;
                final isCompactWidth = constraints.maxWidth < 380;

                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        isCompactWidth ? 10 : 12,
                        isCompactHeight ? 4 : 6,
                        isCompactWidth ? 10 : 12,
                        isCompactHeight ? 8 : 10,
                      ),
                      child: Column(
                        children: <Widget>[
                      if (!battleState.isThreePlayer) ...<Widget>[
                        // Modo 2 Jugadores: Selectores superiores + 2 paneles lado a lado
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Expanded(
                                child: _BitBeastAvatarSelectorCard(
                                  playerLabel: 'BLADER 1',
                                  beyblade: bey1,
                                  accentColor: bey1Accent,
                                  isCompact: isCompactHeight,
                                  finishLeaders: finishLeaders,
                                  onTap: () => _openBitBeastPickerModal(
                                    context: context,
                                    playerNumber: 1,
                                    beyblades: beyblades,
                                    selectedId: bey1.id,
                                    excludedIds: <int>{
                                      if (bey2.id != null) bey2.id!,
                                    },
                                    onSelected: (id) {
                                      ref
                                          .read(stadiumBattleProvider.notifier)
                                          .selectBeybladeForPlayer(1, id);
                                    },
                                  ),
                                ),
                              ),
                              Center(
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 5),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.surface,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: AppTheme.borderSubtle,
                                      ),
                                    ),
                                    child: const Text(
                                      'VS',
                                      style: TextStyle(
                                        color: AppTheme.textMuted,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.7,
                                      ),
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
                                  finishLeaders: finishLeaders,
                                  onTap: () => _openBitBeastPickerModal(
                                    context: context,
                                    playerNumber: 2,
                                    beyblades: beyblades,
                                    selectedId: bey2.id,
                                    excludedIds: <int>{
                                      if (bey1.id != null) bey1.id!,
                                    },
                                    onSelected: (id) {
                                      ref
                                          .read(stadiumBattleProvider.notifier)
                                          .selectBeybladeForPlayer(2, id);
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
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
                      ] else if (bey3 != null) ...<Widget>[
                        // Modo 3 Jugadores: 3 paneles horizontales apilados sin overflow
                        Expanded(
                          child: Column(
                            children: <Widget>[
                              Expanded(
                                child: _ThreePlayerHorizontalPanel(
                                  playerNumber: 1,
                                  beyblade: bey1,
                                  score: battleState.score1,
                                  targetPoints: battleState.targetPoints,
                                  panelAccent: bey1Accent,
                                  onTapSelectBey: () =>
                                      _openBitBeastPickerModal(
                                    context: context,
                                    playerNumber: 1,
                                    beyblades: beyblades,
                                    selectedId: bey1.id,
                                    excludedIds: <int>{
                                      if (bey2.id != null) bey2.id!,
                                      if (bey3.id != null) bey3.id!,
                                    },
                                    onSelected: (id) {
                                      ref
                                          .read(stadiumBattleProvider.notifier)
                                          .selectBeybladeForPlayer(1, id);
                                    },
                                  ),
                                  onScoreFinish: (finishType) {
                                    HapticFeedback.mediumImpact();
                                    ref
                                        .read(stadiumBattleProvider.notifier)
                                        .addPoints(1, finishType);
                                  },
                                ),
                              ),
                              const SizedBox(height: 8),
                              Expanded(
                                child: _ThreePlayerHorizontalPanel(
                                  playerNumber: 2,
                                  beyblade: bey2,
                                  score: battleState.score2,
                                  targetPoints: battleState.targetPoints,
                                  panelAccent: bey2Accent,
                                  onTapSelectBey: () =>
                                      _openBitBeastPickerModal(
                                    context: context,
                                    playerNumber: 2,
                                    beyblades: beyblades,
                                    selectedId: bey2.id,
                                    excludedIds: <int>{
                                      if (bey1.id != null) bey1.id!,
                                      if (bey3.id != null) bey3.id!,
                                    },
                                    onSelected: (id) {
                                      ref
                                          .read(stadiumBattleProvider.notifier)
                                          .selectBeybladeForPlayer(2, id);
                                    },
                                  ),
                                  onScoreFinish: (finishType) {
                                    HapticFeedback.mediumImpact();
                                    ref
                                        .read(stadiumBattleProvider.notifier)
                                        .addPoints(2, finishType);
                                  },
                                ),
                              ),
                              const SizedBox(height: 8),
                              Expanded(
                                child: _ThreePlayerHorizontalPanel(
                                  playerNumber: 3,
                                  beyblade: bey3,
                                  score: battleState.score3,
                                  targetPoints: battleState.targetPoints,
                                  panelAccent: bey3Accent,
                                  onTapSelectBey: () =>
                                      _openBitBeastPickerModal(
                                    context: context,
                                    playerNumber: 3,
                                    beyblades: beyblades,
                                    selectedId: bey3.id,
                                    excludedIds: <int>{
                                      if (bey1.id != null) bey1.id!,
                                      if (bey2.id != null) bey2.id!,
                                    },
                                    onSelected: (id) {
                                      ref
                                          .read(stadiumBattleProvider.notifier)
                                          .selectBeybladeForPlayer(3, id);
                                    },
                                  ),
                                  onScoreFinish: (finishType) {
                                    HapticFeedback.mediumImpact();
                                    ref
                                        .read(stadiumBattleProvider.notifier)
                                        .addPoints(3, finishType);
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      SizedBox(height: isCompactHeight ? 6 : 8),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: isCompactHeight ? 7 : 9,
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
                                      'Último: ${lastPlayerName(lastAction.playerNumber)} (${lastAction.finishType.buttonLabel})',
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
                              const SizedBox(height: 6),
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
                                        vertical: 9,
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
                                        vertical: 9,
                                      ),
                                      visualDensity: VisualDensity.compact,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    onPressed: !hasAnyScore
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
                                if (hasAnyScore) ...<Widget>[
                                  const SizedBox(width: 8),
                                  FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppTheme.emeraldGreen,
                                      foregroundColor: const Color(0xFF031811),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 9,
                                      ),
                                      visualDensity: VisualDensity.compact,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    onPressed: () async {
                                      HapticFeedback.mediumImpact();
                                      await _saveCurrentBattle(
                                        context: context,
                                        ref: ref,
                                        bey1: bey1,
                                        bey2: bey2,
                                        bey3: bey3,
                                        battleState: battleState,
                                      );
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

class _PlayerCountToggle extends StatelessWidget {
  final int playerCount;
  final ValueChanged<int> onChanged;

  const _PlayerCountToggle({
    required this.playerCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _ModePill(
            label: '2J',
            tooltip: '2 Jugadores',
            isSelected: playerCount == 2,
            onTap: () => onChanged(2),
          ),
          const SizedBox(width: 2),
          _ModePill(
            label: '3J',
            tooltip: '3 Jugadores',
            isSelected: playerCount == 3,
            onTap: () => onChanged(3),
          ),
        ],
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  final String label;
  final String tooltip;
  final bool isSelected;
  final VoidCallback onTap;

  const _ModePill({
    required this.label,
    required this.tooltip,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: isSelected
                ? AppTheme.electricBlue.withValues(alpha: 0.22)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? AppTheme.electricBlue : Colors.transparent,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                playerIconFor(label),
                size: 13,
                color:
                    isSelected ? AppTheme.electricBlue : AppTheme.textSecondary,
              ),
              const SizedBox(width: 3),
              Text(
                label,
                style: TextStyle(
                  color: isSelected
                      ? AppTheme.electricBlue
                      : AppTheme.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData playerIconFor(String text) {
    return text == '3J' ? Icons.groups_rounded : Icons.people_alt_rounded;
  }
}

class _DialogScoreRow extends StatelessWidget {
  final String name;
  final int score;
  final bool isWinner;
  final Color accentColor;

  const _DialogScoreRow({
    required this.name,
    required this.score,
    required this.isWinner,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Expanded(
          child: Row(
            children: <Widget>[
              if (isWinner) ...<Widget>[
                Icon(
                  Icons.emoji_events_rounded,
                  size: 16,
                  color: accentColor,
                ),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  name,
                  style: TextStyle(
                    color: isWinner ? accentColor : AppTheme.textPrimary,
                    fontWeight: isWinner ? FontWeight.w800 : FontWeight.w600,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text(
          '$score pts',
          style: TextStyle(
            color: isWinner ? accentColor : AppTheme.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

class _ThreePlayerHorizontalPanel extends StatelessWidget {
  final int playerNumber;
  final Beyblade beyblade;
  final int score;
  final int targetPoints;
  final Color panelAccent;
  final VoidCallback onTapSelectBey;
  final ValueChanged<FinishType> onScoreFinish;

  const _ThreePlayerHorizontalPanel({
    required this.playerNumber,
    required this.beyblade,
    required this.score,
    required this.targetPoints,
    required this.panelAccent,
    required this.onTapSelectBey,
    required this.onScoreFinish,
  });

  @override
  Widget build(BuildContext context) {
    final lineColor = AppTheme.colorForLine(beyblade.line);
    final progress = (score / targetPoints).clamp(0.0, 1.0);
    final hasValidPhoto = beyblade.imagePath != null &&
        beyblade.imagePath!.trim().isNotEmpty &&
        File(beyblade.imagePath!).existsSync();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isVeryCompact = constraints.maxHeight < 128;

        return Container(
          padding: EdgeInsets.symmetric(
            horizontal: 10,
            vertical: isVeryCompact ? 6 : 8,
          ),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: panelAccent.withValues(alpha: 0.75),
              width: 1.5,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: panelAccent.withValues(alpha: 0.12),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              // Encabezado del jugador: Avatar + Nombre + Cambiar + Puntaje grande
              Expanded(
                child: Row(
                  children: <Widget>[
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: onTapSelectBey,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Container(
                            width: isVeryCompact ? 38 : 44,
                            height: isVeryCompact ? 38 : 44,
                            decoration: BoxDecoration(
                              color: panelAccent.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(
                                color: panelAccent,
                                width: 1.6,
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
                                      size: isVeryCompact ? 20 : 22,
                                    ),
                                  ),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ),
                    ),
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: onTapSelectBey,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Text(
                                  'BLADER $playerNumber',
                                  style: TextStyle(
                                    color: panelAccent,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                AppTheme.buildSpinBadge(beyblade.spinDirection),
                                const SizedBox(width: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: lineColor.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(
                                      color: lineColor.withValues(alpha: 0.5),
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
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.swap_horiz_rounded,
                                  size: 13,
                                  color: panelAccent,
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: <Widget>[
                                AppTheme.buildTypeIcon(
                                  beyblade.type,
                                  size: 13,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    beyblade.name,
                                    style: TextStyle(
                                      color: AppTheme.textPrimary,
                                      fontSize: isVeryCompact ? 13 : 14.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 3.5,
                                backgroundColor: AppTheme.background,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(panelAccent),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      constraints: const BoxConstraints(minWidth: 52),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: panelAccent.withValues(alpha: 0.5),
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '$score',
                          style: TextStyle(
                            color: panelAccent,
                            fontSize: isVeryCompact ? 26 : 32,
                            fontWeight: FontWeight.w900,
                            height: 1.0,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: isVeryCompact ? 4 : 6),
              // Fila de los 4 botones de victoria oficiales: +1 Spin, +2 Over, +2 Burst, +3 Xtreme
              Row(
                children: <Widget>[
                  Expanded(
                    child: _FinishActionButton(
                      label: FinishType.spin.buttonLabel,
                      accentColor: AppTheme.emeraldGreen,
                      minHeight: isVeryCompact ? 44 : 52,
                      verticalPadding: isVeryCompact ? 8 : 11,
                      fontSize: isVeryCompact ? 11.5 : 12.5,
                      onPressed: () => onScoreFinish(FinishType.spin),
                    ),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: _FinishActionButton(
                      label: FinishType.over.buttonLabel,
                      accentColor: AppTheme.electricBlue,
                      minHeight: isVeryCompact ? 44 : 52,
                      verticalPadding: isVeryCompact ? 8 : 11,
                      fontSize: isVeryCompact ? 11.5 : 12.5,
                      onPressed: () => onScoreFinish(FinishType.over),
                    ),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: _FinishActionButton(
                      label: FinishType.burst.buttonLabel,
                      accentColor: AppTheme.goldAccent,
                      minHeight: isVeryCompact ? 44 : 52,
                      verticalPadding: isVeryCompact ? 8 : 11,
                      fontSize: isVeryCompact ? 11.5 : 12.5,
                      onPressed: () => onScoreFinish(FinishType.burst),
                    ),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: _FinishActionButton(
                      label: FinishType.xtreme.buttonLabel,
                      accentColor: AppTheme.neonOrange,
                      minHeight: isVeryCompact ? 44 : 52,
                      verticalPadding: isVeryCompact ? 8 : 11,
                      fontSize: isVeryCompact ? 11.5 : 12.5,
                      onPressed: () => onScoreFinish(FinishType.xtreme),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BitBeastAvatarSelectorCard extends StatelessWidget {
  final String playerLabel;
  final Beyblade beyblade;
  final Color accentColor;
  final bool isCompact;
  final TopFinishLeadersSummary finishLeaders;
  final VoidCallback onTap;

  const _BitBeastAvatarSelectorCard({
    required this.playerLabel,
    required this.beyblade,
    required this.accentColor,
    required this.isCompact,
    required this.finishLeaders,
    required this.onTap,
  });

  List<Widget> _buildChampionMedals() {
    final beyId = beyblade.id;
    if (beyId == null) return const <Widget>[];

    final medals = <Widget>[];
    if (finishLeaders.topSpin.isLeader(beyId)) {
      medals.add(
        const _FinishChampionMedal(
          icon: Icons.cyclone_rounded,
          color: AppTheme.emeraldGreen,
          tooltip: 'Campeón Spin Finish',
        ),
      );
    }
    if (finishLeaders.topOver.isLeader(beyId)) {
      medals.add(
        const _FinishChampionMedal(
          icon: Icons.logout_rounded,
          color: Color(0xFF06B6D4),
          tooltip: 'Campeón Over Finish',
        ),
      );
    }
    if (finishLeaders.topBurst.isLeader(beyId)) {
      medals.add(
        const _FinishChampionMedal(
          icon: Icons.flare_rounded,
          color: AppTheme.goldAccent,
          tooltip: 'Campeón Burst Finish',
        ),
      );
    }
    if (finishLeaders.topXtreme.isLeader(beyId)) {
      medals.add(
        const _FinishChampionMedal(
          icon: Icons.bolt_rounded,
          color: AppTheme.neonOrange,
          tooltip: 'Campeón Xtreme Finish',
        ),
      );
    }
    return medals;
  }

  Widget _buildChampionMedalsSlot(List<Widget> medals) {
    if (medals.length <= 2) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          medals.first,
          if (medals.length == 2) ...<Widget>[
            const SizedBox(height: 3),
            medals[1],
          ],
        ],
      );
    }

    // 3 o 4 logros simultáneos: cuadrícula compacta 2x2
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            medals[0],
            const SizedBox(width: 3),
            medals[1],
          ],
        ),
        const SizedBox(height: 3),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            medals[2],
            if (medals.length > 3) ...<Widget>[
              const SizedBox(width: 3),
              medals[3],
            ],
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final lineColor = AppTheme.colorForLine(beyblade.line);
    final hasValidPhoto = beyblade.imagePath != null &&
        beyblade.imagePath!.trim().isNotEmpty &&
        File(beyblade.imagePath!).existsSync();
    final avatarSize = isCompact ? 42.0 : 50.0;
    final championMedals = _buildChampionMedals();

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
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        AppTheme.buildSpinBadge(beyblade.spinDirection),
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1.5,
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
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: <Widget>[
                        const Flexible(
                          child: Text(
                            'Cambiar',
                            style: TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 3),
                        Icon(
                          Icons.swap_horiz_rounded,
                          size: 14,
                          color: accentColor,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (championMedals.isNotEmpty) ...<Widget>[
                const SizedBox(width: 6),
                _buildChampionMedalsSlot(championMedals),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FinishChampionMedal extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String tooltip;

  const _FinishChampionMedal({
    required this.icon,
    required this.color,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Container(
        width: 19,
        height: 19,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.18),
          shape: BoxShape.circle,
          border: Border.all(
            color: color.withValues(alpha: 0.8),
            width: 1.1,
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: color.withValues(alpha: 0.25),
              blurRadius: 6,
            ),
          ],
        ),
        child: Center(
          child: Icon(
            icon,
            size: 11.5,
            color: color,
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
  final Set<int> excludedIds;
  final ValueChanged<int> onSelected;

  const _BitBeastPickerModal({
    required this.playerNumber,
    required this.beyblades,
    required this.selectedId,
    required this.excludedIds,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final availableBeyblades = beyblades
        .where((b) => b.id != null && !excludedIds.contains(b.id))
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
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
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

  String _formatBladeName() {
    final blade = beyblade.blade.trim();
    return blade.isNotEmpty ? blade : beyblade.name;
  }

  String _formatSecondaryParts() {
    final parts = <String>[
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
        final isTight = constraints.maxHeight < 330;
        final buttonMinHeight = isTight ? 46.0 : 56.0;
        final buttonVerticalPadding = isTight ? 10.0 : 14.0;
        final buttonSpacing = isTight ? 6.0 : 8.0;
        final buttonFontSize = isTight ? 13.5 : 15.0;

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
              AutoScrollMarqueeText(
                text: _formatBladeName(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: isTight ? 14.5 : 16.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 2),
              Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _formatSecondaryParts(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: isTight ? 13.5 : 15.5,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                  ),
                ),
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
                minHeight: buttonMinHeight,
                verticalPadding: buttonVerticalPadding,
                fontSize: buttonFontSize,
                onPressed: () => onScoreFinish(FinishType.spin),
              ),
              SizedBox(height: buttonSpacing),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _FinishActionButton(
                      label: FinishType.over.buttonLabel,
                      accentColor: AppTheme.electricBlue,
                      minHeight: buttonMinHeight,
                      verticalPadding: buttonVerticalPadding,
                      fontSize: isTight ? 12.5 : 13.5,
                      onPressed: () => onScoreFinish(FinishType.over),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _FinishActionButton(
                      label: FinishType.burst.buttonLabel,
                      accentColor: AppTheme.goldAccent,
                      minHeight: buttonMinHeight,
                      verticalPadding: buttonVerticalPadding,
                      fontSize: isTight ? 12.5 : 13.5,
                      onPressed: () => onScoreFinish(FinishType.burst),
                    ),
                  ),
                ],
              ),
              SizedBox(height: buttonSpacing),
              _FinishActionButton(
                label: FinishType.xtreme.buttonLabel,
                accentColor: AppTheme.neonOrange,
                minHeight: buttonMinHeight,
                verticalPadding: buttonVerticalPadding,
                fontSize: buttonFontSize,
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
  final double minHeight;
  final double verticalPadding;
  final double fontSize;
  final VoidCallback onPressed;

  const _FinishActionButton({
    required this.label,
    required this.accentColor,
    this.minHeight = 54,
    required this.verticalPadding,
    this.fontSize = 14.5,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Material(
        color: AppTheme.background,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: onPressed,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: 8,
              vertical: verticalPadding,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: accentColor.withValues(alpha: 0.7),
                width: 1.5,
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: accentColor.withValues(alpha: 0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: TextStyle(
                    color: accentColor,
                    fontSize: fontSize,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NotEnoughBeybladesView extends StatelessWidget {
  final int requiredCount;
  final bool canSwitchToTwoPlayers;
  final VoidCallback? onSwitchToTwoPlayers;

  const _NotEnoughBeybladesView({
    this.requiredCount = 2,
    this.canSwitchToTwoPlayers = false,
    this.onSwitchToTwoPlayers,
  });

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
              Text(
                'Se necesitan al menos $requiredCount Beyblades',
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Ve a la pestaña Garaje y registra $requiredCount o más Beyblades para iniciar un combate de $requiredCount jugadores.',
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13.5,
                ),
                textAlign: TextAlign.center,
              ),
              if (canSwitchToTwoPlayers && onSwitchToTwoPlayers != null) ...<
                  Widget>[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: onSwitchToTwoPlayers,
                  icon: const Icon(Icons.people_alt_rounded, size: 18),
                  label: const Text('Volver a Modo 2 Jugadores'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
