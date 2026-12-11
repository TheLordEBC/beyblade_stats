enum BeybladeType {
  attack('Ataque', 'Attack', 'assets/icons/attack.png'),
  defense('Defensa', 'Defense', 'assets/icons/defense.png'),
  stamina('Resistencia', 'Stamina', 'assets/icons/stamina.png'),
  balance('Equilibrio', 'Balance', 'assets/icons/balance.png');

  final String displayName;
  final String englishName;
  final String assetPath;

  const BeybladeType(this.displayName, this.englishName, this.assetPath);

  static BeybladeType fromString(String value) {
    final normalized = value.trim().toLowerCase();
    for (final type in BeybladeType.values) {
      if (type.name.toLowerCase() == normalized ||
          type.displayName.toLowerCase() == normalized ||
          type.englishName.toLowerCase() == normalized) {
        return type;
      }
    }
    return BeybladeType.balance;
  }
}

enum BeybladeLine {
  bx('BX', 'Basic Line'),
  ux('UX', 'Unique Line'),
  cx('CX', 'Custom Line');

  final String code;
  final String fullName;

  const BeybladeLine(this.code, this.fullName);

  static BeybladeLine fromString(String? value) {
    if (value == null || value.trim().isEmpty) {
      return BeybladeLine.bx;
    }
    final normalized = value.trim().toLowerCase();
    for (final line in BeybladeLine.values) {
      if (line.name.toLowerCase() == normalized ||
          line.code.toLowerCase() == normalized) {
        return line;
      }
    }
    return BeybladeLine.bx;
  }
}

enum SpinDirection {
  right('Derecha', 'R'),
  left('Izquierda', 'L');

  final String displayName;
  final String shortCode;

  const SpinDirection(this.displayName, this.shortCode);

  static SpinDirection fromString(String? value) {
    if (value == null || value.trim().isEmpty) {
      return SpinDirection.right;
    }
    final normalized = value.trim().toLowerCase();
    if (normalized == 'izquierda' ||
        normalized == 'left' ||
        normalized == 'l') {
      return SpinDirection.left;
    }
    return SpinDirection.right;
  }
}

class Beyblade {
  static const String defaultColorHex = '#2979FF';

  final int? id;
  final String name;
  final BeybladeType type;
  final BeybladeType bladeType;
  final BeybladeType bitType;
  final BeybladeLine line;
  final SpinDirection spinDirection;
  final String colorHex;
  final String? imagePath;
  final String blade;
  final String ratchet;
  final String bit;
  final String notes;
  final int wins;
  final int losses;
  final int draws;

  final int bladeAttack;
  final int bladeDefense;
  final int bladeStamina;

  final int ratchetAttack;
  final int ratchetDefense;
  final int ratchetStamina;
  final int ratchetHeight;

  final int bitAttack;
  final int bitDefense;
  final int bitStamina;
  final int bitDash;
  final int bitBurst;

  const Beyblade({
    this.id,
    required this.name,
    required this.type,
    BeybladeType? bladeType,
    BeybladeType? bitType,
    this.line = BeybladeLine.bx,
    this.spinDirection = SpinDirection.right,
    this.colorHex = defaultColorHex,
    this.imagePath,
    this.blade = '',
    this.ratchet = '',
    this.bit = '',
    this.notes = '',
    this.wins = 0,
    this.losses = 0,
    this.draws = 0,
    this.bladeAttack = 0,
    this.bladeDefense = 0,
    this.bladeStamina = 0,
    this.ratchetAttack = 0,
    this.ratchetDefense = 0,
    this.ratchetStamina = 0,
    this.ratchetHeight = 0,
    this.bitAttack = 0,
    this.bitDefense = 0,
    this.bitStamina = 0,
    this.bitDash = 0,
    this.bitBurst = 0,
  })  : bladeType = bladeType ?? type,
        bitType = bitType ?? type;

  static String buildAutoName({
    required String blade,
    required String ratchet,
    required String bit,
  }) {
    final cleanBlade = blade.trim().toUpperCase();
    final cleanRatchet = ratchet.trim().toUpperCase();
    final cleanBit = bit.trim().toUpperCase();
    final ratchetAndBit = '$cleanRatchet$cleanBit';

    if (cleanBlade.isEmpty) {
      return ratchetAndBit;
    }
    if (ratchetAndBit.isEmpty) {
      return cleanBlade;
    }
    return '$cleanBlade $ratchetAndBit'.trim().toUpperCase();
  }

