import 'dart:io';
import 'dart:math';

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

class ThreePlayerSlotConfig {
  final String playerName;
  final List<int> deckBeybladeIds;
  final int activeIndex;

  const ThreePlayerSlotConfig({
    required this.playerName,
    this.deckBeybladeIds = const <int>[],
    this.activeIndex = 0,
  });

  int? get activeBeybladeId {
    if (deckBeybladeIds.isEmpty) return null;
    final safeIdx = activeIndex.clamp(0, deckBeybladeIds.length - 1);
    return deckBeybladeIds[safeIdx];
  }

  ThreePlayerSlotConfig copyWith({
    String? playerName,
    List<int>? deckBeybladeIds,
    int? activeIndex,
  }) {
    return ThreePlayerSlotConfig(
      playerName: playerName ?? this.playerName,
      deckBeybladeIds: deckBeybladeIds ?? this.deckBeybladeIds,
      activeIndex: activeIndex ?? this.activeIndex,
    );
  }
}

class ScoreAction {
  final int playerNumber;
  final FinishType finishType;
  final int? scoringBeybladeId;
  final int? p1BeybladeId;
  final int? p2BeybladeId;
  final int? p3BeybladeId;

  const ScoreAction({
    required this.playerNumber,
    required this.finishType,
    this.scoringBeybladeId,
    this.p1BeybladeId,
    this.p2BeybladeId,
    this.p3BeybladeId,
  });
}

class StadiumBattleState {
  static const List<ThreePlayerSlotConfig> defaultThreePlayerDecks =
      <ThreePlayerSlotConfig>[
    ThreePlayerSlotConfig(playerName: 'Jugador 1'),
    ThreePlayerSlotConfig(playerName: 'Jugador 2'),
    ThreePlayerSlotConfig(playerName: 'Jugador 3'),
  ];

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
  final List<ThreePlayerSlotConfig> threePlayerDecks;
  final bool isThreePlayerConfigured;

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
    this.threePlayerDecks = defaultThreePlayerDecks,
    this.isThreePlayerConfigured = false,
  });

  bool get isThreePlayer => playerCount == 3;

  ThreePlayerSlotConfig deckForPlayer(int playerNumber) {
    final idx = (playerNumber - 1).clamp(0, 2);
    if (idx < threePlayerDecks.length) {
      return threePlayerDecks[idx];
    }
    return ThreePlayerSlotConfig(playerName: 'Jugador $playerNumber');
  }

  String playerNameFor(int playerNumber) {
    final raw = deckForPlayer(playerNumber).playerName.trim();
    return raw.isNotEmpty ? raw : 'Jugador $playerNumber';
  }

  bool get canFight {
    if (beyblade1Id == null || beyblade2Id == null) return false;
    if (isThreePlayer) {
      if (beyblade3Id == null) return false;
      // En modo Deck 3v3v3 dos jugadores distintos pueden compartir un Bey si el Garaje es pequeño.
      if (!isThreePlayerConfigured &&
          (beyblade1Id == beyblade2Id ||
              beyblade3Id == beyblade1Id ||
              beyblade3Id == beyblade2Id)) {
        return false;
      }
      return true;
    }
    if (beyblade1Id == beyblade2Id) return false;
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

  int? get leadingWinnerPlayerNumber {
    if (!hasReachedTarget) return null;
    if (isThreePlayer) {
      if (score1 >= targetPoints && score1 > score2 && score1 > score3) {
        return 1;
      }
      if (score2 >= targetPoints && score2 > score1 && score2 > score3) {
        return 2;
      }
      if (score3 >= targetPoints && score3 > score1 && score3 > score2) {
        return 3;
      }
      return null;
    } else {
      if (score1 >= targetPoints && score1 > score2) return 1;
      if (score2 >= targetPoints && score2 > score1) return 2;
      return null;
    }
  }

  int? get leadingWinnerId {
    final winnerPlayer = leadingWinnerPlayerNumber;
    if (winnerPlayer == 1) return beyblade1Id;
    if (winnerPlayer == 2) return beyblade2Id;
    if (winnerPlayer == 3) return beyblade3Id;
    return null;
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
    List<ThreePlayerSlotConfig>? threePlayerDecks,
    bool? isThreePlayerConfigured,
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
      threePlayerDecks: threePlayerDecks ?? this.threePlayerDecks,
      isThreePlayerConfigured:
          isThreePlayerConfigured ?? this.isThreePlayerConfigured,
    );
  }
}

class StadiumBattleNotifier extends Notifier<StadiumBattleState> {
  @override
  StadiumBattleState build() => const StadiumBattleState();

  List<int> _sanitizeDeckIds(
    List<int> existingDeck,
    List<int> validIds,
  ) {
    if (validIds.isEmpty) return const <int>[];
    final validSet = validIds.toSet();
    final cleaned = <int>[];
    for (final id in existingDeck) {
      if (validSet.contains(id) && !cleaned.contains(id)) {
        cleaned.add(id);
      }
      if (cleaned.length == 4) break;
    }
    return cleaned;
  }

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

  void applyThreePlayerSetup(List<ThreePlayerSlotConfig> decks) {
    if (decks.length != 3) return;
    final normalizedDecks = <ThreePlayerSlotConfig>[
      for (var i = 0; i < 3; i++)
        decks[i].copyWith(
          playerName: decks[i].playerName.trim().isNotEmpty
              ? decks[i].playerName.trim()
              : 'Jugador ${i + 1}',
          activeIndex: 0,
        ),
    ];

    state = state.copyWith(
      playerCount: 3,
      threePlayerDecks: normalizedDecks,
      isThreePlayerConfigured: true,
      beyblade1Id: normalizedDecks[0].activeBeybladeId,
      beyblade2Id: normalizedDecks[1].activeBeybladeId,
      beyblade3Id: normalizedDecks[2].activeBeybladeId,
      score1: 0,
      score2: 0,
      score3: 0,
      actionHistory: const <ScoreAction>[],
      victoryDialogTriggered: false,
    );
  }

  void setActiveDeckSlot(int playerNumber, int slotIndex) {
    if (playerNumber < 1 || playerNumber > 3) return;
    final idx = playerNumber - 1;
    if (idx >= state.threePlayerDecks.length) return;
    final currentDeck = state.threePlayerDecks[idx];
    if (currentDeck.deckBeybladeIds.isEmpty) return;

    final clampedSlot = slotIndex.clamp(0, currentDeck.deckBeybladeIds.length - 1);
    if (currentDeck.activeIndex == clampedSlot) return;

    final updatedDeck = currentDeck.copyWith(activeIndex: clampedSlot);
    final updatedDecks = List<ThreePlayerSlotConfig>.of(state.threePlayerDecks);
    updatedDecks[idx] = updatedDeck;

    final newActiveId = updatedDeck.activeBeybladeId;
    state = state.copyWith(
      threePlayerDecks: updatedDecks,
      beyblade1Id: playerNumber == 1 ? newActiveId : state.beyblade1Id,
      beyblade2Id: playerNumber == 2 ? newActiveId : state.beyblade2Id,
      beyblade3Id: playerNumber == 3 ? newActiveId : state.beyblade3Id,
    );
  }

