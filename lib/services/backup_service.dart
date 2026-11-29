import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/database/database_helper.dart';
import '../models/battle_record.dart';
import '../models/beyblade.dart';

class BackupPayload {
  final int version;
  final DateTime exportedAt;
  final List<Beyblade> beyblades;
  final List<BattleRecord> battles;

  const BackupPayload({
    required this.version,
    required this.exportedAt,
    required this.beyblades,
    required this.battles,
  });
}

class BackupExportResult {
  final String filePath;
  final int beybladeCount;
  final int battleCount;

  const BackupExportResult({
    required this.filePath,
    required this.beybladeCount,
    required this.battleCount,
  });
}

class BackupService {
  final DatabaseHelper _dbHelper;

  const BackupService(this._dbHelper);

  static const int currentBackupSchemaVersion = 7;

  Future<BackupExportResult> exportAndShareBackup() async {
    final beyblades = await _dbHelper.getBeyblades();
    final battles = await _dbHelper.getBattles();
    final now = DateTime.now();

    final backupMap = <String, Object?>{
      'version': currentBackupSchemaVersion,
      'exportedAt': now.toIso8601String(),
      'beyblades': beyblades.map((b) => b.toMap()).toList(),
      'battles': battles.map((b) => b.toMap()).toList(),
    };

    final prettyJson = const JsonEncoder.withIndent('  ').convert(backupMap);
    final tempDir = await getTemporaryDirectory();
    final dateStamp = DateFormat('yyyyMMdd').format(now);
    final fileName = 'beyblade_stats_backup_$dateStamp.json';
    final filePath = p.join(tempDir.path, fileName);

    final file = File(filePath);
    await file.writeAsString(prettyJson, flush: true);

    await Share.shareXFiles(
      <XFile>[
        XFile(
          file.path,
          mimeType: 'application/json',
          name: fileName,
        ),
      ],
      subject: 'Respaldo Beyblade Stats ($dateStamp)',
      text:
          'Respaldo de Beyblade Stats: ${beyblades.length} Beyblades y ${battles.length} batallas.',
    );

    return BackupExportResult(
      filePath: file.path,
      beybladeCount: beyblades.length,
      battleCount: battles.length,
    );
  }

  /// Abre el selector de archivos para elegir un `.json`, valida su estructura
  /// y devuelve el `BackupPayload` listo para confirmar e importar.
  /// Devuelve `null` si el usuario canceló la selección.
  Future<BackupPayload?> pickAndValidateBackupFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: <String>['json'],
    );

    if (result == null || result.files.isEmpty) {
      return null;
    }

    final pickedPath = result.files.single.path;
    if (pickedPath == null || pickedPath.trim().isEmpty) {
      throw const FormatException(
        'No se pudo acceder a la ruta del archivo seleccionado.',
      );
    }

    final file = File(pickedPath);
    if (!file.existsSync()) {
      throw const FormatException('El archivo seleccionado no existe.');
    }

    final rawContent = await file.readAsString();
    final Object? decoded = jsonDecode(rawContent);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException(
        'El archivo JSON no contiene un objeto de respaldo válido.',
      );
    }

    if (!decoded.containsKey('beyblades') || !decoded.containsKey('battles')) {
      throw const FormatException(
        'El archivo JSON no tiene las secciones obligatorias "beyblades" y "battles".',
      );
    }

    final rawBeyblades = decoded['beyblades'];
    final rawBattles = decoded['battles'];

    if (rawBeyblades is! List<Object?> || rawBattles is! List<Object?>) {
      throw const FormatException(
        'El formato de las listas "beyblades" o "battles" es inválido.',
      );
    }

    final parsedBeyblades = <Beyblade>[];
    for (final item in rawBeyblades) {
      if (item is Map<String, Object?>) {
        parsedBeyblades.add(Beyblade.fromMap(item));
      } else {
        throw const FormatException(
          'Uno de los registros en "beyblades" tiene un formato inválido.',
        );
      }
    }

    final parsedBattles = <BattleRecord>[];
    for (final item in rawBattles) {
      if (item is Map<String, Object?>) {
        parsedBattles.add(BattleRecord.fromMap(item));
      } else {
        throw const FormatException(
          'Uno de los registros en "battles" tiene un formato inválido.',
        );
      }
    }

    final rawVersion = decoded['version'];
    final version =
        rawVersion is int ? rawVersion : currentBackupSchemaVersion;
    final rawExportedAt = decoded['exportedAt'];
    final exportedAt = rawExportedAt is String
        ? (DateTime.tryParse(rawExportedAt) ?? DateTime.now())
        : DateTime.now();

    return BackupPayload(
      version: version,
      exportedAt: exportedAt,
      beyblades: parsedBeyblades,
      battles: parsedBattles,
    );
  }

  Future<void> applyBackup(
    BackupPayload payload, {
    bool replaceExisting = true,
  }) async {
    await _dbHelper.restoreBackupData(
      beyblades: payload.beyblades,
      battles: payload.battles,
      replaceExisting: replaceExisting,
    );
  }
}
