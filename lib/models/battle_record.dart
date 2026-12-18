import 'dart:convert';

class PlayerFinishBreakdown {
  final int spinCount;
  final int overCount;
  final int burstCount;
  final int xtremeCount;

  const PlayerFinishBreakdown({
    this.spinCount = 0,
    this.overCount = 0,
    this.burstCount = 0,
    this.xtremeCount = 0,
  });

  int get totalFinishes => spinCount + overCount + burstCount + xtremeCount;

  PlayerFinishBreakdown operator +(PlayerFinishBreakdown other) {
    return PlayerFinishBreakdown(
      spinCount: spinCount + other.spinCount,
      overCount: overCount + other.overCount,
      burstCount: burstCount + other.burstCount,
      xtremeCount: xtremeCount + other.xtremeCount,
    );
  }

  Map<String, Object?> toShortJson() => <String, Object?>{
        's': spinCount,
        'o': overCount,
        'b': burstCount,
        'x': xtremeCount,
      };

  factory PlayerFinishBreakdown.fromShortJson(Map<String, Object?> map) {
    int readInt(Object? raw) {
      if (raw is int) return raw;
      if (raw is num) return raw.toInt();
      if (raw is String) return int.tryParse(raw) ?? 0;
      return 0;
    }

    return PlayerFinishBreakdown(
      spinCount: readInt(map['s']),
      overCount: readInt(map['o']),
      burstCount: readInt(map['b']),
      xtremeCount: readInt(map['x']),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PlayerFinishBreakdown &&
        other.spinCount == spinCount &&
        other.overCount == overCount &&
        other.burstCount == burstCount &&
        other.xtremeCount == xtremeCount;
  }

  @override
  int get hashCode => Object.hash(spinCount, overCount, burstCount, xtremeCount);
}

class BattleRecord {
  final int? id;
  final int beyblade1Id;
  final int beyblade2Id;
  final int? beyblade3Id;
  final String beyblade1Name;
  final String beyblade2Name;
  final String? beyblade3Name;
  final int score1;
  final int score2;
  final int? score3;
  final int? winnerId;
  final DateTime timestamp;

  // Finishes logrados por cada jugador en esta batalla
  final int p1Spin;
  final int p1Over;
  final int p1Burst;
  final int p1Xtreme;

  final int p2Spin;
  final int p2Over;
  final int p2Burst;
  final int p2Xtreme;

  final int p3Spin;
  final int p3Over;
  final int p3Burst;
  final int p3Xtreme;

  // Metadatos opcionales de partidas 3J por equipos (retrocompatibles)
  final int? targetScore;
  final String? player1Name;
  final String? player2Name;
  final String? player3Name;
  final List<int> team1BeybladeIds;
  final List<int> team2BeybladeIds;
  final List<int> team3BeybladeIds;
  final List<String> team1BeybladeNames;
  final List<String> team2BeybladeNames;
  final List<String> team3BeybladeNames;
  final Map<int, PlayerFinishBreakdown> beybladeFinishes;

  const BattleRecord({
    this.id,
    required this.beyblade1Id,
    required this.beyblade2Id,
    this.beyblade3Id,
    required this.beyblade1Name,
    required this.beyblade2Name,
    this.beyblade3Name,
    required this.score1,
    required this.score2,
    this.score3,
    this.winnerId,
    required this.timestamp,
    this.p1Spin = 0,
    this.p1Over = 0,
    this.p1Burst = 0,
    this.p1Xtreme = 0,
    this.p2Spin = 0,
    this.p2Over = 0,
    this.p2Burst = 0,
    this.p2Xtreme = 0,
    this.p3Spin = 0,
    this.p3Over = 0,
    this.p3Burst = 0,
    this.p3Xtreme = 0,
    this.targetScore,
    this.player1Name,
    this.player2Name,
    this.player3Name,
    this.team1BeybladeIds = const <int>[],
    this.team2BeybladeIds = const <int>[],
    this.team3BeybladeIds = const <int>[],
    this.team1BeybladeNames = const <String>[],
    this.team2BeybladeNames = const <String>[],
    this.team3BeybladeNames = const <String>[],
    this.beybladeFinishes = const <int, PlayerFinishBreakdown>{},
  });

  bool get isThreePlayer =>
      beyblade3Id != null &&
      beyblade3Name != null &&
      beyblade3Name!.trim().isNotEmpty;