  int get totalMatches => wins + losses + draws;

  double get winRate {
    final total = totalMatches;
    if (total == 0) return 0.0;
    return (wins / total) * 100.0;
  }

  int get totalAttack => bladeAttack + ratchetAttack + bitAttack;

  int get totalDefense => bladeDefense + ratchetDefense + bitDefense;

  int get totalStamina => bladeStamina + ratchetStamina + bitStamina;

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'name': name,
      'type': type.name,
      'bladeType': bladeType.name,
      'bitType': bitType.name,
      'line': line.code,
      'spinDirection': spinDirection.displayName,
      'color_hex': colorHex,
      'image_path': imagePath,
      'blade': blade,
      'ratchet': ratchet,
      'bit': bit,
      'notes': notes,
      'wins': wins,
      'losses': losses,
      'draws': draws,
      'blade_attack': bladeAttack,
      'blade_defense': bladeDefense,
      'blade_stamina': bladeStamina,
      'ratchet_attack': ratchetAttack,
      'ratchet_defense': ratchetDefense,
      'ratchet_stamina': ratchetStamina,
      'ratchet_height': ratchetHeight,
      'bit_attack': bitAttack,
      'bit_defense': bitDefense,
      'bit_stamina': bitStamina,
      'bit_dash': bitDash,
      'bit_burst': bitBurst,
    };
  }

  Map<String, Object?> toJson() => toMap();

  static int _parseInt(Object? raw, {int fallback = 0}) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw) ?? fallback;
    return fallback;
  }

  factory Beyblade.fromMap(Map<String, Object?> map) {
    final rawImagePath = map['image_path'] as String?;
    final rawColorHex = map['color_hex'] as String?;
    final rawSpin =
        (map['spinDirection'] as String?) ?? (map['spin_direction'] as String?);
    final parsedType =
        BeybladeType.fromString((map['type'] as String?) ?? 'balance');
    final rawBladeType =
        (map['bladeType'] as String?) ?? (map['blade_type'] as String?);
    final parsedBladeType =
        (rawBladeType != null && rawBladeType.trim().isNotEmpty)
            ? BeybladeType.fromString(rawBladeType)
            : parsedType;
    final rawBitType =
        (map['bitType'] as String?) ?? (map['bit_type'] as String?);
    final parsedBitType = (rawBitType != null && rawBitType.trim().isNotEmpty)
        ? BeybladeType.fromString(rawBitType)
        : parsedType;

    return Beyblade(
      id: map['id'] as int?,
      name: (map['name'] as String?) ?? '',
      type: parsedType,
      bladeType: parsedBladeType,
      bitType: parsedBitType,
      line: BeybladeLine.fromString(map['line'] as String?),
      spinDirection: SpinDirection.fromString(rawSpin),
      colorHex: (rawColorHex != null && rawColorHex.trim().isNotEmpty)
          ? rawColorHex.trim().toUpperCase()
          : defaultColorHex,
      imagePath: (rawImagePath != null && rawImagePath.trim().isNotEmpty)
          ? rawImagePath
          : null,
      blade: (map['blade'] as String?) ?? '',
      ratchet: (map['ratchet'] as String?) ?? '',
      bit: (map['bit'] as String?) ?? '',
      notes: (map['notes'] as String?) ?? '',
      wins: _parseInt(map['wins']),
      losses: _parseInt(map['losses']),
      draws: _parseInt(map['draws']),
      bladeAttack: _parseInt(map['blade_attack']),
      bladeDefense: _parseInt(map['blade_defense']),
      bladeStamina: _parseInt(map['blade_stamina']),
      ratchetAttack: _parseInt(map['ratchet_attack']),
      ratchetDefense: _parseInt(map['ratchet_defense']),
      ratchetStamina: _parseInt(map['ratchet_stamina']),
      ratchetHeight: _parseInt(map['ratchet_height']),
      bitAttack: _parseInt(map['bit_attack']),
      bitDefense: _parseInt(map['bit_defense']),
      bitStamina: _parseInt(map['bit_stamina']),
      bitDash: _parseInt(map['bit_dash']),
      bitBurst: _parseInt(map['bit_burst']),
    );
  }

  factory Beyblade.fromJson(Map<String, Object?> json) =>
      Beyblade.fromMap(json);

  Beyblade copyWith({
    int? id,
    String? name,
    BeybladeType? type,
    BeybladeType? bladeType,
    BeybladeType? bitType,
    BeybladeLine? line,
    SpinDirection? spinDirection,
    String? colorHex,
    String? imagePath,
    bool clearImagePath = false,
    String? blade,
    String? ratchet,
    String? bit,
    String? notes,
    int? wins,
    int? losses,
    int? draws,
    int? bladeAttack,
    int? bladeDefense,
    int? bladeStamina,
    int? ratchetAttack,
    int? ratchetDefense,
    int? ratchetStamina,
    int? ratchetHeight,
    int? bitAttack,
    int? bitDefense,
    int? bitStamina,
    int? bitDash,
    int? bitBurst,
  }) {
    return Beyblade(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      bladeType: bladeType ?? this.bladeType,
      bitType: bitType ?? this.bitType,
      line: line ?? this.line,
      spinDirection: spinDirection ?? this.spinDirection,
      colorHex: colorHex ?? this.colorHex,
      imagePath: clearImagePath ? null : (imagePath ?? this.imagePath),
      blade: blade ?? this.blade,
      ratchet: ratchet ?? this.ratchet,
      bit: bit ?? this.bit,
      notes: notes ?? this.notes,
      wins: wins ?? this.wins,
      losses: losses ?? this.losses,
      draws: draws ?? this.draws,
      bladeAttack: bladeAttack ?? this.bladeAttack,
      bladeDefense: bladeDefense ?? this.bladeDefense,
      bladeStamina: bladeStamina ?? this.bladeStamina,
      ratchetAttack: ratchetAttack ?? this.ratchetAttack,
      ratchetDefense: ratchetDefense ?? this.ratchetDefense,
      ratchetStamina: ratchetStamina ?? this.ratchetStamina,
      ratchetHeight: ratchetHeight ?? this.ratchetHeight,
      bitAttack: bitAttack ?? this.bitAttack,
      bitDefense: bitDefense ?? this.bitDefense,
      bitStamina: bitStamina ?? this.bitStamina,
      bitDash: bitDash ?? this.bitDash,
      bitBurst: bitBurst ?? this.bitBurst,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Beyblade &&
        other.id == id &&
        other.name == name &&
        other.type == type &&
        other.bladeType == bladeType &&
        other.bitType == bitType &&
        other.line == line &&
        other.spinDirection == spinDirection &&
        other.colorHex == colorHex &&
        other.imagePath == imagePath &&
        other.blade == blade &&
        other.ratchet == ratchet &&
        other.bit == bit &&
        other.notes == notes &&
        other.wins == wins &&
        other.losses == losses &&
        other.draws == draws &&
        other.bladeAttack == bladeAttack &&
        other.bladeDefense == bladeDefense &&
        other.bladeStamina == bladeStamina &&
        other.ratchetAttack == ratchetAttack &&
        other.ratchetDefense == ratchetDefense &&
        other.ratchetStamina == ratchetStamina &&
        other.ratchetHeight == ratchetHeight &&
        other.bitAttack == bitAttack &&
        other.bitDefense == bitDefense &&
        other.bitStamina == bitStamina &&
        other.bitDash == bitDash &&
        other.bitBurst == bitBurst;
  }

  @override
  int get hashCode => Object.hashAll(<Object?>[
        id,
        name,
        type,
        bladeType,
        bitType,
        line,
        spinDirection,
        colorHex,
        imagePath,
        blade,
        ratchet,
        bit,
        notes,
        wins,
        losses,
        draws,
        bladeAttack,
        bladeDefense,
        bladeStamina,
        ratchetAttack,
        ratchetDefense,
        ratchetStamina,
        ratchetHeight,
        bitAttack,
        bitDefense,
        bitStamina,
        bitDash,
        bitBurst,
      ]);
}
