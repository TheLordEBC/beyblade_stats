import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../models/battle_record.dart';
import '../../models/beyblade.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  static Database? _database;

  DatabaseHelper._internal();

  static const String _dbName = 'beyblade_stats.db';
  static const int _dbVersion = 9;

  static const String tableBeyblades = 'beyblades';
  static const String tableBattles = 'battles';

  Future<Database> get database async {
    final existing = _database;
    if (existing != null) return existing;
    final initialized = await _initDatabase();
    _database = initialized;
    return initialized;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, _dbName);

    return openDatabase(
      fullPath,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableBeyblades (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        bladeType TEXT,
        bitType TEXT,
        line TEXT NOT NULL DEFAULT 'BX',
        spinDirection TEXT NOT NULL DEFAULT 'Derecha',
        color_hex TEXT NOT NULL DEFAULT '#1565C0',
        image_path TEXT,
        blade TEXT NOT NULL DEFAULT '',
        ratchet TEXT NOT NULL DEFAULT '',
        bit TEXT NOT NULL DEFAULT '',
        notes TEXT NOT NULL DEFAULT '',
        wins INTEGER NOT NULL DEFAULT 0,
        losses INTEGER NOT NULL DEFAULT 0,
        draws INTEGER NOT NULL DEFAULT 0,
        blade_attack INTEGER NOT NULL DEFAULT 0,
        blade_defense INTEGER NOT NULL DEFAULT 0,
        blade_stamina INTEGER NOT NULL DEFAULT 0,
        ratchet_attack INTEGER NOT NULL DEFAULT 0,
        ratchet_defense INTEGER NOT NULL DEFAULT 0,
        ratchet_stamina INTEGER NOT NULL DEFAULT 0,
        ratchet_height INTEGER NOT NULL DEFAULT 0,
        bit_attack INTEGER NOT NULL DEFAULT 0,
        bit_defense INTEGER NOT NULL DEFAULT 0,
        bit_stamina INTEGER NOT NULL DEFAULT 0,
        bit_dash INTEGER NOT NULL DEFAULT 0,
        bit_burst INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableBattles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        beyblade1_id INTEGER NOT NULL,
        beyblade2_id INTEGER NOT NULL,
        beyblade3_id INTEGER,
        beyblade1_name TEXT NOT NULL,
        beyblade2_name TEXT NOT NULL,
        beyblade3_name TEXT,
        score1 INTEGER NOT NULL,
        score2 INTEGER NOT NULL,
        score3 INTEGER,
        winner_id INTEGER,
        timestamp TEXT NOT NULL,
        p1_spin INTEGER NOT NULL DEFAULT 0,
        p1_over INTEGER NOT NULL DEFAULT 0,
        p1_burst INTEGER NOT NULL DEFAULT 0,
        p1_xtreme INTEGER NOT NULL DEFAULT 0,
        p2_spin INTEGER NOT NULL DEFAULT 0,
        p2_over INTEGER NOT NULL DEFAULT 0,
        p2_burst INTEGER NOT NULL DEFAULT 0,
        p2_xtreme INTEGER NOT NULL DEFAULT 0,
        p3_spin INTEGER NOT NULL DEFAULT 0,
        p3_over INTEGER NOT NULL DEFAULT 0,
        p3_burst INTEGER NOT NULL DEFAULT 0,
        p3_xtreme INTEGER NOT NULL DEFAULT 0,
        target_score INTEGER,
        player1_name TEXT,
        player2_name TEXT,
        player3_name TEXT,
        team_data_json TEXT,
        FOREIGN KEY (beyblade1_id) REFERENCES $tableBeyblades (id) ON DELETE CASCADE,
        FOREIGN KEY (beyblade2_id) REFERENCES $tableBeyblades (id) ON DELETE CASCADE,
        FOREIGN KEY (beyblade3_id) REFERENCES $tableBeyblades (id) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    final existingColumnsResult = await db.rawQuery(
      'PRAGMA table_info($tableBeyblades)',
    );
    final existingColumnNames = existingColumnsResult
        .map((row) => (row['name'] as String?) ?? '')
        .toSet();

    if (oldVersion < 2) {
      final v2Migrations = <String, String>{
        'line': "TEXT NOT NULL DEFAULT 'BX'",
        'image_path': 'TEXT',
        'blade_attack': 'INTEGER NOT NULL DEFAULT 0',
        'blade_defense': 'INTEGER NOT NULL DEFAULT 0',
        'blade_stamina': 'INTEGER NOT NULL DEFAULT 0',
        'ratchet_attack': 'INTEGER NOT NULL DEFAULT 0',
        'ratchet_defense': 'INTEGER NOT NULL DEFAULT 0',
        'ratchet_stamina': 'INTEGER NOT NULL DEFAULT 0',
        'ratchet_height': 'INTEGER NOT NULL DEFAULT 0',
        'bit_attack': 'INTEGER NOT NULL DEFAULT 0',
        'bit_defense': 'INTEGER NOT NULL DEFAULT 0',
        'bit_stamina': 'INTEGER NOT NULL DEFAULT 0',
        'bit_dash': 'INTEGER NOT NULL DEFAULT 0',
        'bit_burst': 'INTEGER NOT NULL DEFAULT 0',
      };

      for (final entry in v2Migrations.entries) {
        if (!existingColumnNames.contains(entry.key)) {
          await db.execute(
            'ALTER TABLE $tableBeyblades ADD COLUMN ${entry.key} ${entry.value}',
          );
          existingColumnNames.add(entry.key);
        }
      }
    }

    if (oldVersion < 3) {
      if (!existingColumnNames.contains('color_hex')) {
        await db.execute(
          "ALTER TABLE $tableBeyblades ADD COLUMN color_hex TEXT NOT NULL DEFAULT '#1565C0'",
        );
        existingColumnNames.add('color_hex');
      }
    }

    if (oldVersion < 4) {
      if (!existingColumnNames.contains('spinDirection')) {
        await db.execute(
          "ALTER TABLE $tableBeyblades ADD COLUMN spinDirection TEXT DEFAULT 'Derecha'",
        );
        existingColumnNames.add('spinDirection');
      }
    }

    if (oldVersion < 5) {
      if (!existingColumnNames.contains('bitType')) {
        await db.execute(
          'ALTER TABLE $tableBeyblades ADD COLUMN bitType TEXT',
        );
        await db.execute(
          'UPDATE $tableBeyblades SET bitType = type WHERE bitType IS NULL',
        );
        existingColumnNames.add('bitType');
      }
    }

    final battlesColumnsResult = await db.rawQuery(
      'PRAGMA table_info($tableBattles)',
    );
    final battlesColumns = battlesColumnsResult
        .map((row) => (row['name'] as String?) ?? '')
        .toSet();

    if (oldVersion < 6) {
      final v6BattleMigrations = <String, String>{
        'beyblade3_id': 'INTEGER',
        'beyblade3_name': 'TEXT',
        'score3': 'INTEGER',
      };

      for (final entry in v6BattleMigrations.entries) {
        if (!battlesColumns.contains(entry.key)) {
          await db.execute(
            'ALTER TABLE $tableBattles ADD COLUMN ${entry.key} ${entry.value}',
          );
          battlesColumns.add(entry.key);
        }
      }
    }

    if (oldVersion < 7) {
      final v7FinishColumns = <String>[
        'p1_spin',
        'p1_over',
        'p1_burst',
        'p1_xtreme',
        'p2_spin',
        'p2_over',
        'p2_burst',
        'p2_xtreme',
        'p3_spin',
        'p3_over',
        'p3_burst',
        'p3_xtreme',
      ];

      for (final col in v7FinishColumns) {
        if (!battlesColumns.contains(col)) {
          await db.execute(
            'ALTER TABLE $tableBattles ADD COLUMN $col INTEGER NOT NULL DEFAULT 0',
          );
          battlesColumns.add(col);
        }
      }
    }

    if (oldVersion < 8) {
      if (!existingColumnNames.contains('bladeType')) {
        await db.execute(
          'ALTER TABLE $tableBeyblades ADD COLUMN bladeType TEXT',
        );
        await db.execute(
          'UPDATE $tableBeyblades SET bladeType = type WHERE bladeType IS NULL',
        );
        existingColumnNames.add('bladeType');
      }
    }

    if (oldVersion < 9) {
      final v9BattleMigrations = <String, String>{
        'target_score': 'INTEGER',
        'player1_name': 'TEXT',
        'player2_name': 'TEXT',
        'player3_name': 'TEXT',
        'team_data_json': 'TEXT',
      };

      for (final entry in v9BattleMigrations.entries) {
        if (!battlesColumns.contains(entry.key)) {
          await db.execute(
            'ALTER TABLE $tableBattles ADD COLUMN ${entry.key} ${entry.value}',
          );
          battlesColumns.add(entry.key);
        }
      }
    }
  }

  /// Recalcula con exactitud `wins`, `losses` y `draws` de todos los Beyblades
  /// a partir de las filas actuales de `battles` para evitar datos fantasma.
  /// En partidas 3J por equipos (Opción A), todos los Beyblades del equipo
  /// ganador suman +1 Victoria y todos los de los 2 equipos perdedores +1 Derrota.
  Future<void> _recalculateAllBeybladeRecordsInTxn(Transaction txn) async {
    await txn.rawUpdate(
      'UPDATE $tableBeyblades SET wins = 0, losses = 0, draws = 0',
    );

    final battleRows = await txn.query(tableBattles);
    final battles = battleRows.map(BattleRecord.fromMap).toList();

    final winsMap = <int, int>{};
    final lossesMap = <int, int>{};
    final drawsMap = <int, int>{};

    for (final battle in battles) {
      final participantIds = battle.allParticipantBeybladeIds;
      final winningIds = battle.winningBeybladeIds;

      if (winningIds.isEmpty) {
        for (final pid in participantIds) {
          drawsMap[pid] = (drawsMap[pid] ?? 0) + 1;
        }
      } else {
        for (final wid in winningIds) {
          winsMap[wid] = (winsMap[wid] ?? 0) + 1;
        }
        for (final pid in participantIds) {
          if (!winningIds.contains(pid)) {
            lossesMap[pid] = (lossesMap[pid] ?? 0) + 1;
          }
        }
      }
    }

    final affectedIds = <int>{
      ...winsMap.keys,
      ...lossesMap.keys,
      ...drawsMap.keys,
    };

    for (final beyId in affectedIds) {
      final w = winsMap[beyId] ?? 0;
      final l = lossesMap[beyId] ?? 0;
      final d = drawsMap[beyId] ?? 0;
      await txn.rawUpdate(
        'UPDATE $tableBeyblades SET wins = ?, losses = ?, draws = ? WHERE id = ?',
        <Object>[w, l, d, beyId],
      );
    }
  }

  Future<int> insertBeyblade(Beyblade beyblade) async {
    final db = await database;
    return db.insert(
      tableBeyblades,
      beyblade.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> updateBeyblade(Beyblade beyblade) async {
    final db = await database;
    final id = beyblade.id;
    if (id == null) {
      throw ArgumentError('Cannot update a Beyblade without an id.');
    }
    return db.update(
      tableBeyblades,
      beyblade.toMap(),
      where: 'id = ?',
      whereArgs: <Object>[id],
    );
  }

  Future<int> deleteBeyblade(int id) async {
    final db = await database;
    return db.delete(
      tableBeyblades,
      where: 'id = ?',
      whereArgs: <Object>[id],
    );
  }

  Future<List<Beyblade>> getBeyblades() async {
    final db = await database;
    final rows = await db.query(
      tableBeyblades,
      orderBy: 'wins DESC, name ASC',
    );
    return rows.map(Beyblade.fromMap).toList();
  }

  Future<Beyblade?> getBeybladeById(int id) async {
    final db = await database;
    final rows = await db.query(
      tableBeyblades,
      where: 'id = ?',
      whereArgs: <Object>[id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Beyblade.fromMap(rows.first);
  }

  Future<List<BattleRecord>> getBattles() async {
    final db = await database;
    final rows = await db.query(
      tableBattles,
      orderBy: 'timestamp DESC, id DESC',
    );
    return rows.map(BattleRecord.fromMap).toList();
  }

  Future<int> deleteBattle(int id) async {
    final db = await database;
    return db.transaction<int>((txn) async {
      final deletedRows = await txn.delete(
        tableBattles,
        where: 'id = ?',
        whereArgs: <Object>[id],
      );
      await _recalculateAllBeybladeRecordsInTxn(txn);
      return deletedRows;
    });
  }

  Future<int> recordBattle(BattleRecord record) async {
    final db = await database;

    return db.transaction<int>((txn) async {
      final battleId = await txn.insert(
        tableBattles,
        record.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _recalculateAllBeybladeRecordsInTxn(txn);
      return battleId;
    });
  }

  /// Reemplaza o fusiona toda la colección de Beyblades y Batallas en una
  /// única transacción SQLite y recalcula los récords (wins, losses, draws).
  Future<void> restoreBackupData({
    required List<Beyblade> beyblades,
    required List<BattleRecord> battles,
    bool replaceExisting = true,
  }) async {
    final db = await database;

    await db.transaction<void>((txn) async {
      if (replaceExisting) {
        await txn.delete(tableBattles);
        await txn.delete(tableBeyblades);
      }

      for (final bey in beyblades) {
        await txn.insert(
          tableBeyblades,
          bey.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      for (final battle in battles) {
        await txn.insert(
          tableBattles,
          battle.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      if (battles.isNotEmpty) {
        await _recalculateAllBeybladeRecordsInTxn(txn);
      }
    });
  }
}
