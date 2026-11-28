enum BeybladeType {
  attack('Ataque', 'Attack'),
  defense('Defensa', 'Defense'),
  stamina('Resistencia', 'Stamina'),
  balance('Equilibrio', 'Balance');

  final String labelEs;
  final String labelEn;

  const BeybladeType(this.labelEs, this.labelEn);

  static BeybladeType fromString(String value) {
    final normalized = value.trim().toLowerCase();
    for (final type in BeybladeType.values) {
      if (type.name.toLowerCase() == normalized ||
          type.labelEs.toLowerCase() == normalized ||
          type.labelEn.toLowerCase() == normalized) {
        return type;
      }
    }
    return BeybladeType.balance;
  }
}

class Beyblade {
  final int? id;
  final String name;
  final BeybladeType type;
  final String blade;
  final String ratchet;
  final String bit;
  final String notes;
  final int wins;
  final int losses;
  final int draws;

  const Beyblade({
    this.id,
    required this.name,
    required this.type,
    this.blade = '',
    this.ratchet = '',
    this.bit = '',
    this.notes = '',
    this.wins = 0,
    this.losses = 0,
    this.draws = 0,
  });

  int get totalMatches => wins + losses + draws;

  double get winRate {
    final total = totalMatches;
    if (total == 0) return 0.0;
    return (wins / total) * 100.0;
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'name': name,
      'type': type.name,
      'blade': blade,
      'ratchet': ratchet,
      'bit': bit,
      'notes': notes,
      'wins': wins,
      'losses': losses,
      'draws': draws,
    };
  }

  factory Beyblade.fromMap(Map<String, Object?> map) {
    return Beyblade(
      id: map['id'] as int?,
      name: (map['name'] as String?) ?? '',
      type: BeybladeType.fromString((map['type'] as String?) ?? 'balance'),
      blade: (map['blade'] as String?) ?? '',
      ratchet: (map['ratchet'] as String?) ?? '',
      bit: (map['bit'] as String?) ?? '',
      notes: (map['notes'] as String?) ?? '',
      wins: (map['wins'] as int?) ?? 0,
      losses: (map['losses'] as int?) ?? 0,
      draws: (map['draws'] as int?) ?? 0,
    );
  }

  Beyblade copyWith({
    int? id,
    String? name,
    BeybladeType? type,
    String? blade,
    String? ratchet,
    String? bit,
    String? notes,
    int? wins,
    int? losses,
    int? draws,
  }) {
    return Beyblade(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      blade: blade ?? this.blade,
      ratchet: ratchet ?? this.ratchet,
      bit: bit ?? this.bit,
      notes: notes ?? this.notes,
      wins: wins ?? this.wins,
      losses: losses ?? this.losses,
      draws: draws ?? this.draws,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Beyblade &&
        other.id == id &&
        other.name == name &&
        other.type == type &&
        other.blade == blade &&
        other.ratchet == ratchet &&
        other.bit == bit &&
        other.notes == notes &&
        other.wins == wins &&
        other.losses == losses &&
        other.draws == draws;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        type,
        blade,
        ratchet,
        bit,
        notes,
        wins,
        losses,
        draws,
      );
}