  void ensureDefaultSelection(List<Beyblade> beyblades) {
    final validIds = beyblades.map((b) => b.id).whereType<int>().toList();
    if (validIds.length < 2) return;

    final validSet = validIds.toSet();

    if (state.isThreePlayer) {
      // No pre-rellenar mazos en 3J si el usuario aún no los ha configurado en el modal.
      if (!state.isThreePlayerConfigured) return;

      final sanitizedDecks = <ThreePlayerSlotConfig>[
        for (var i = 0; i < 3; i++)
          state.deckForPlayer(i + 1).copyWith(
                deckBeybladeIds: _sanitizeDeckIds(
                  state.deckForPlayer(i + 1).deckBeybladeIds,
                  validIds,
                ),
              ),
      ];

      final allNonEmpty =
          sanitizedDecks.every((d) => d.deckBeybladeIds.isNotEmpty);
      if (!allNonEmpty) {
        state = state.copyWith(
          isThreePlayerConfigured: false,
          threePlayerDecks: sanitizedDecks,
          clearBeyblade1: true,
          clearBeyblade2: true,
          clearBeyblade3: true,
        );
        return;
      }

      final id1 = sanitizedDecks[0].activeBeybladeId;
      final id2 = sanitizedDecks[1].activeBeybladeId;
      final id3 = sanitizedDecks[2].activeBeybladeId;

      final decksUnchanged = state.threePlayerDecks.length == 3 &&
          id1 == state.beyblade1Id &&
          id2 == state.beyblade2Id &&
          id3 == state.beyblade3Id &&
          state.threePlayerDecks[0].deckBeybladeIds.length ==
              sanitizedDecks[0].deckBeybladeIds.length &&
          state.threePlayerDecks[1].deckBeybladeIds.length ==
              sanitizedDecks[1].deckBeybladeIds.length &&
          state.threePlayerDecks[2].deckBeybladeIds.length ==
              sanitizedDecks[2].deckBeybladeIds.length;

      if (decksUnchanged) return;

      state = state.copyWith(
        threePlayerDecks: sanitizedDecks,
        beyblade1Id: id1,
        beyblade2Id: id2,
        beyblade3Id: id3,
      );
      return;
    }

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

    final scoringBeyId = playerNumber == 1
        ? state.beyblade1Id
        : (playerNumber == 2 ? state.beyblade2Id : state.beyblade3Id);

    final updatedHistory = <ScoreAction>[
      ...state.actionHistory,
      ScoreAction(
        playerNumber: playerNumber,
        finishType: finishType,
        scoringBeybladeId: scoringBeyId,
        p1BeybladeId: state.beyblade1Id,
        p2BeybladeId: state.beyblade2Id,
        p3BeybladeId: state.isThreePlayer ? state.beyblade3Id : null,
      ),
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
          scoringBeybladeId: action.scoringBeybladeId,
          p1BeybladeId: action.p2BeybladeId,
          p2BeybladeId: action.p1BeybladeId,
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
      // Rotación 1 -> 2 -> 3 -> 1 incluyendo mazos y nombres de jugador
      final rotatedActions = state.actionHistory.map((action) {
        final newPlayer = action.playerNumber == 1
            ? 2
            : (action.playerNumber == 2 ? 3 : 1);
        return ScoreAction(
          playerNumber: newPlayer,
          finishType: action.finishType,
          scoringBeybladeId: action.scoringBeybladeId,
          p1BeybladeId: action.p3BeybladeId,
          p2BeybladeId: action.p1BeybladeId,
          p3BeybladeId: action.p2BeybladeId,
        );
      }).toList();

      final d1 = state.deckForPlayer(1);
      final d2 = state.deckForPlayer(2);
      final d3 = state.deckForPlayer(3);

      state = state.copyWith(
        threePlayerDecks: <ThreePlayerSlotConfig>[d3, d1, d2],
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

  Future<void> _showThreePlayerSetupModal({
    required BuildContext context,
    required WidgetRef ref,
    required List<Beyblade> beyblades,
    required StadiumBattleState battleState,
  }) async {
    if (beyblades.length < 3) return;
    HapticFeedback.mediumImpact();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return _ThreePlayerSetupModal(
          beyblades: beyblades,
          initialDecks: battleState.threePlayerDecks,
          isAlreadyConfigured: battleState.isThreePlayerConfigured,
          onConfirm: (configuredDecks) {
            ref
                .read(stadiumBattleProvider.notifier)
                .applyThreePlayerSetup(configuredDecks);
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
    int? winningPlayerNumber;
    if (battleState.isThreePlayer && bey3 != null) {
      final s1 = battleState.score1;
      final s2 = battleState.score2;
      final s3 = battleState.score3;
      if (s1 > s2 && s1 > s3) {
        winningPlayerNumber = 1;
        resolvedWinnerId ??= id1;
      } else if (s2 > s1 && s2 > s3) {
        winningPlayerNumber = 2;
        resolvedWinnerId ??= id2;
      } else if (s3 > s1 && s3 > s2) {
        winningPlayerNumber = 3;
        resolvedWinnerId ??= bey3.id;
      }
    } else if (resolvedWinnerId == null) {
      if (battleState.score1 > battleState.score2) {
        winningPlayerNumber = 1;
        resolvedWinnerId = id1;
      } else if (battleState.score2 > battleState.score1) {
        winningPlayerNumber = 2;
        resolvedWinnerId = id2;
      }
    }

    int countFinishIn(List<ScoreAction> actions, int playerNum, FinishType type) {
      var total = 0;
      for (final action in actions) {
        if (action.playerNumber == playerNum && action.finishType == type) {
          total++;
        }
      }
      return total;
    }

    final historyNotifier = ref.read(battleHistoryProvider.notifier);
    final allBeyblades =
        ref.read(beybladeListProvider).valueOrNull ?? const <Beyblade>[];
    String resolveBeyName(int beyId, String fallback) {
      return _findById(allBeyblades, beyId)?.name ?? fallback;
    }

    if (battleState.isThreePlayer &&
        bey3 != null &&
        battleState.actionHistory.isNotEmpty) {
      // Agrupa finishes por el trío de Beyblades activos al momento de cada acción
      // para atribuir con precisión cada finish y combate al Beyblade exacto.
      final groupedActions = <String, List<ScoreAction>>{};
      final groupTrios = <String, (int, int, int)>{};
      final id3 = bey3.id!;

      for (final action in battleState.actionHistory) {
        final a1 = action.p1BeybladeId ?? id1;
        final a2 = action.p2BeybladeId ?? id2;
        final a3 = action.p3BeybladeId ?? id3;
        final key = '$a1-$a2-$a3';
        groupTrios[key] = (a1, a2, a3);
        groupedActions.putIfAbsent(key, () => <ScoreAction>[]).add(action);
      }

      if (groupedActions.length <= 1) {
        final onlyKey = groupedActions.keys.first;
        final trio = groupTrios[onlyKey]!;
        final actions = groupedActions[onlyKey]!;
        final finalWinnerId = winningPlayerNumber == 1
            ? trio.$1
            : (winningPlayerNumber == 2
                ? trio.$2
                : (winningPlayerNumber == 3 ? trio.$3 : resolvedWinnerId));

        final record = BattleRecord(
          beyblade1Id: trio.$1,
          beyblade2Id: trio.$2,
          beyblade3Id: trio.$3,
          beyblade1Name: resolveBeyName(trio.$1, bey1.name),
          beyblade2Name: resolveBeyName(trio.$2, bey2.name),
          beyblade3Name: resolveBeyName(trio.$3, bey3.name),
          score1: battleState.score1,
          score2: battleState.score2,
          score3: battleState.score3,
          winnerId: finalWinnerId,
          timestamp: DateTime.now(),
          p1Spin: countFinishIn(actions, 1, FinishType.spin),
          p1Over: countFinishIn(actions, 1, FinishType.over),
          p1Burst: countFinishIn(actions, 1, FinishType.burst),
          p1Xtreme: countFinishIn(actions, 1, FinishType.xtreme),
          p2Spin: countFinishIn(actions, 2, FinishType.spin),
          p2Over: countFinishIn(actions, 2, FinishType.over),
          p2Burst: countFinishIn(actions, 2, FinishType.burst),
          p2Xtreme: countFinishIn(actions, 2, FinishType.xtreme),
          p3Spin: countFinishIn(actions, 3, FinishType.spin),
          p3Over: countFinishIn(actions, 3, FinishType.over),
          p3Burst: countFinishIn(actions, 3, FinishType.burst),
          p3Xtreme: countFinishIn(actions, 3, FinishType.xtreme),
        );
        await historyNotifier.recordBattle(record);
      } else {
        final baseTime = DateTime.now();
        var offsetMs = 0;
        for (final entry in groupedActions.entries) {
          final trio = groupTrios[entry.key]!;
          final actions = entry.value;
          var g1 = 0;
          var g2 = 0;
          var g3 = 0;
          for (final act in actions) {
            if (act.playerNumber == 1) g1 += act.finishType.points;
            if (act.playerNumber == 2) g2 += act.finishType.points;
            if (act.playerNumber == 3) g3 += act.finishType.points;
          }

          int? groupWinnerId;
          if (g1 > g2 && g1 > g3) {
            groupWinnerId = trio.$1;
          } else if (g2 > g1 && g2 > g3) {
            groupWinnerId = trio.$2;
          } else if (g3 > g1 && g3 > g2) {
            groupWinnerId = trio.$3;
          }

          final record = BattleRecord(
            beyblade1Id: trio.$1,
            beyblade2Id: trio.$2,
            beyblade3Id: trio.$3,
            beyblade1Name: resolveBeyName(trio.$1, bey1.name),
            beyblade2Name: resolveBeyName(trio.$2, bey2.name),
            beyblade3Name: resolveBeyName(trio.$3, bey3.name),
            score1: g1,
            score2: g2,
            score3: g3,
            winnerId: groupWinnerId,
            timestamp: baseTime.add(Duration(milliseconds: offsetMs)),
            p1Spin: countFinishIn(actions, 1, FinishType.spin),
            p1Over: countFinishIn(actions, 1, FinishType.over),
            p1Burst: countFinishIn(actions, 1, FinishType.burst),
            p1Xtreme: countFinishIn(actions, 1, FinishType.xtreme),
            p2Spin: countFinishIn(actions, 2, FinishType.spin),
            p2Over: countFinishIn(actions, 2, FinishType.over),
            p2Burst: countFinishIn(actions, 2, FinishType.burst),
            p2Xtreme: countFinishIn(actions, 2, FinishType.xtreme),
            p3Spin: countFinishIn(actions, 3, FinishType.spin),
            p3Over: countFinishIn(actions, 3, FinishType.over),
            p3Burst: countFinishIn(actions, 3, FinishType.burst),
            p3Xtreme: countFinishIn(actions, 3, FinishType.xtreme),
          );
          await historyNotifier.recordBattle(record);
          offsetMs += 10;
        }
      }
    } else {
      final actions = battleState.actionHistory;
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
        p1Spin: countFinishIn(actions, 1, FinishType.spin),
        p1Over: countFinishIn(actions, 1, FinishType.over),
        p1Burst: countFinishIn(actions, 1, FinishType.burst),
        p1Xtreme: countFinishIn(actions, 1, FinishType.xtreme),
        p2Spin: countFinishIn(actions, 2, FinishType.spin),
        p2Over: countFinishIn(actions, 2, FinishType.over),
        p2Burst: countFinishIn(actions, 2, FinishType.burst),
        p2Xtreme: countFinishIn(actions, 2, FinishType.xtreme),
        p3Spin: countFinishIn(actions, 3, FinishType.spin),
        p3Over: countFinishIn(actions, 3, FinishType.over),
        p3Burst: countFinishIn(actions, 3, FinishType.burst),
        p3Xtreme: countFinishIn(actions, 3, FinishType.xtreme),
      );

      await historyNotifier.recordBattle(record);
    }

    ref.read(stadiumBattleProvider.notifier).resetScoreboard();

    if (context.mounted) {
      final String? winnerLabel;
      if (battleState.isThreePlayer && winningPlayerNumber != null) {
        winnerLabel = battleState.playerNameFor(winningPlayerNumber);
      } else {
        winnerLabel = resolvedWinnerId == id1
            ? bey1.name
            : (resolvedWinnerId == id2
                ? bey2.name
                : (resolvedWinnerId == bey3?.id ? bey3?.name : null));
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.surfaceElevated,
          behavior: SnackBarBehavior.floating,
          content: Text(
            winnerLabel != null
                ? 'Batalla guardada: victoria para $winnerLabel'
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
    final winnerPlayerNum = battleState.leadingWinnerPlayerNumber;
    final winnerId = battleState.leadingWinnerId;
    final winnerBey = winnerPlayerNum == 1
        ? bey1
        : (winnerPlayerNum == 2 ? bey2 : (bey3 ?? bey1));
    final winnerDisplayTitle = battleState.isThreePlayer && winnerPlayerNum != null
        ? '${battleState.playerNameFor(winnerPlayerNum)} (${winnerBey.name})'
        : winnerBey.name;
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
                  '$winnerDisplayTitle alcanzó la meta de ${battleState.targetPoints} puntos.',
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
                        name: battleState.isThreePlayer
                            ? '${battleState.playerNameFor(1)} • ${bey1.name}'
                            : bey1.name,
                        score: battleState.score1,
                        isWinner: winnerPlayerNum == 1,
                        accentColor: bey1Color,
                      ),
                      const Divider(height: 14),
                      _DialogScoreRow(
                        name: battleState.isThreePlayer
                            ? '${battleState.playerNameFor(2)} • ${bey2.name}'
                            : bey2.name,
                        score: battleState.score2,
                        isWinner: winnerPlayerNum == 2,
                        accentColor: bey2Color,
                      ),
                      if (battleState.isThreePlayer && bey3 != null) ...<Widget>[
                        const Divider(height: 14),
                        _DialogScoreRow(
                          name:
                              '${battleState.playerNameFor(3)} • ${bey3.name}',
                          score: battleState.score3,
                          isWinner: winnerPlayerNum == 3,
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
        titleSpacing: 10,
        title: Row(
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: Image.asset(
                AppTheme.appLogoAsset,
                width: 22,
                height: 22,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.bolt_rounded,
                  color: AppTheme.neonOrange,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 6),
            const Flexible(
              child: Text(
                'Estadio',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(width: 6),
            _PlayerCountToggle(
              playerCount: battleState.playerCount,
              onChanged: (count) {
                HapticFeedback.selectionClick();
                final list = beybladesAsync.valueOrNull ?? const <Beyblade>[];
                final shouldOpenSetup = count == 3 &&
                    !battleState.isThreePlayerConfigured &&
                    list.length >= 3;
                ref
                    .read(stadiumBattleProvider.notifier)
                    .setPlayerCount(count, list);
                if (shouldOpenSetup) {
                  Future<void>.microtask(() {
                    if (!context.mounted) return;
                    _showThreePlayerSetupModal(
                      context: context,
                      ref: ref,
                      beyblades: list,
                      battleState: ref.read(stadiumBattleProvider),
                    );
                  });
                }
              },
            ),
          ],
        ),
        actions: <Widget>[
          if (battleState.isThreePlayer)
            IconButton(
              tooltip: 'Configurar 3J (Nombres y Mazos)',
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
              onPressed: () {
                final list = beybladesAsync.valueOrNull ?? const <Beyblade>[];
                if (list.length < 3) return;
                _showThreePlayerSetupModal(
                  context: context,
                  ref: ref,
                  beyblades: list,
                  battleState: battleState,
                );
              },
              icon: const Icon(
                Icons.tune_rounded,
                color: AppTheme.neonOrange,
                size: 20,
              ),
            )
          else
            IconButton(
              tooltip: 'Intercambiar lados',
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
              onPressed: !battleState.canFight
                  ? null
                  : () {
                      HapticFeedback.mediumImpact();
                      ref.read(stadiumBattleProvider.notifier).swapSides();
                    },
              icon: const Icon(
                Icons.swap_horiz_rounded,
                color: AppTheme.electricBlue,
                size: 20,
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Text(
                    'META:',
                    style: TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(width: 3),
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
                    const SizedBox(width: 2.5),
                  ],
                ],
              ),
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

          final needsDefaultInit = !battleState.isThreePlayer
              ? (valid1 == null || valid2 == null || valid1.id == valid2.id)
              : (battleState.isThreePlayerConfigured &&
                  (valid1 == null || valid2 == null || valid3 == null));

          if (needsDefaultInit) {
            Future<void>.microtask(() {
              ref
                  .read(stadiumBattleProvider.notifier)
                  .ensureDefaultSelection(beyblades);
            });
          }

          final bey1 = valid1 ?? beyblades[0];
          final bey2 = valid2 != null &&
                  (battleState.isThreePlayer || valid2.id != bey1.id)
              ? valid2
              : beyblades[1];
          final bey3 = battleState.isThreePlayer
              ? (valid3 ??
                  beyblades.firstWhere(
                    (b) => b.id != bey1.id && b.id != bey2.id,
                    orElse: () => beyblades.last,
                  ))
              : null;

          List<Beyblade> resolveDeckBeyblades(int playerNumber, Beyblade fallbackActive) {
            final config = battleState.deckForPlayer(playerNumber);
            final resolved = <Beyblade>[];
            for (final id in config.deckBeybladeIds) {
              final found = _findById(beyblades, id);
              if (found != null) resolved.add(found);
            }
            if (resolved.isEmpty) {
              resolved.add(fallbackActive);
            }
            return resolved;
          }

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

          String lastPlayerName(ScoreAction action) {
            final pNum = action.playerNumber;
            if (battleState.isThreePlayer) {
              final pName = battleState.playerNameFor(pNum);
              final scoringBey = _findById(beyblades, action.scoringBeybladeId);
              if (scoringBey != null) {
                final shortBlade = scoringBey.blade.trim().isNotEmpty
                    ? scoringBey.blade.trim()
                    : scoringBey.name;
                return '$pName • $shortBlade';
              }
              return pName;
            }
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
                      ] else if (battleState.isThreePlayer &&
                          !battleState.isThreePlayerConfigured) ...<Widget>[
                        Expanded(
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: AppTheme.surface,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: AppTheme.neonOrange
                                      .withValues(alpha: 0.55),
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  const Icon(
                                    Icons.groups_rounded,
                                    color: AppTheme.neonOrange,
                                    size: 42,
                                  ),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'Configura tu Batalla 3J',
                                    style: TextStyle(
                                      color: AppTheme.textPrimary,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Asigna un nombre y elige de 1 a 4 Beyblades distintos por jugador (la misma cantidad para los 3).',
                                    style: TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontSize: 13,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 18),
                                  FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppTheme.neonOrange,
                                      foregroundColor: const Color(0xFF1A0900),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                        vertical: 12,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    onPressed: () => _showThreePlayerSetupModal(
                                      context: context,
                                      ref: ref,
                                      beyblades: beyblades,
                                      battleState: battleState,
                                    ),
                                    icon: const Icon(Icons.tune_rounded),
                                    label: const Text(
                                      'Configurar 3J',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ] else if (bey3 != null) ...<Widget>[
                        // Modo 3 Jugadores (Deck 3v3v3): 3 columnas limpias con micro-avatares
                        Expanded(
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: _ThreePlayerDeckColumn(
                                  playerName: battleState.playerNameFor(1),
                                  deckBeyblades: resolveDeckBeyblades(1, bey1),
                                  activeIndex: battleState.deckForPlayer(1).activeIndex,
                                  activeBeyblade: bey1,
                                  score: battleState.score1,
                                  targetPoints: battleState.targetPoints,
                                  panelAccent: bey1Accent,
                                  onSelectDeckSlot: (slotIndex) {
                                    HapticFeedback.selectionClick();
                                    ref
                                        .read(stadiumBattleProvider.notifier)
                                        .setActiveDeckSlot(1, slotIndex);
                                  },
                                  onScoreFinish: (finishType) {
                                    HapticFeedback.mediumImpact();
                                    ref
                                        .read(stadiumBattleProvider.notifier)
                                        .addPoints(1, finishType);
                                  },
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: _ThreePlayerDeckColumn(
                                  playerName: battleState.playerNameFor(2),
                                  deckBeyblades: resolveDeckBeyblades(2, bey2),
                                  activeIndex: battleState.deckForPlayer(2).activeIndex,
                                  activeBeyblade: bey2,
                                  score: battleState.score2,
                                  targetPoints: battleState.targetPoints,
                                  panelAccent: bey2Accent,
                                  onSelectDeckSlot: (slotIndex) {
                                    HapticFeedback.selectionClick();
                                    ref
                                        .read(stadiumBattleProvider.notifier)
                                        .setActiveDeckSlot(2, slotIndex);
                                  },
                                  onScoreFinish: (finishType) {
                                    HapticFeedback.mediumImpact();
                                    ref
                                        .read(stadiumBattleProvider.notifier)
                                        .addPoints(2, finishType);
                                  },
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: _ThreePlayerDeckColumn(
                                  playerName: battleState.playerNameFor(3),
                                  deckBeyblades: resolveDeckBeyblades(3, bey3),
                                  activeIndex: battleState.deckForPlayer(3).activeIndex,
                                  activeBeyblade: bey3,
                                  score: battleState.score3,
                                  targetPoints: battleState.targetPoints,
                                  panelAccent: bey3Accent,
                                  onSelectDeckSlot: (slotIndex) {
                                    HapticFeedback.selectionClick();
                                    ref
                                        .read(stadiumBattleProvider.notifier)
                                        .setActiveDeckSlot(3, slotIndex);
                                  },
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
                                      'Último: ${lastPlayerName(lastAction)} (${lastAction.finishType.buttonLabel})',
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

class _ThreePlayerDeckColumn extends StatelessWidget {
  final String playerName;
  final List<Beyblade> deckBeyblades;
  final int activeIndex;
  final Beyblade activeBeyblade;
  final int score;
  final int targetPoints;
  final Color panelAccent;
  final ValueChanged<int> onSelectDeckSlot;
  final ValueChanged<FinishType> onScoreFinish;

  const _ThreePlayerDeckColumn({
    required this.playerName,
    required this.deckBeyblades,
    required this.activeIndex,
    required this.activeBeyblade,
    required this.score,
    required this.targetPoints,
    required this.panelAccent,
    required this.onSelectDeckSlot,
    required this.onScoreFinish,
  });

  String _shortBladeName(Beyblade bey) {
    final blade = bey.blade.trim();
    return blade.isNotEmpty ? blade : bey.name;
  }

  Widget _buildBeyTile({
    required Beyblade bey,
    required int index,
    required bool isActive,
    required double iconSize,
    required double borderRadius,
  }) {
    final beyColor = AppTheme.accentForBeyblade(bey);
    final hasPhoto = bey.imagePath != null &&
        bey.imagePath!.trim().isNotEmpty &&
        File(bey.imagePath!).existsSync();

    return Tooltip(
      message: bey.name,
      child: GestureDetector(
        onTap: () => onSelectDeckSlot(index),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 160),
          opacity: isActive ? 1.0 : 0.42,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius),
              color: beyColor.withValues(alpha: isActive ? 0.22 : 0.12),
              border: Border.all(
                color: isActive ? panelAccent : AppTheme.borderSubtle,
                width: isActive ? 2.2 : 1.1,
              ),
              boxShadow: isActive
                  ? <BoxShadow>[
                      BoxShadow(
                        color: panelAccent.withValues(alpha: 0.42),
                        blurRadius: 10,
                      ),
                    ]
                  : null,
            ),
            clipBehavior: Clip.antiAlias,
            child: hasPhoto
                ? Image.file(
                    File(bey.imagePath!),
                    fit: BoxFit.cover,
                  )
                : Center(
                    child: AppTheme.buildTypeIcon(
                      bey.type,
                      size: iconSize,
                      color: beyColor,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildDynamicDeckVisual({
    required int safeActiveIdx,
    required bool isNarrow,
  }) {
    final count = deckBeyblades.length;
    if (count == 0) return const SizedBox.shrink();

    if (count == 1) {
      return Center(
        child: AspectRatio(
          aspectRatio: 1,
          child: _buildBeyTile(
            bey: deckBeyblades[0],
            index: 0,
            isActive: true,
            iconSize: isNarrow ? 34 : 42,
            borderRadius: 16,
          ),
        ),
      );
    }

    if (count == 2) {
      return Center(
        child: Row(
          children: <Widget>[
            Expanded(
              child: AspectRatio(
                aspectRatio: 1,
                child: _buildBeyTile(
                  bey: deckBeyblades[0],
                  index: 0,
                  isActive: safeActiveIdx == 0,
                  iconSize: isNarrow ? 22 : 26,
                  borderRadius: 12,
                ),
              ),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: AspectRatio(
                aspectRatio: 1,
                child: _buildBeyTile(
                  bey: deckBeyblades[1],
                  index: 1,
                  isActive: safeActiveIdx == 1,
                  iconSize: isNarrow ? 22 : 26,
                  borderRadius: 12,
                ),
              ),
            ),
          ],
        ),
      );
    }

    // 3 o 4 Beyblades: cuadrícula compacta 2x2 adaptable al espacio disponible
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Row(
            children: <Widget>[
              Expanded(
                child: _buildBeyTile(
                  bey: deckBeyblades[0],
                  index: 0,
                  isActive: safeActiveIdx == 0,
                  iconSize: isNarrow ? 18 : 22,
                  borderRadius: 10,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: _buildBeyTile(
                  bey: deckBeyblades[1],
                  index: 1,
                  isActive: safeActiveIdx == 1,
                  iconSize: isNarrow ? 18 : 22,
                  borderRadius: 10,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: count == 3
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    const Spacer(flex: 1),
                    Expanded(
                      flex: 2,
                      child: _buildBeyTile(
                        bey: deckBeyblades[2],
                        index: 2,
                        isActive: safeActiveIdx == 2,
                        iconSize: isNarrow ? 18 : 22,
                        borderRadius: 10,
                      ),
                    ),
                    const Spacer(flex: 1),
                  ],
                )
              : Row(
                  children: <Widget>[
                    Expanded(
                      child: _buildBeyTile(
                        bey: deckBeyblades[2],
                        index: 2,
                        isActive: safeActiveIdx == 2,
                        iconSize: isNarrow ? 18 : 22,
                        borderRadius: 10,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _buildBeyTile(
                        bey: deckBeyblades[3],
                        index: 3,
                        isActive: safeActiveIdx == 3,
                        iconSize: isNarrow ? 18 : 22,
                        borderRadius: 10,
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = (score / targetPoints).clamp(0.0, 1.0);
    final safeActiveIdx = deckBeyblades.isEmpty
        ? 0
        : activeIndex.clamp(0, deckBeyblades.length - 1);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isTightHeight = constraints.maxHeight < 420;
        final isNarrow = constraints.maxWidth < 118;
        final buttonMinHeight = isTightHeight ? 38.0 : 46.0;
        final buttonVerticalPad = isTightHeight ? 6.0 : 9.0;
        final buttonSpacing = isTightHeight ? 5.0 : 6.5;
        final buttonFontSize = isNarrow ? 11.0 : 12.0;

        return Container(
          padding: EdgeInsets.symmetric(
            horizontal: isNarrow ? 6 : 8,
            vertical: isTightHeight ? 7 : 9,
          ),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: panelAccent.withValues(alpha: 0.72),
              width: 1.4,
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // 1. Arriba: Nombre del Jugador
              Text(
                playerName,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: panelAccent,
                  fontSize: isNarrow ? 11.5 : 13,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.2,
                ),
              ),
              SizedBox(height: isTightHeight ? 5 : 7),
              // 2. Centro superior: Beyblades más grandes y dinámicos (1, 2 o 2x2)
              Expanded(
                child: _buildDynamicDeckVisual(
                  safeActiveIdx: safeActiveIdx,
                  isNarrow: isNarrow,
                ),
              ),
              SizedBox(height: isTightHeight ? 4 : 6),
              // Nombre corto del Blade activo
              AutoScrollMarqueeText(
                text: _shortBladeName(activeBeyblade),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: isNarrow ? 11 : 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 3.5,
                  backgroundColor: AppTheme.background,
                  valueColor: AlwaysStoppedAnimation<Color>(panelAccent),
                ),
              ),
              // 3. Debajo de los Beyblades: Marcador compacto y equilibrado
              Padding(
                padding: EdgeInsets.symmetric(vertical: isTightHeight ? 4 : 6),
                child: Center(
                  child: Text(
                    '$score',
                    style: TextStyle(
                      color: panelAccent,
                      fontSize: isTightHeight ? 30 : 36,
                      fontWeight: FontWeight.w900,
                      height: 1.0,
                      shadows: <Shadow>[
                        Shadow(
                          color: panelAccent.withValues(alpha: 0.38),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // 4. Abajo: Botones de puntos (+1 Spin, +2 Over, +2 Burst, +3 Xtreme)
              _FinishActionButton(
                label: FinishType.spin.buttonLabel,
                accentColor: AppTheme.emeraldGreen,
                minHeight: buttonMinHeight,
                verticalPadding: buttonVerticalPad,
                fontSize: buttonFontSize,
                onPressed: () => onScoreFinish(FinishType.spin),
              ),
              SizedBox(height: buttonSpacing),
              _FinishActionButton(
                label: FinishType.over.buttonLabel,
                accentColor: AppTheme.electricBlue,
                minHeight: buttonMinHeight,
                verticalPadding: buttonVerticalPad,
                fontSize: buttonFontSize,
                onPressed: () => onScoreFinish(FinishType.over),
              ),
              SizedBox(height: buttonSpacing),
              _FinishActionButton(
                label: FinishType.burst.buttonLabel,
                accentColor: AppTheme.goldAccent,
                minHeight: buttonMinHeight,
                verticalPadding: buttonVerticalPad,
                fontSize: buttonFontSize,
                onPressed: () => onScoreFinish(FinishType.burst),
              ),
              SizedBox(height: buttonSpacing),
              _FinishActionButton(
                label: FinishType.xtreme.buttonLabel,
                accentColor: AppTheme.neonOrange,
                minHeight: buttonMinHeight,
                verticalPadding: buttonVerticalPad,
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

class _ThreePlayerSetupDraftNotifier
    extends AutoDisposeNotifier<List<ThreePlayerSlotConfig>> {
  @override
  List<ThreePlayerSlotConfig> build() =>
      StadiumBattleState.defaultThreePlayerDecks;

  void initialize(
    List<ThreePlayerSlotConfig> initialDecks,
    List<Beyblade> allBeyblades, {
    required bool isAlreadyConfigured,
  }) {
    final validSet = allBeyblades.map((b) => b.id).whereType<int>().toSet();
    final usedAcrossAll = <int>{};

    final result = <ThreePlayerSlotConfig>[];
    for (var p = 0; p < 3; p++) {
      final base = p < initialDecks.length
          ? initialDecks[p]
          : ThreePlayerSlotConfig(playerName: 'Jugador ${p + 1}');

      if (!isAlreadyConfigured) {
        // Al abrir sin configurar, los espacios inician vacíos (sin pre-rellenar)
        result.add(
          base.copyWith(
            deckBeybladeIds: const <int>[],
            activeIndex: 0,
          ),
        );
        continue;
      }

      final cleaned = <int>[];
      for (final id in base.deckBeybladeIds) {
        if (validSet.contains(id) && !usedAcrossAll.contains(id)) {
          cleaned.add(id);
          usedAcrossAll.add(id);
        }
        if (cleaned.length == 4) break;
      }
      result.add(
        base.copyWith(
          deckBeybladeIds: cleaned,
          activeIndex: 0,
        ),
      );
    }
    state = result;
  }

  void setSlotBeyblade(int playerIdx, int slotIdx, int beybladeId) {
    if (playerIdx < 0 || playerIdx >= state.length) return;
    if (slotIdx < 0 || slotIdx >= 4) return;

    final current = state[playerIdx];
    final updatedDeck = List<int>.of(current.deckBeybladeIds);

    if (slotIdx < updatedDeck.length) {
      updatedDeck[slotIdx] = beybladeId;
    } else if (updatedDeck.length < 4) {
      updatedDeck.add(beybladeId);
    }

    final nextState = List<ThreePlayerSlotConfig>.of(state);
    nextState[playerIdx] = current.copyWith(deckBeybladeIds: updatedDeck);
    state = nextState;
  }

  void removeSlotBeyblade(int playerIdx, int slotIdx) {
    if (playerIdx < 0 || playerIdx >= state.length) return;
    final current = state[playerIdx];
    if (slotIdx < 0 || slotIdx >= current.deckBeybladeIds.length) return;

    final updatedDeck = List<int>.of(current.deckBeybladeIds)
      ..removeAt(slotIdx);
    final nextState = List<ThreePlayerSlotConfig>.of(state);
    nextState[playerIdx] = current.copyWith(deckBeybladeIds: updatedDeck);
    state = nextState;
  }

  void clearAllDecks() {
    state = <ThreePlayerSlotConfig>[
      for (var p = 0; p < state.length; p++)
        state[p].copyWith(
          deckBeybladeIds: const <int>[],
          activeIndex: 0,
        ),
    ];
  }

  void randomizePlayerDeck(int playerIdx, List<Beyblade> allBeyblades) {
    if (playerIdx < 0 || playerIdx >= state.length) return;

    final usedByOthers = <int>{};
    var suggestedCount = 0;
    for (var p = 0; p < state.length; p++) {
      if (p == playerIdx) continue;
      usedByOthers.addAll(state[p].deckBeybladeIds);
      if (state[p].deckBeybladeIds.isNotEmpty && suggestedCount == 0) {
        suggestedCount = state[p].deckBeybladeIds.length;
      }
    }

    final available = allBeyblades
        .map((b) => b.id)
        .whereType<int>()
        .where((id) => !usedByOthers.contains(id))
        .toList();
    if (available.isEmpty) return;

    final int targetCount =
        (suggestedCount > 0 ? suggestedCount : min(3, available.length))
            .clamp(1, min(4, available.length))
            .toInt();

    final random = Random();
    available.shuffle(random);
    final chosen = available.take(targetCount).toList();

    final nextState = List<ThreePlayerSlotConfig>.of(state);
    nextState[playerIdx] = state[playerIdx].copyWith(deckBeybladeIds: chosen);
    state = nextState;
  }

  void randomizeAllDecks(List<Beyblade> allBeyblades) {
    final validIds = allBeyblades.map((b) => b.id).whereType<int>().toList();
    if (validIds.length < 3) return;

    // Reparte exactamente la misma cantidad por jugador (1 a 4) sin ningún duplicado global
    final maxPerPlayer = (validIds.length ~/ 3).clamp(1, 4);
    final perPlayer = min(3, maxPerPlayer);

    final random = Random();
    final pool = List<int>.of(validIds)..shuffle(random);
    final nextState = List<ThreePlayerSlotConfig>.of(state);

    for (var p = 0; p < 3; p++) {
      nextState[p] = state[p].copyWith(
        deckBeybladeIds: pool.sublist(p * perPlayer, (p + 1) * perPlayer),
        activeIndex: 0,
      );
    }
    state = nextState;
  }
}

final _threePlayerSetupDraftProvider = NotifierProvider.autoDispose<
    _ThreePlayerSetupDraftNotifier, List<ThreePlayerSlotConfig>>(
  _ThreePlayerSetupDraftNotifier.new,
);

class _ThreePlayerSetupModal extends ConsumerStatefulWidget {
  final List<Beyblade> beyblades;
  final List<ThreePlayerSlotConfig> initialDecks;
  final bool isAlreadyConfigured;
  final ValueChanged<List<ThreePlayerSlotConfig>> onConfirm;

  const _ThreePlayerSetupModal({
    required this.beyblades,
    required this.initialDecks,
    required this.isAlreadyConfigured,
    required this.onConfirm,
  });

  @override
  ConsumerState<_ThreePlayerSetupModal> createState() =>
      _ThreePlayerSetupModalState();
}

class _ThreePlayerSetupModalState
    extends ConsumerState<_ThreePlayerSetupModal> {
  late final List<TextEditingController> _nameControllers;

  static const List<Color> _playerColors = <Color>[
    AppTheme.electricBlue,
    AppTheme.neonOrange,
    AppTheme.emeraldGreen,
  ];

  @override
  void initState() {
    super.initState();
    _nameControllers = List<TextEditingController>.generate(3, (i) {
      final initialName = i < widget.initialDecks.length &&
              widget.initialDecks[i].playerName.trim().isNotEmpty
          ? widget.initialDecks[i].playerName.trim()
          : 'Jugador ${i + 1}';
      return TextEditingController(text: initialName);
    });

    Future<void>.microtask(() {
      if (!mounted) return;
      ref.read(_threePlayerSetupDraftProvider.notifier).initialize(
            widget.initialDecks,
            widget.beyblades,
            isAlreadyConfigured: widget.isAlreadyConfigured,
          );
    });
  }

  @override
  void dispose() {
    for (final controller in _nameControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Beyblade? _findBey(int? id) {
    if (id == null) return null;
    for (final bey in widget.beyblades) {
      if (bey.id == id) return bey;
    }
    return null;
  }

  Future<void> _pickSlotBeyblade({
    required int playerIdx,
    required int slotIdx,
    required List<ThreePlayerSlotConfig> allDraftDecks,
  }) async {
    HapticFeedback.selectionClick();
    final currentDeck = allDraftDecks[playerIdx].deckBeybladeIds;
    final selectedId = slotIdx < currentDeck.length ? currentDeck[slotIdx] : null;

    // Sin duplicados: excluye cualquier Beyblade ya seleccionado en cualquier slot de cualquier jugador
    final globalExcludedIds = <int>{};
    for (var p = 0; p < allDraftDecks.length; p++) {
      final deck = allDraftDecks[p].deckBeybladeIds;
      for (var s = 0; s < deck.length; s++) {
        if (p == playerIdx && s == slotIdx) continue;
        globalExcludedIds.add(deck[s]);
      }
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppTheme.surface,
      builder: (pickerContext) {
        return _BitBeastPickerModal(
          playerNumber: playerIdx + 1,
          beyblades: widget.beyblades,
          selectedId: selectedId,
          excludedIds: globalExcludedIds,
          onSelected: (chosenId) {
            ref
                .read(_threePlayerSetupDraftProvider.notifier)
                .setSlotBeyblade(playerIdx, slotIdx, chosenId);
            Navigator.of(pickerContext).pop();
          },
        );
      },
    );
  }

  void _confirmAndStart() {
    final currentDraft = ref.read(_threePlayerSetupDraftProvider);
    final c1 = currentDraft[0].deckBeybladeIds.length;
    final c2 = currentDraft[1].deckBeybladeIds.length;
    final c3 = currentDraft[2].deckBeybladeIds.length;

    if (c1 < 1 || c2 < 1 || c3 < 1 || c1 != c2 || c2 != c3) {
      HapticFeedback.vibrate();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
          content: Text(
            'Los 3 jugadores deben tener la misma cantidad de Beyblades (1 a 4 cada uno). Actual: J1($c1), J2($c2), J3($c3).',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
      return;
    }

    final configured = <ThreePlayerSlotConfig>[
      for (var i = 0; i < 3; i++)
        currentDraft[i].copyWith(
          playerName: _nameControllers[i].text.trim().isNotEmpty
              ? _nameControllers[i].text.trim()
              : 'Jugador ${i + 1}',
          activeIndex: 0,
        ),
    ];
    HapticFeedback.heavyImpact();
    widget.onConfirm(configured);
  }

  @override
  Widget build(BuildContext context) {
    final draftDecks = ref.watch(_threePlayerSetupDraftProvider);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final c1 = draftDecks[0].deckBeybladeIds.length;
    final c2 = draftDecks[1].deckBeybladeIds.length;
    final c3 = draftDecks[2].deckBeybladeIds.length;
    final isCountsValid = c1 >= 1 && c1 <= 4 && c1 == c2 && c2 == c3;
    final hasAnySelected = c1 > 0 || c2 > 0 || c3 > 0;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.88,
      minChildSize: 0.58,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, bottomInset + 16),
          child: Column(
            children: <Widget>[
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.borderSubtle,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Configurar Batalla 3J',
                          style: TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Elige de 1 a 4 Beyblades distintos por jugador',
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (hasAnySelected)
                    IconButton(
                      tooltip: 'Limpiar todos los espacios',
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        ref
                            .read(_threePlayerSetupDraftProvider.notifier)
                            .clearAllDecks();
                      },
                      icon: const Icon(
                        Icons.delete_sweep_rounded,
                        color: AppTheme.textMuted,
                        size: 20,
                      ),
                    ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.electricBlue,
                      side: BorderSide(
                        color: AppTheme.electricBlue.withValues(alpha: 0.5),
                      ),
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                    ),
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      ref
                          .read(_threePlayerSetupDraftProvider.notifier)
                          .randomizeAllDecks(widget.beyblades);
                    },
                    icon: const Icon(Icons.shuffle_rounded, size: 15),
                    label: const Text(
                      'Aleatorio',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppTheme.textSecondary,
                    ),
                    tooltip: 'Cerrar',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  child: Column(
                    children: List<Widget>.generate(3, (pIdx) {
                      final playerColor = _playerColors[pIdx];
                      final deckIds = pIdx < draftDecks.length
                          ? draftDecks[pIdx].deckBeybladeIds
                          : const <int>[];
                      // Progresivo: muestra 1 vacío inicialmente, luego +1 hasta máximo 4
                      final visibleSlots = (deckIds.length + 1).clamp(1, 4);

                      return Padding(
                        padding: EdgeInsets.only(bottom: pIdx < 2 ? 12 : 4),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.background,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: playerColor.withValues(alpha: 0.55),
                              width: 1.2,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          playerColor.withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'J${pIdx + 1}',
                                      style: TextStyle(
                                        color: playerColor,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: _nameControllers[pIdx],
                                      textCapitalization:
                                          TextCapitalization.words,
                                      style: const TextStyle(
                                        color: AppTheme.textPrimary,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                      ),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 8,
                                        ),
                                        hintText: 'Jugador ${pIdx + 1}',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${deckIds.length}/4',
                                    style: TextStyle(
                                      color: deckIds.isNotEmpty
                                          ? playerColor
                                          : AppTheme.textMuted,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip:
                                        'Llenar mazo aleatorio para J${pIdx + 1}',
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () {
                                      HapticFeedback.selectionClick();
                                      ref
                                          .read(_threePlayerSetupDraftProvider
                                              .notifier)
                                          .randomizePlayerDeck(
                                            pIdx,
                                            widget.beyblades,
                                          );
                                    },
                                    icon: Icon(
                                      Icons.shuffle_rounded,
                                      size: 18,
                                      color: playerColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: List<Widget>.generate(visibleSlots,
                                    (slotIdx) {
                                  final beyId = slotIdx < deckIds.length
                                      ? deckIds[slotIdx]
                                      : null;
                                  final bey = _findBey(beyId);
                                  final beyColor = bey != null
                                      ? AppTheme.accentForBeyblade(bey)
                                      : AppTheme.borderSubtle;
                                  final hasPhoto = bey != null &&
                                      bey.imagePath != null &&
                                      bey.imagePath!.trim().isNotEmpty &&
                                      File(bey.imagePath!).existsSync();
                                  final shortBlade = bey == null
                                      ? 'Elegir'
                                      : (bey.blade.trim().isNotEmpty
                                          ? bey.blade.trim()
                                          : bey.name);

                                  return Expanded(
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                        right: slotIdx < visibleSlots - 1
                                            ? 6
                                            : 0,
                                      ),
                                      child: Stack(
                                        children: <Widget>[
                                          Material(
                                            color: AppTheme.surface,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            child: InkWell(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              onTap: () => _pickSlotBeyblade(
                                                playerIdx: pIdx,
                                                slotIdx: slotIdx,
                                                allDraftDecks: draftDecks,
                                              ),
                                              child: Container(
                                                width: double.infinity,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 5,
                                                  vertical: 8,
                                                ),
                                                decoration: BoxDecoration(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  border: Border.all(
                                                    color: bey != null
                                                        ? beyColor.withValues(
                                                            alpha: 0.65,
                                                          )
                                                        : AppTheme.borderSubtle,
                                                    style: BorderStyle.solid,
                                                  ),
                                                ),
                                                child: Column(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: <Widget>[
                                                    Container(
                                                      width: 36,
                                                      height: 36,
                                                      decoration: BoxDecoration(
                                                        shape: BoxShape.circle,
                                                        color: bey != null
                                                            ? beyColor
                                                                .withValues(
                                                                alpha: 0.16,
                                                              )
                                                            : AppTheme
                                                                .background,
                                                        border: Border.all(
                                                          color: beyColor,
                                                          width: 1.5,
                                                        ),
                                                      ),
                                                      clipBehavior:
                                                          Clip.antiAlias,
                                                      child: hasPhoto
                                                          ? Image.file(
                                                              File(bey
                                                                  .imagePath!),
                                                              fit: BoxFit.cover,
                                                            )
                                                          : Center(
                                                              child: bey != null
                                                                  ? AppTheme
                                                                      .buildTypeIcon(
                                                                      bey.type,
                                                                      size: 18,
                                                                      color:
                                                                          beyColor,
                                                                    )
                                                                  : const Icon(
                                                                      Icons
                                                                          .add_rounded,
                                                                      size: 18,
                                                                      color: AppTheme
                                                                          .textMuted,
                                                                    ),
                                                            ),
                                                    ),
                                                    const SizedBox(height: 5),
                                                    Text(
                                                      shortBlade,
                                                      textAlign:
                                                          TextAlign.center,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        color: bey != null
                                                            ? AppTheme
                                                                .textPrimary
                                                            : AppTheme
                                                                .textMuted,
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 1),
                                                    Text(
                                                      'Slot ${slotIdx + 1}',
                                                      style: const TextStyle(
                                                        color:
                                                            AppTheme.textMuted,
                                                        fontSize: 9,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                          if (bey != null)
                                            Positioned(
                                              top: 3,
                                              right: 3,
                                              child: GestureDetector(
                                                onTap: () {
                                                  HapticFeedback
                                                      .selectionClick();
                                                  ref
                                                      .read(
                                                        _threePlayerSetupDraftProvider
                                                            .notifier,
                                                      )
                                                      .removeSlotBeyblade(
                                                        pIdx,
                                                        slotIdx,
                                                      );
                                                },
                                                child: Container(
                                                  width: 18,
                                                  height: 18,
                                                  decoration: BoxDecoration(
                                                    color: AppTheme.background
                                                        .withValues(
                                                      alpha: 0.9,
                                                    ),
                                                    shape: BoxShape.circle,
                                                    border: Border.all(
                                                      color:
                                                          AppTheme.borderSubtle,
                                                    ),
                                                  ),
                                                  child: const Icon(
                                                    Icons.close_rounded,
                                                    size: 11,
                                                    color:
                                                        AppTheme.textSecondary,
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // Indicador en vivo de validación de cantidad igual por jugador
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: (isCountsValid
                          ? AppTheme.emeraldGreen
                          : AppTheme.goldAccent)
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: (isCountsValid
                            ? AppTheme.emeraldGreen
                            : AppTheme.goldAccent)
                        .withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      isCountsValid
                          ? Icons.check_circle_rounded
                          : Icons.info_outline_rounded,
                      size: 16,
                      color: isCountsValid
                          ? AppTheme.emeraldGreen
                          : AppTheme.goldAccent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isCountsValid
                            ? 'Listo: $c1 ${c1 == 1 ? "Beyblade" : "Beyblades"} por jugador.'
                            : 'Los 3 jugadores deben tener la misma cantidad (1 a 4). Actual: J1($c1) • J2($c2) • J3($c3)',
                        style: TextStyle(
                          color: isCountsValid
                              ? AppTheme.emeraldGreen
                              : AppTheme.goldAccent,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: isCountsValid
                        ? AppTheme.electricBlue
                        : AppTheme.borderSubtle,
                    foregroundColor: isCountsValid
                        ? const Color(0xFF04131A)
                        : AppTheme.textMuted,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _confirmAndStart,
                  icon: const Icon(Icons.play_arrow_rounded, size: 22),
                  label: const Text(
                    'Iniciar Batalla 3J',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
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
                child: availableBeyblades.isEmpty
                    ? Center(
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppTheme.background,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppTheme.borderSubtle),
                          ),
                          child: const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                Icons.block_rounded,
                                color: AppTheme.textMuted,
                                size: 32,
                              ),
                              SizedBox(height: 10),
                              Text(
                                'No hay más Beyblades disponibles',
                                style: TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Todos los Beyblades del Garaje ya están asignados en esta partida.',
                                style: TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 12,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      )
                    : GridView.builder(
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
