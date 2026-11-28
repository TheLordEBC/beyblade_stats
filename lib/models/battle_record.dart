class BattleRecord {
  final int? id;
  final int beyblade1Id;
  final int beyblade2Id;
  final String beyblade1Name;
  final String beyblade2Name;
  final int score1;
  final int score2;
  final int? winnerId;
  final DateTime timestamp;

  const BattleRecord({
    this.id,
    required this.beyblade1Id,
    required this.beyblade2Id,
    required this.beyblade1Name,
    required this.beyblade2Name,
    required this.score1,
    required this.score2,
    this.winnerId,
    required this.timestamp,
  });

  bool get isDraw => winnerId == null && score1 == score2;

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'beyblade1_id': beyblade1Id,
      'beyblade2_id': beyblade2Id,
      'beyblade1_name': beyblade1Name,
      'beyblade2_name': beyblade2Name,
      'score1': score1,
      'score2': score2,
      'winner_id': winnerId,
      'timestamp': timestamp.toIso8601String(),
    };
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
      beyblade1Id: (map['beyblade1_id'] as int?) ?? 0,
      beyblade2Id: (map['beyblade2_id'] as int?) ?? 0,
      beyblade1Name: (map['beyblade1_name'] as String?) ?? '',
      beyblade2Name: (map['beyblade2_name'] as String?) ?? '',
      score1: (map['score1'] as int?) ?? 0,
      score2: (map['score2'] as int?) ?? 0,
      winnerId: map['winner_id'] as int?,
      timestamp: parsedTimestamp,
    );
  }

  BattleRecord copyWith({
    int? id,
    int? beyblade1Id,
    int? beyblade2Id,
    String? beyblade1Name,
    String? beyblade2Name,
    int? score1,
    int? score2,
    int? winnerId,
    DateTime? timestamp,
  }) {
    return BattleRecord(
      id: id ?? this.id,
      beyblade1Id: beyblade1Id ?? this.beyblade1Id,
      beyblade2Id: beyblade2Id ?? this.beyblade2Id,
      beyblade1Name: beyblade1Name ?? this.beyblade1Name,
      beyblade2Name: beyblade2Name ?? this.beyblade2Name,
      score1: score1 ?? this.score1,
      score2: score2 ?? this.score2,
      winnerId: winnerId ?? this.winnerId,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BattleRecord &&
        other.id == id &&
        other.beyblade1Id == beyblade1Id &&
        other.beyblade2Id == beyblade2Id &&
        other.beyblade1Name == beyblade1Name &&
        other.beyblade2Name == beyblade2Name &&
        other.score1 == score1 &&
        other.score2 == score2 &&
        other.winnerId == winnerId &&
        other.timestamp == timestamp;
  }

  @override
  int get hashCode => Object.hash(
        id,
        beyblade1Id,
        beyblade2Id,
        beyblade1Name,
        beyblade2Name,
        score1,
        score2,
        winnerId,
        timestamp,
      );
}
