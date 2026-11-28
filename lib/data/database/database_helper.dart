import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../models/battle_record.dart';
import '../../models/beyblade.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  static Database? _database;

  DatabaseHelper._internal();

  static const String _dbName = 'beyblade_stats.db';
  static const int _dbVersion = 5;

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
        beyblade1_name TEXT NOT NULL,
        beyblade2_name TEXT NOT NULL,
        score1 INTEGER NOT NULL,
        score2 INTEGER NOT NULL,
        winner_id INTEGER,
        timestamp TEXT NOT NULL,
        FOREIGN KEY (beyblade1_id) REFERENCES $tableBeyblades (id) ON DELETE CASCADE,
        FOREIGN KEY (beyblade2_id) REFERENCES $tableBeyblades (id) ON DELETE CASCADE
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
    return db.delete(
      tableBattles,
      where: 'id = ?',
      whereArgs: <Object>[id],
    );
  }

  Future<int> recordBattle(BattleRecord record) async {
    final db = await database;

    return db.transaction<int>((txn) async {
      final battleId = await txn.insert(
        tableBattles,
        record.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      final int? resolvedWinnerId = record.winnerId ??
          (record.score1 > record.score2
              ? record.beyblade1Id
              : (record.score2 > record.score1 ? record.beyblade2Id : null));

      if (resolvedWinnerId == null) {
        await txn.rawUpdate(
          'UPDATE $tableBeyblades SET draws = draws + 1 WHERE id = ?',
          <Object>[record.beyblade1Id],
        );
        if (record.beyblade2Id != record.beyblade1Id) {
          await txn.rawUpdate(
            'UPDATE $tableBeyblades SET draws = draws + 1 WHERE id = ?',
            <Object>[record.beyblade2Id],
          );
        }
      } else if (resolvedWinnerId == record.beyblade1Id) {
        await txn.rawUpdate(
          'UPDATE $tableBeyblades SET wins = wins + 1 WHERE id = ?',
          <Object>[record.beyblade1Id],
        );
        if (record.beyblade2Id != record.beyblade1Id) {
          await txn.rawUpdate(
            'UPDATE $tableBeyblades SET losses = losses + 1 WHERE id = ?',
            <Object>[record.beyblade2Id],
          );
        }
      } else if (resolvedWinnerId == record.beyblade2Id) {
        await txn.rawUpdate(
          'UPDATE $tableBeyblades SET wins = wins + 1 WHERE id = ?',
          <Object>[record.beyblade2Id],
        );
        if (record.beyblade1Id != record.beyblade2Id) {
          await txn.rawUpdate(
            'UPDATE $tableBeyblades SET losses = losses + 1 WHERE id = ?',
            <Object>[record.beyblade1Id],
          );
        }
      }

      return battleId;
    });
  }
}
