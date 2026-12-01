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
  });

  bool get isThreePlayer =>
      beyblade3Id != null &&
      beyblade3Name != null &&
      beyblade3Name!.trim().isNotEmpty;

  bool involvesBeyblade(int beybladeId) {
    return beyblade1Id == beybladeId ||
        beyblade2Id == beybladeId ||
        (isThreePlayer && beyblade3Id == beybladeId);
  }

  bool involvesBoth(int firstId, int secondId) {
    return involvesBeyblade(firstId) && involvesBeyblade(secondId);
  }

  PlayerFinishBreakdown finishesForBeyblade(int beybladeId) {
    var result = const PlayerFinishBreakdown();
    if (beyblade1Id == beybladeId) {
      result = result +
          PlayerFinishBreakdown(
            spinCount: p1Spin,
            overCount: p1Over,
            burstCount: p1Burst,
            xtremeCount: p1Xtreme,
          );
    }
    if (beyblade2Id == beybladeId) {
      result = result +
          PlayerFinishBreakdown(
            spinCount: p2Spin,
            overCount: p2Over,
            burstCount: p2Burst,
            xtremeCount: p2Xtreme,
          );
    }
    if (isThreePlayer && beyblade3Id == beybladeId) {
      result = result +
          PlayerFinishBreakdown(
            spinCount: p3Spin,
            overCount: p3Over,
            burstCount: p3Burst,
            xtremeCount: p3Xtreme,
          );
    }
    return result;
  }

  int? get resolvedWinnerId {
    if (winnerId != null) return winnerId;
    if (isThreePlayer) {
      final s3 = score3 ?? 0;
      if (score1 > score2 && score1 > s3) return beyblade1Id;
      if (score2 > score1 && score2 > s3) return beyblade2Id;
      if (s3 > score1 && s3 > score2) return beyblade3Id;
      return null;
    } else {
      if (score1 > score2) return beyblade1Id;
      if (score2 > score1) return beyblade2Id;
      return null;
    }
  }

  bool get isDraw => resolvedWinnerId == null;

  bool get isPerfectVictory {
    final wId = resolvedWinnerId;
    if (wId == null) return false;
    return isPerfectVictoryFor(wId);
  }

  bool isPerfectVictoryFor(int beybladeId) {
    final wId = resolvedWinnerId;
    if (wId == null || wId != beybladeId) return false;

    if (isThreePlayer) {
      final s3 = score3 ?? 0;
      if (beyblade1Id == beybladeId) return score2 == 0 && s3 == 0;
      if (beyblade2Id == beybladeId) return score1 == 0 && s3 == 0;
      if (beyblade3Id == beybladeId) return score1 == 0 && score2 == 0;
      return false;
    }

    if (beyblade1Id == beybladeId) return score2 == 0;
    if (beyblade2Id == beybladeId) return score1 == 0;
    return false;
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
    };
  }

  static int _parseInt(Object? raw, {int fallback = 0}) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw) ?? fallback;
    return fallback;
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
        other.p3Xtreme == p3Xtreme;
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
      ]);
}
