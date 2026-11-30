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

class BeybladeBackupEntry {
  final Beyblade beyblade;
  final String? imageBase64;
  final String? imageExt;

  const BeybladeBackupEntry({
    required this.beyblade,
    this.imageBase64,
    this.imageExt,
  });

  bool get hasEmbeddedImage =>
      imageBase64 != null && imageBase64!.trim().isNotEmpty;
}

class BackupPayload {
  final int version;
  final DateTime exportedAt;
  final List<BeybladeBackupEntry> beybladeEntries;
  final List<BattleRecord> battles;

  const BackupPayload({
    required this.version,
    required this.exportedAt,
    required this.beybladeEntries,
    required this.battles,
  });

  List<Beyblade> get beyblades =>
      beybladeEntries.map((e) => e.beyblade).toList();

  int get embeddedImageCount =>
      beybladeEntries.where((e) => e.hasEmbeddedImage).length;
}

class BackupExportResult {
  final String filePath;
  final int beybladeCount;
  final int battleCount;
  final int imageCount;

  const BackupExportResult({
    required this.filePath,
    required this.beybladeCount,
    required this.battleCount,
    required this.imageCount,
  });
}

class BackupService {
  final DatabaseHelper _dbHelper;

  const BackupService(this._dbHelper);

  static const int currentBackupSchemaVersion = 7;
  static const String _imagesSubfolderName = 'beyblade_images';

  Map<String, Object?> _serializeBeybladeWithImage(Beyblade beyblade) {
    final map = Map<String, Object?>.of(beyblade.toMap());
    final imagePath = beyblade.imagePath;

    if (imagePath != null && imagePath.trim().isNotEmpty) {
      final imageFile = File(imagePath);
      if (imageFile.existsSync()) {
        try {
          final bytes = imageFile.readAsBytesSync();
          final rawExt = p.extension(imagePath).trim().toLowerCase();
          final resolvedExt = rawExt.isNotEmpty ? rawExt : '.jpg';
          map['imageBase64'] = base64Encode(bytes);
          map['imageExt'] = resolvedExt;
          return map;
        } catch (_) {
          // Si falla la lectura del archivo local, dejamos imageBase64 en null.
        }
      }
    }

    map['imageBase64'] = null;
    map['imageExt'] = null;
    return map;
  }

  Future<BackupExportResult> exportAndShareBackup() async {
    final beyblades = await _dbHelper.getBeyblades();
    final battles = await _dbHelper.getBattles();
    final now = DateTime.now();

    final serializedBeyblades = <Map<String, Object?>>[];
    var exportedImageCount = 0;

    for (final bey in beyblades) {
      final serialized = _serializeBeybladeWithImage(bey);
      if (serialized['imageBase64'] != null) {
        exportedImageCount++;
      }
      serializedBeyblades.add(serialized);
    }

    final backupMap = <String, Object?>{
      'version': currentBackupSchemaVersion,
      'exportedAt': now.toIso8601String(),
      'beyblades': serializedBeyblades,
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
          'Respaldo de Beyblade Stats: ${beyblades.length} Beyblades ($exportedImageCount fotos) y ${battles.length} batallas.',
    );

    return BackupExportResult(
      filePath: file.path,
      beybladeCount: beyblades.length,
      battleCount: battles.length,
      imageCount: exportedImageCount,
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

    final parsedBeybladeEntries = <BeybladeBackupEntry>[];
    for (final item in rawBeyblades) {
      if (item is Map<String, Object?>) {
        final beyblade = Beyblade.fromMap(item);
        final rawBase64 = item['imageBase64'];
        final rawExt = item['imageExt'];
        parsedBeybladeEntries.add(
          BeybladeBackupEntry(
            beyblade: beyblade,
            imageBase64: (rawBase64 is String && rawBase64.trim().isNotEmpty)
                ? rawBase64.trim()
                : null,
            imageExt: (rawExt is String && rawExt.trim().isNotEmpty)
                ? rawExt.trim()
                : null,
          ),
        );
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
      beybladeEntries: parsedBeybladeEntries,
      battles: parsedBattles,
    );
  }

  String _normalizeExtension(String? rawExt) {
    if (rawExt == null || rawExt.trim().isEmpty) return '.jpg';
    final cleaned = rawExt.trim().toLowerCase();
    return cleaned.startsWith('.') ? cleaned : '.$cleaned';
  }

  /// Reconstruye los archivos de imagen desde `imageBase64` en la carpeta
  /// persistente `beyblade_images/` y actualiza `imagePath` antes de insertar
  /// los registros en SQLite. Si un registro proviene de un `.json` antiguo
  /// sin `imageBase64`, deja `imagePath` en `null` (salvo que el archivo local
  /// original exista en el mismo dispositivo).
  Future<void> applyBackup(
    BackupPayload payload, {
    bool replaceExisting = true,
  }) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final imagesDir = Directory(p.join(docsDir.path, _imagesSubfolderName));
    if (!imagesDir.existsSync()) {
      await imagesDir.create(recursive: true);
    }

    final timestampMs = DateTime.now().millisecondsSinceEpoch;
    final restoredBeyblades = <Beyblade>[];

    for (var i = 0; i < payload.beybladeEntries.length; i++) {
      final entry = payload.beybladeEntries[i];
      final bey = entry.beyblade;

      if (entry.hasEmbeddedImage) {
        try {
          final decodedBytes = base64Decode(entry.imageBase64!);
          final ext = _normalizeExtension(entry.imageExt);
          final idPart = bey.id ?? i;
          final fileName = 'bey_${idPart}_${timestampMs}_$i$ext';
          final savedFile = File(p.join(imagesDir.path, fileName));
          await savedFile.writeAsBytes(decodedBytes, flush: true);

          restoredBeyblades.add(
            bey.copyWith(imagePath: savedFile.path),
          );
          continue;
        } catch (_) {
          // Si el base64 estuviera corrupto, limpiamos imagePath de forma segura
          restoredBeyblades.add(
            bey.copyWith(clearImagePath: true),
          );
          continue;
        }
      }

      // Compatibilidad con respaldos antiguos sin imageBase64:
      // conservamos imagePath en null para no apuntar a rutas inexistentes.
      restoredBeyblades.add(
        bey.copyWith(clearImagePath: true),
      );
    }

    await _dbHelper.restoreBackupData(
      beyblades: restoredBeyblades,
      battles: payload.battles,
      replaceExisting: replaceExisting,
    );
  }
}