  bool get hasThreePlayerTeamData =>
      isThreePlayer &&
      (team1BeybladeIds.isNotEmpty ||
          team2BeybladeIds.isNotEmpty ||
          team3BeybladeIds.isNotEmpty);

  List<int> teamIdsForPlayer(int playerNumber) {
    if (playerNumber == 1) {
      return team1BeybladeIds.isNotEmpty
          ? team1BeybladeIds
          : <int>[beyblade1Id];
    }
    if (playerNumber == 2) {
      return team2BeybladeIds.isNotEmpty
          ? team2BeybladeIds
          : <int>[beyblade2Id];
    }
    if (playerNumber == 3 && isThreePlayer) {
      return team3BeybladeIds.isNotEmpty
          ? team3BeybladeIds
          : (beyblade3Id != null ? <int>[beyblade3Id!] : const <int>[]);
    }
    return const <int>[];
  }

  List<String> teamNamesForPlayer(int playerNumber) {
    if (playerNumber == 1) {
      return team1BeybladeNames.isNotEmpty
          ? team1BeybladeNames
          : <String>[beyblade1Name];
    }
    if (playerNumber == 2) {
      return team2BeybladeNames.isNotEmpty
          ? team2BeybladeNames
          : <String>[beyblade2Name];
    }
    if (playerNumber == 3 && isThreePlayer) {
      return team3BeybladeNames.isNotEmpty
          ? team3BeybladeNames
          : (beyblade3Name != null ? <String>[beyblade3Name!] : const <String>[]);
    }
    return const <String>[];
  }

  String displayPlayerName(int playerNumber) {
    if (playerNumber == 1) {
      final p = player1Name?.trim();
      return (p != null && p.isNotEmpty) ? p : beyblade1Name;
    }
    if (playerNumber == 2) {
      final p = player2Name?.trim();
      return (p != null && p.isNotEmpty) ? p : beyblade2Name;
    }
    final p = player3Name?.trim();
    return (p != null && p.isNotEmpty) ? p : (beyblade3Name ?? 'Jugador 3');
  }

  Set<int> get allParticipantBeybladeIds {
    final ids = <int>{
      ...teamIdsForPlayer(1),
      ...teamIdsForPlayer(2),
      if (isThreePlayer) ...teamIdsForPlayer(3),
    };
    return ids;
  }

  bool involvesBeyblade(int beybladeId) {
    return allParticipantBeybladeIds.contains(beybladeId);
  }

  bool involvesBoth(int firstId, int secondId) {
    return involvesBeyblade(firstId) && involvesBeyblade(secondId);
  }

  Map<int, PlayerFinishBreakdown> get resolvedBeybladeFinishes {
    if (beybladeFinishes.isNotEmpty) return beybladeFinishes;

    final map = <int, PlayerFinishBreakdown>{};
    void addFor(int id, int s, int o, int b, int x) {
      final delta = PlayerFinishBreakdown(
        spinCount: s,
        overCount: o,
        burstCount: b,
        xtremeCount: x,
      );
      if (delta.totalFinishes == 0) return;
      map[id] = (map[id] ?? const PlayerFinishBreakdown()) + delta;
    }

    addFor(beyblade1Id, p1Spin, p1Over, p1Burst, p1Xtreme);
    addFor(beyblade2Id, p2Spin, p2Over, p2Burst, p2Xtreme);
    if (isThreePlayer && beyblade3Id != null) {
      addFor(beyblade3Id!, p3Spin, p3Over, p3Burst, p3Xtreme);
    }
    return map;
  }

  PlayerFinishBreakdown finishesForBeyblade(int beybladeId) {
    return resolvedBeybladeFinishes[beybladeId] ??
        const PlayerFinishBreakdown();
  }

  int? get winningPlayerNumber {
    if (isThreePlayer) {
      final s3 = score3 ?? 0;
      if (score1 > score2 && score1 > s3) return 1;
      if (score2 > score1 && score2 > s3) return 2;
      if (s3 > score1 && s3 > score2) return 3;
      if (winnerId != null) {
        if (teamIdsForPlayer(1).contains(winnerId)) return 1;
        if (teamIdsForPlayer(2).contains(winnerId)) return 2;
        if (teamIdsForPlayer(3).contains(winnerId)) return 3;
      }
      return null;
    } else {
      if (score1 > score2) return 1;
      if (score2 > score1) return 2;
      if (winnerId != null) {
        if (winnerId == beyblade1Id) return 1;
        if (winnerId == beyblade2Id) return 2;
      }
      return null;
    }
  }

  Set<int> get winningBeybladeIds {
    final winPlayer = winningPlayerNumber;
    if (winPlayer == null) return const <int>{};
    return teamIdsForPlayer(winPlayer).toSet();
  }

  bool didBeybladeWin(int beybladeId) {
    return winningBeybladeIds.contains(beybladeId);
  }

  int? get resolvedWinnerId {
    if (winnerId != null) return winnerId;
    final winPlayer = winningPlayerNumber;
    if (winPlayer == 1) return beyblade1Id;
    if (winPlayer == 2) return beyblade2Id;
    if (winPlayer == 3) return beyblade3Id;
    return null;
  }

  bool get isDraw => winningPlayerNumber == null;

  bool get isPerfectVictory {
    final winPlayer = winningPlayerNumber;
    if (winPlayer == null) return false;

    if (isThreePlayer) {
      final s3 = score3 ?? 0;
      if (winPlayer == 1) return score2 == 0 && s3 == 0;
      if (winPlayer == 2) return score1 == 0 && s3 == 0;
      if (winPlayer == 3) return score1 == 0 && score2 == 0;
      return false;
    }

    if (winPlayer == 1) return score2 == 0;
    if (winPlayer == 2) return score1 == 0;
    return false;
  }

  bool isPerfectVictoryFor(int beybladeId) {
    return isPerfectVictory && didBeybladeWin(beybladeId);
  }

  String? _encodeTeamDataJson() {
    final hasAnyData = team1BeybladeIds.isNotEmpty ||
        team2BeybladeIds.isNotEmpty ||
        team3BeybladeIds.isNotEmpty ||
        team1BeybladeNames.isNotEmpty ||
        team2BeybladeNames.isNotEmpty ||
        team3BeybladeNames.isNotEmpty ||
        beybladeFinishes.isNotEmpty;
    if (!hasAnyData) return null;

    final finishesMap = <String, Object?>{
      for (final entry in beybladeFinishes.entries)
        '${entry.key}': entry.value.toShortJson(),
    };

    return jsonEncode(<String, Object?>{
      't1Ids': team1BeybladeIds,
      't2Ids': team2BeybladeIds,
      't3Ids': team3BeybladeIds,
      't1Names': team1BeybladeNames,
      't2Names': team2BeybladeNames,
      't3Names': team3BeybladeNames,
      'finishes': finishesMap,
    });
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'beyblade1_id': beyblade1Id,
      'beyblade2_id': beyblade2Id,
      'beyblade3_id': beyblade3Id,
      'beyblade1_name': beyblade1Name,
      'beyblade2_name': beyblade2Name,
      'beyblade3_name': beyblade3Name,
      'score1': score1,
      'score2': score2,
      'score3': score3,
      'winner_id': winnerId,
      'timestamp': timestamp.toIso8601String(),
      'p1_spin': p1Spin,
      'p1_over': p1Over,
      'p1_burst': p1Burst,
      'p1_xtreme': p1Xtreme,
      'p2_spin': p2Spin,
      'p2_over': p2Over,
      'p2_burst': p2Burst,
      'p2_xtreme': p2Xtreme,
      'p3_spin': p3Spin,
      'p3_over': p3Over,
      'p3_burst': p3Burst,
      'p3_xtreme': p3Xtreme,
      'target_score': targetScore,
      'player1_name': player1Name,
      'player2_name': player2Name,
      'player3_name': player3Name,
      'team_data_json': _encodeTeamDataJson(),
    };
  }

  static int _parseInt(Object? raw, {int fallback = 0}) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw) ?? fallback;
    return fallback;
  }

  static List<int> _parseIntList(Object? raw) {
    if (raw is! List<Object?>) return const <int>[];
    final result = <int>[];
    for (final item in raw) {
      if (item is int) {
        result.add(item);
      } else if (item is num) {
        result.add(item.toInt());
      } else if (item is String) {
        final parsed = int.tryParse(item);
        if (parsed != null) result.add(parsed);
      }
    }
    return result;
  }

  static List<String> _parseStringList(Object? raw) {
    if (raw is! List<Object?>) return const <String>[];
    return raw.whereType<String>().toList();
  }

  factory BattleRecord.fromMap(Map<String, Object?> map) {
    final rawTimestamp = map['timestamp'];
    DateTime parsedTimestamp;
    if (rawTimestamp is String) {
      parsedTimestamp = DateTime.tryParse(rawTimestamp) ?? DateTime.now();
    } else if (rawTimestamp is int) {
      parsedTimestamp = DateTime.fromMillisecondsSinceEpoch(rawTimestamp);
    } else {
      parsedTimestamp = DateTime.now();
    }

    var t1Ids = const <int>[];
    var t2Ids = const <int>[];
    var t3Ids = const <int>[];
    var t1Names = const <String>[];
    var t2Names = const <String>[];
    var t3Names = const <String>[];
    var parsedFinishes = const <int, PlayerFinishBreakdown>{};

    final rawTeamJson = map['team_data_json'];
    if (rawTeamJson is String && rawTeamJson.trim().isNotEmpty) {
      try {
        final Object? decoded = jsonDecode(rawTeamJson);
        if (decoded is Map<String, Object?>) {
          t1Ids = _parseIntList(decoded['t1Ids']);
          t2Ids = _parseIntList(decoded['t2Ids']);
          t3Ids = _parseIntList(decoded['t3Ids']);
          t1Names = _parseStringList(decoded['t1Names']);
          t2Names = _parseStringList(decoded['t2Names']);
          t3Names = _parseStringList(decoded['t3Names']);
          final rawFinishes = decoded['finishes'];
          if (rawFinishes is Map<String, Object?>) {
            final finishesAcc = <int, PlayerFinishBreakdown>{};
            for (final entry in rawFinishes.entries) {
              final beyId = int.tryParse(entry.key);
              final val = entry.value;
              if (beyId != null && val is Map<String, Object?>) {
                finishesAcc[beyId] = PlayerFinishBreakdown.fromShortJson(val);
              }
            }
            parsedFinishes = finishesAcc;
          }
        }
      } catch (_) {
        // Mantiene retrocompatibilidad si el JSON está vacío o malformado.
      }
    }

    final rawTarget = map['target_score'];
    final int? parsedTarget =
        rawTarget == null ? null : _parseInt(rawTarget);

    return BattleRecord(
      id: map['id'] as int?,
      beyblade1Id: _parseInt(map['beyblade1_id']),
      beyblade2Id: _parseInt(map['beyblade2_id']),
      beyblade3Id: map['beyblade3_id'] as int?,
      beyblade1Name: (map['beyblade1_name'] as String?) ?? '',
      beyblade2Name: (map['beyblade2_name'] as String?) ?? '',
      beyblade3Name: map['beyblade3_name'] as String?,
      score1: _parseInt(map['score1']),
      score2: _parseInt(map['score2']),
      score3: map['score3'] as int?,
      winnerId: map['winner_id'] as int?,
      timestamp: parsedTimestamp,
      p1Spin: _parseInt(map['p1_spin']),
      p1Over: _parseInt(map['p1_over']),
      p1Burst: _parseInt(map['p1_burst']),
      p1Xtreme: _parseInt(map['p1_xtreme']),
      p2Spin: _parseInt(map['p2_spin']),
      p2Over: _parseInt(map['p2_over']),
      p2Burst: _parseInt(map['p2_burst']),
      p2Xtreme: _parseInt(map['p2_xtreme']),
      p3Spin: _parseInt(map['p3_spin']),
      p3Over: _parseInt(map['p3_over']),
      p3Burst: _parseInt(map['p3_burst']),
      p3Xtreme: _parseInt(map['p3_xtreme']),
      targetScore: parsedTarget,
      player1Name: map['player1_name'] as String?,
      player2Name: map['player2_name'] as String?,
      player3Name: map['player3_name'] as String?,
      team1BeybladeIds: t1Ids,
      team2BeybladeIds: t2Ids,
      team3BeybladeIds: t3Ids,
      team1BeybladeNames: t1Names,
      team2BeybladeNames: t2Names,
      team3BeybladeNames: t3Names,
      beybladeFinishes: parsedFinishes,
    );
  }

  BattleRecord copyWith({
    int? id,
    int? beyblade1Id,
    int? beyblade2Id,
    int? beyblade3Id,
    String? beyblade1Name,
    String? beyblade2Name,
    String? beyblade3Name,
    int? score1,
    int? score2,
    int? score3,
    int? winnerId,
    DateTime? timestamp,
    int? p1Spin,
    int? p1Over,
    int? p1Burst,
    int? p1Xtreme,
    int? p2Spin,
    int? p2Over,
    int? p2Burst,
    int? p2Xtreme,
    int? p3Spin,
    int? p3Over,
    int? p3Burst,
    int? p3Xtreme,
    int? targetScore,
    String? player1Name,
    String? player2Name,
    String? player3Name,
    List<int>? team1BeybladeIds,
    List<int>? team2BeybladeIds,
    List<int>? team3BeybladeIds,
    List<String>? team1BeybladeNames,
    List<String>? team2BeybladeNames,
    List<String>? team3BeybladeNames,
    Map<int, PlayerFinishBreakdown>? beybladeFinishes,
  }) {
    return BattleRecord(
      id: id ?? this.id,
      beyblade1Id: beyblade1Id ?? this.beyblade1Id,
      beyblade2Id: beyblade2Id ?? this.beyblade2Id,
      beyblade3Id: beyblade3Id ?? this.beyblade3Id,
      beyblade1Name: beyblade1Name ?? this.beyblade1Name,
      beyblade2Name: beyblade2Name ?? this.beyblade2Name,
      beyblade3Name: beyblade3Name ?? this.beyblade3Name,
      score1: score1 ?? this.score1,
      score2: score2 ?? this.score2,
      score3: score3 ?? this.score3,
      winnerId: winnerId ?? this.winnerId,
      timestamp: timestamp ?? this.timestamp,
      p1Spin: p1Spin ?? this.p1Spin,
      p1Over: p1Over ?? this.p1Over,
      p1Burst: p1Burst ?? this.p1Burst,
      p1Xtreme: p1Xtreme ?? this.p1Xtreme,
      p2Spin: p2Spin ?? this.p2Spin,
      p2Over: p2Over ?? this.p2Over,
      p2Burst: p2Burst ?? this.p2Burst,
      p2Xtreme: p2Xtreme ?? this.p2Xtreme,
      p3Spin: p3Spin ?? this.p3Spin,
      p3Over: p3Over ?? this.p3Over,
      p3Burst: p3Burst ?? this.p3Burst,
      p3Xtreme: p3Xtreme ?? this.p3Xtreme,
      targetScore: targetScore ?? this.targetScore,
      player1Name: player1Name ?? this.player1Name,
      player2Name: player2Name ?? this.player2Name,
      player3Name: player3Name ?? this.player3Name,
      team1BeybladeIds: team1BeybladeIds ?? this.team1BeybladeIds,
      team2BeybladeIds: team2BeybladeIds ?? this.team2BeybladeIds,
      team3BeybladeIds: team3BeybladeIds ?? this.team3BeybladeIds,
      team1BeybladeNames: team1BeybladeNames ?? this.team1BeybladeNames,
      team2BeybladeNames: team2BeybladeNames ?? this.team2BeybladeNames,
      team3BeybladeNames: team3BeybladeNames ?? this.team3BeybladeNames,
      beybladeFinishes: beybladeFinishes ?? this.beybladeFinishes,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BattleRecord &&
        other.id == id &&
        other.beyblade1Id == beyblade1Id &&
        other.beyblade2Id == beyblade2Id &&
        other.beyblade3Id == beyblade3Id &&
        other.beyblade1Name == beyblade1Name &&
        other.beyblade2Name == beyblade2Name &&
        other.beyblade3Name == beyblade3Name &&
        other.score1 == score1 &&
        other.score2 == score2 &&
        other.score3 == score3 &&
        other.winnerId == winnerId &&
        other.timestamp == timestamp &&
        other.p1Spin == p1Spin &&
        other.p1Over == p1Over &&
        other.p1Burst == p1Burst &&
        other.p1Xtreme == p1Xtreme &&
        other.p2Spin == p2Spin &&
        other.p2Over == p2Over &&
        other.p2Burst == p2Burst &&
        other.p2Xtreme == p2Xtreme &&
        other.p3Spin == p3Spin &&
        other.p3Over == p3Over &&
        other.p3Burst == p3Burst &&
        other.p3Xtreme == p3Xtreme &&
        other.targetScore == targetScore &&
        other.player1Name == player1Name &&
        other.player2Name == player2Name &&
        other.player3Name == player3Name;
  }

  @override
  int get hashCode => Object.hashAll(<Object?>[
        id,
        beyblade1Id,
        beyblade2Id,
        beyblade3Id,
        beyblade1Name,
        beyblade2Name,
        beyblade3Name,
        score1,
        score2,
        score3,
        winnerId,
        timestamp,
        p1Spin,
        p1Over,
        p1Burst,
        p1Xtreme,
        p2Spin,
        p2Over,
        p2Burst,
        p2Xtreme,
        p3Spin,
        p3Over,
        p3Burst,
        p3Xtreme,
        targetScore,
        player1Name,
        player2Name,
        player3Name,
      ]);
}
