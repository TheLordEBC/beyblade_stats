import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/beyblade.dart';
import '../../providers/beyblade_providers.dart';
import '../theme/app_theme.dart';
import '../widgets/beyblade_card.dart';
import 'beyblade_detail_screen.dart';

Future<void> showBeybladeFormModal(
  BuildContext context, {
  Beyblade? existing,
}) async {
  HapticFeedback.mediumImpact();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppTheme.surface,
    builder: (sheetContext) {
      return _BeybladeFormSheet(existing: existing);
    },
  );
}

class GarageScreen extends ConsumerStatefulWidget {
  const GarageScreen({super.key});

  @override
  ConsumerState<GarageScreen> createState() => _GarageScreenState();
}

class _GarageScreenState extends ConsumerState<GarageScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openBeybladeForm({Beyblade? existing}) async {
    await showBeybladeFormModal(context, existing: existing);
  }

  void _openBeybladeDetail(
    List<Beyblade> visibleBeyblades,
    int initialIndex,
  ) {
    if (visibleBeyblades.isEmpty) return;
    final safeIndex = initialIndex.clamp(0, visibleBeyblades.length - 1);
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BeybladeDetailScreen(
          initialBeyblade: visibleBeyblades[safeIndex],
          beybladeList: visibleBeyblades,
          initialIndex: safeIndex,
        ),
      ),
    );
  }

  Future<void> _handleExportBackup() async {
    HapticFeedback.mediumImpact();
    try {
      final backupService = ref.read(backupServiceProvider);
      final result = await backupService.exportAndShareBackup();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.surfaceElevated,
          behavior: SnackBarBehavior.floating,
          content: Text(
            'Respaldo exportado: ${result.beybladeCount} Beyblades y ${result.battleCount} batallas.',
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
          content: Text(
            'Error al exportar respaldo: $e',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }
  }

  Future<void> _handleImportBackup() async {
    HapticFeedback.mediumImpact();
    try {
      final backupService = ref.read(backupServiceProvider);
      final payload = await backupService.pickAndValidateBackupFile();
      if (payload == null || !mounted) return;

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: AppTheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: AppTheme.borderSubtle),
            ),
            title: const Row(
              children: <Widget>[
                Icon(
                  Icons.restore_rounded,
                  color: AppTheme.electricBlue,
                  size: 24,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Importar Respaldo JSON',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 18,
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
                  const Text(
                    'El archivo seleccionado es válido y reemplazará los datos actuales por el siguiente respaldo:',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.borderSubtle),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '• ${payload.beyblades.length} Beyblades registrados',
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '• ${payload.embeddedImageCount} fotografías personalizadas',
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '• ${payload.battles.length} batallas en historial',
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '¿Deseas continuar y restaurar este respaldo?',
                    style: TextStyle(
                      color: AppTheme.neonOrange,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text(
                  'Cancelar',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.electricBlue,
                  foregroundColor: const Color(0xFF04131A),
                ),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                icon: const Icon(Icons.download_done_rounded, size: 18),
                label: const Text(
                  'Restaurar',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          );
        },
      );

      if (confirmed != true || !mounted) return;

      await backupService.applyBackup(payload, replaceExisting: true);
      await ref.read(beybladeListProvider.notifier).refresh();
      await ref.read(battleHistoryProvider.notifier).refresh();

      if (!mounted) return;
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.surfaceElevated,
          behavior: SnackBarBehavior.floating,
          content: Text(
            'Respaldo restaurado con éxito: ${payload.beyblades.length} Beyblades y ${payload.battles.length} batallas.',
            style: const TextStyle(
              color: AppTheme.emeraldGreen,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    } on FormatException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
          content: Text(
            'Archivo de respaldo inválido: ${e.message}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
          content: Text(
            'Error al importar respaldo: $e',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }
  }

  Future<void> _confirmDelete(Beyblade beyblade) async {
    final id = beyblade.id;
    if (id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppTheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppTheme.borderSubtle),
          ),
          title: const Text(
            'Eliminar Beyblade',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: Text(
            '¿Seguro que deseas eliminar a "${beyblade.name}" del Garaje?',
            style: const TextStyle(color: AppTheme.textSecondary),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(
                'Cancelar',
                style: TextStyle(color: AppTheme.textSecondary),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await ref.read(beybladeListProvider.notifier).deleteBeyblade(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final searchQuery = ref.watch(beybladeSearchQueryProvider);
    final selectedType = ref.watch(beybladeTypeFilterProvider);
    final filteredAsync = ref.watch(filteredBeybladesProvider);
    final allBeyblades =
        ref.watch(beybladeListProvider).valueOrNull ?? const <Beyblade>[];
    final totalCount = allBeyblades.length;
    int countByType(BeybladeType type) =>
        allBeyblades.where((b) => b.type == type).length;

    if (_searchController.text != searchQuery) {
      _searchController.value = TextEditingValue(
        text: searchQuery,
        selection: TextSelection.collapsed(offset: searchQuery.length),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: Image.asset(
                AppTheme.appLogoAsset,
                width: 26,
                height: 26,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.precision_manufacturing_rounded,
                  color: AppTheme.electricBlue,
                  size: 24,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Flexible(
              child: Text(
                'Garaje Beyblade X',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: <Widget>[
          PopupMenuButton<String>(
            tooltip: 'Respaldo de datos',
            color: AppTheme.surfaceElevated,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: AppTheme.borderSubtle),
            ),
            icon: const Icon(
              Icons.backup_outlined,
              color: AppTheme.electricBlue,
            ),
            onSelected: (value) {
              if (value == 'export') {
                _handleExportBackup();
              } else if (value == 'import') {
                _handleImportBackup();
              }
            },
            itemBuilder: (context) => <PopupMenuEntry<String>>[
              const PopupMenuItem<String>(
                value: 'export',
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.ios_share_rounded,
                      size: 19,
                      color: AppTheme.electricBlue,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Exportar respaldo (.json)',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const PopupMenuItem<String>(
                value: 'import',
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.file_open_outlined,
                      size: 19,
                      color: AppTheme.emeraldGreen,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Importar respaldo (.json)',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openBeybladeForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Nuevo Bey',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isCompact = constraints.maxWidth < 380;
            final horizontalPad = isCompact ? 14.0 : 20.0;

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
              const SizedBox(height: 8),
              TextField(
                controller: _searchController,
                textCapitalization: TextCapitalization.characters,
                inputFormatters: const <TextInputFormatter>[
                  UpperCaseTextFormatter(),
                ],
                onChanged: (value) {
                  ref
                      .read(beybladeSearchQueryProvider.notifier)
                      .setQuery(value.toUpperCase());
                },
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Buscar por nombre, blade, ratchet o bit...',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppTheme.textSecondary,
                  ),
                  suffixIcon: searchQuery.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            ref
                                .read(beybladeSearchQueryProvider.notifier)
                                .clear();
                          },
                          icon: const Icon(
                            Icons.close_rounded,
                            color: AppTheme.textSecondary,
                          ),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 14),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: <Widget>[
                    _TypeFilterChip(
                      label: 'Todos ($totalCount)',
                      isSelected: selectedType == null,
                      accentColor: AppTheme.electricBlue,
                      onSelected: () {
                        HapticFeedback.selectionClick();
                        ref.read(beybladeTypeFilterProvider.notifier).clear();
                      },
                    ),
                    const SizedBox(width: 8),
                    for (final type in BeybladeType.values) ...<Widget>[
                      _TypeFilterChip(
                        label: '${type.displayName} (${countByType(type)})',
                        beybladeType: type,
                        isSelected: selectedType == type,
                        accentColor: AppTheme.colorForType(type),
                        onSelected: () {
                          HapticFeedback.selectionClick();
                          ref
                              .read(beybladeTypeFilterProvider.notifier)
                              .setFilter(selectedType == type ? null : type);
                        },
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: filteredAsync.when(
                  data: (beyblades) {
                    if (beyblades.isEmpty) {
                      return _EmptyGarageState(
                        hasActiveFilters:
                            searchQuery.isNotEmpty || selectedType != null,
                        onClearFilters: () {
                          _searchController.clear();
                          ref
                              .read(beybladeSearchQueryProvider.notifier)
                              .clear();
                          ref
                              .read(beybladeTypeFilterProvider.notifier)
                              .clear();
                        },
                        onCreateFirst: () => _openBeybladeForm(),
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.only(bottom: 96),
                      itemCount: beyblades.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final bey = beyblades[index];
                        return BeybladeCard(
                          beyblade: bey,
                          onTap: () => _openBeybladeDetail(beyblades, index),
                          onDelete: () => _confirmDelete(bey),
                        );
                      },
                    );
                  },
                  loading: () => const Center(
                    child: CircularProgressIndicator(
                      color: AppTheme.electricBlue,
                    ),
                  ),
                  error: (error, _) => Center(
                    child: Text(
                      'Error al cargar el Garaje: $error',
                      style: const TextStyle(color: Color(0xFFEF4444)),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        ),
        );
        },
        ),
      ),
    );
  }
}

class _TypeFilterChip extends StatelessWidget {
  final String label;
  final BeybladeType? beybladeType;
  final bool isSelected;
  final Color accentColor;
  final VoidCallback onSelected;

  const _TypeFilterChip({
    required this.label,
    this.beybladeType,
    required this.isSelected,
    required this.accentColor,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      selected: isSelected,
      onSelected: (_) => onSelected(),
      showCheckmark: false,
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (beybladeType != null) ...<Widget>[
            AppTheme.buildTypeIcon(
              beybladeType!,
              size: 18,
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(
              color: isSelected ? accentColor : AppTheme.textSecondary,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ],
      ),
      backgroundColor: AppTheme.surface,
      selectedColor: accentColor.withValues(alpha: 0.2),
      side: BorderSide(
        color: isSelected
            ? accentColor.withValues(alpha: 0.85)
            : AppTheme.borderSubtle,
        width: isSelected ? 1.4 : 1,
      ),
    );
  }
}

class _EmptyGarageState extends StatelessWidget {
  final bool hasActiveFilters;
  final VoidCallback onClearFilters;
  final VoidCallback onCreateFirst;

  const _EmptyGarageState({
    required this.hasActiveFilters,
    required this.onClearFilters,
    required this.onCreateFirst,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 16),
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
                  color: AppTheme.electricBlue.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.all(10),
                child: Image.asset(
                  AppTheme.appLogoAsset,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.catching_pokemon_rounded,
                    color: AppTheme.electricBlue,
                    size: 30,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                hasActiveFilters
                    ? 'Sin resultados para este filtro'
                    : 'Tu Garaje está vacío',
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                hasActiveFilters
                    ? 'Prueba otra búsqueda o limpia los filtros activos.'
                    : 'Registra tu primer Beyblade X con línea BX/UX/CX, foto de bestia, color y estadísticas.',
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              if (hasActiveFilters)
                OutlinedButton.icon(
                  onPressed: onClearFilters,
                  icon: const Icon(Icons.filter_alt_off_rounded),
                  label: const Text('Limpiar filtros'),
                )
              else
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.neonOrange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                  onPressed: onCreateFirst,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text(
                    'Registrar Beyblade',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BeybladeFormDraft {
  final BeybladeType type;
  final BeybladeType bladeType;
  final BeybladeType bitType;
  final BeybladeLine line;
  final SpinDirection spinDirection;
  final String colorHex;
  final String? imagePath;
  final String bladeText;
  final String ratchetText;
  final String bitText;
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

  const _BeybladeFormDraft({
    this.type = BeybladeType.attack,
    this.bladeType = BeybladeType.attack,
    this.bitType = BeybladeType.attack,
    this.line = BeybladeLine.bx,
    this.spinDirection = SpinDirection.right,
    this.colorHex = Beyblade.defaultColorHex,
    this.imagePath,
    this.bladeText = '',
    this.ratchetText = '',
    this.bitText = '',
    this.bladeAttack = 50,
    this.bladeDefense = 30,
    this.bladeStamina = 30,
    this.ratchetAttack = 15,
    this.ratchetDefense = 15,
    this.ratchetStamina = 15,
    this.ratchetHeight = 60,
    this.bitAttack = 25,
    this.bitDefense = 20,
    this.bitStamina = 20,
    this.bitDash = 40,
    this.bitBurst = 80,
  });

  int get totalAttack => bladeAttack + ratchetAttack + bitAttack;
  int get totalDefense => bladeDefense + ratchetDefense + bitDefense;
  int get totalStamina => bladeStamina + ratchetStamina + bitStamina;

  String get generatedName {
    return Beyblade.buildAutoName(
      blade: bladeText,
      ratchet: ratchetText,
      bit: bitText,
    );
  }

  factory _BeybladeFormDraft.fromBeyblade(Beyblade bey) {
    return _BeybladeFormDraft(
      type: bey.type,
      bladeType: bey.bladeType,
      bitType: bey.bitType,
      line: bey.line,
      spinDirection: bey.spinDirection,
      colorHex: bey.colorHex,
      imagePath: bey.imagePath,
      bladeText: (bey.blade.isNotEmpty ? bey.blade : bey.name).toUpperCase(),
      ratchetText: bey.ratchet.toUpperCase(),
      bitText: bey.bit.toUpperCase(),
      bladeAttack: bey.bladeAttack,
      bladeDefense: bey.bladeDefense,
      bladeStamina: bey.bladeStamina,
      ratchetAttack: bey.ratchetAttack,
      ratchetDefense: bey.ratchetDefense,
      ratchetStamina: bey.ratchetStamina,
      ratchetHeight: bey.ratchetHeight,
      bitAttack: bey.bitAttack,
      bitDefense: bey.bitDefense,
      bitStamina: bey.bitStamina,
      bitDash: bey.bitDash,
      bitBurst: bey.bitBurst,
    );
  }

  _BeybladeFormDraft copyWith({
    BeybladeType? type,
    BeybladeType? bladeType,
    BeybladeType? bitType,
    BeybladeLine? line,
    SpinDirection? spinDirection,
    String? colorHex,
    String? imagePath,
    bool clearImagePath = false,
    String? bladeText,
    String? ratchetText,
    String? bitText,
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
    return _BeybladeFormDraft(
      type: type ?? this.type,
      bladeType: bladeType ?? this.bladeType,
      bitType: bitType ?? this.bitType,
      line: line ?? this.line,
      spinDirection: spinDirection ?? this.spinDirection,
      colorHex: colorHex ?? this.colorHex,
      imagePath: clearImagePath ? null : (imagePath ?? this.imagePath),
      bladeText: bladeText ?? this.bladeText,
      ratchetText: ratchetText ?? this.ratchetText,
      bitText: bitText ?? this.bitText,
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
}

class _BeybladeFormDraftNotifier
    extends AutoDisposeNotifier<_BeybladeFormDraft> {
  @override
  _BeybladeFormDraft build() => const _BeybladeFormDraft();

  void loadFromBeyblade(Beyblade beyblade) {
    state = _BeybladeFormDraft.fromBeyblade(beyblade);
  }

  /// Selector maestro: sincroniza automáticamente Lámina y Punta al mismo tipo.
  void setMasterType(BeybladeType type) {
    state = state.copyWith(
      type: type,
      bladeType: type,
      bitType: type,
    );
  }

  /// Edición independiente del tipo de Lámina (Blade) para combos híbridos.
  void setBladeType(BeybladeType bladeType) {
    state = state.copyWith(bladeType: bladeType);
  }

  /// Edición independiente del tipo de Punta (Bit) para combos híbridos.
  void setBitTypeManually(BeybladeType bitType) {
    state = state.copyWith(bitType: bitType);
  }

  void setLine(BeybladeLine line) {
    state = state.copyWith(line: line);
  }

  void setSpinDirection(SpinDirection direction) {
    state = state.copyWith(spinDirection: direction);
  }

  void setColorHex(String hex) {
    state = state.copyWith(colorHex: hex.toUpperCase());
  }

  void setImagePath(String? path) {
    if (path == null || path.trim().isEmpty) {
      state = state.copyWith(clearImagePath: true);
    } else {
      state = state.copyWith(imagePath: path);
    }
  }

  void setPartTexts({
    String? bladeText,
    String? ratchetText,
    String? bitText,
  }) {
    state = state.copyWith(
      bladeText: bladeText?.toUpperCase(),
      ratchetText: ratchetText?.toUpperCase(),
      bitText: bitText?.toUpperCase(),
    );
  }

  void updateStats({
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
    state = state.copyWith(
      bladeAttack: bladeAttack,
      bladeDefense: bladeDefense,
      bladeStamina: bladeStamina,
      ratchetAttack: ratchetAttack,
      ratchetDefense: ratchetDefense,
      ratchetStamina: ratchetStamina,
      ratchetHeight: ratchetHeight,
      bitAttack: bitAttack,
      bitDefense: bitDefense,
      bitStamina: bitStamina,
      bitDash: bitDash,
      bitBurst: bitBurst,
    );
  }
}

final _beybladeFormDraftProvider = NotifierProvider.autoDispose<
    _BeybladeFormDraftNotifier, _BeybladeFormDraft>(
  _BeybladeFormDraftNotifier.new,
);

class _BeybladeFormSheet extends ConsumerStatefulWidget {
  final Beyblade? existing;

  const _BeybladeFormSheet({this.existing});

  @override
  ConsumerState<_BeybladeFormSheet> createState() => _BeybladeFormSheetState();
}

class _BeybladeFormSheetState extends ConsumerState<_BeybladeFormSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final ImagePicker _imagePicker = ImagePicker();

  late final TextEditingController _bladeController;
  late final TextEditingController _ratchetController;
  late final TextEditingController _bitController;
  late final TextEditingController _notesController;
  late final TextEditingController _autoNameController;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final initialBlade = ((existing != null && existing.blade.isEmpty)
            ? existing.name
            : (existing?.blade ?? ''))
        .toUpperCase();
    final initialRatchet = (existing?.ratchet ?? '').toUpperCase();
    final initialBit = (existing?.bit ?? '').toUpperCase();

    _bladeController = TextEditingController(text: initialBlade);
    _ratchetController = TextEditingController(text: initialRatchet);
    _bitController = TextEditingController(text: initialBit);
    _notesController = TextEditingController(
      text: (existing?.notes ?? '').toUpperCase(),
    );
    _autoNameController = TextEditingController(
      text: Beyblade.buildAutoName(
        blade: initialBlade,
        ratchet: initialRatchet,
        bit: initialBit,
      ),
    );

    _bladeController.addListener(_onPartTextChanged);
    _ratchetController.addListener(_onPartTextChanged);
    _bitController.addListener(_onPartTextChanged);

    if (existing != null) {
      Future<void>.microtask(() {
        if (!mounted) return;
        ref
            .read(_beybladeFormDraftProvider.notifier)
            .loadFromBeyblade(existing);
      });
    }
  }

  void _onPartTextChanged() {
    final ratchetRaw = _ratchetController.text.trim();
    int? autoRatchetHeight;
    if (ratchetRaw.contains('-')) {
      final afterDash = ratchetRaw.split('-').last.trim();
      if (afterDash.isNotEmpty) {
        final parsedHeight = int.tryParse(afterDash);
        if (parsedHeight != null) {
          autoRatchetHeight = parsedHeight.clamp(0, 100);
        }
      }
    }

    final newAutoName = Beyblade.buildAutoName(
      blade: _bladeController.text,
      ratchet: _ratchetController.text,
      bit: _bitController.text,
    );
    if (_autoNameController.text != newAutoName) {
      _autoNameController.text = newAutoName;
    }
    if (mounted) {
      final draftNotifier = ref.read(_beybladeFormDraftProvider.notifier);
      draftNotifier.setPartTexts(
        bladeText: _bladeController.text,
        ratchetText: _ratchetController.text,
        bitText: _bitController.text,
      );
      if (autoRatchetHeight != null) {
        draftNotifier.updateStats(ratchetHeight: autoRatchetHeight);
      }
    }
  }

  @override
  void dispose() {
    _bladeController.removeListener(_onPartTextChanged);
    _ratchetController.removeListener(_onPartTextChanged);
    _bitController.removeListener(_onPartTextChanged);
    _bladeController.dispose();
    _ratchetController.dispose();
    _bitController.dispose();
    _notesController.dispose();
    _autoNameController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final pickedFile = await _imagePicker.pickImage(
        source: source,
        maxWidth: 900,
        maxHeight: 900,
        imageQuality: 85,
      );
      if (pickedFile != null && mounted) {
        HapticFeedback.selectionClick();
        ref
            .read(_beybladeFormDraftProvider.notifier)
            .setImagePath(pickedFile.path);
      }
    } on PlatformException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.surfaceElevated,
            content: Text(
              'No se pudo abrir la imagen: ${e.message ?? e.code}',
              style: const TextStyle(color: AppTheme.textPrimary),
            ),
          ),
        );
      }
    }
  }

  Future<void> _save() async {
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) return;

    final draft = ref.read(_beybladeFormDraftProvider);
    final existing = widget.existing;

    final generatedName = Beyblade.buildAutoName(
      blade: _bladeController.text,
      ratchet: _ratchetController.text,
      bit: _bitController.text,
    );

    if (generatedName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFFEF4444),
          content: Text(
            'Ingresa al menos la Lámina (Blade), Trinquete o Piñón para generar el nombre del Beyblade.',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ),
      );
      return;
    }

    final beyblade = Beyblade(
      id: existing?.id,
      name: generatedName,
      type: draft.type,
      bladeType: draft.bladeType,
      bitType: draft.bitType,
      line: draft.line,
      spinDirection: draft.spinDirection,
      colorHex: draft.colorHex,
      imagePath: draft.imagePath,
      blade: _bladeController.text.trim().toUpperCase(),
      ratchet: _ratchetController.text.trim().toUpperCase(),
      bit: _bitController.text.trim().toUpperCase(),
      notes: _notesController.text.trim().toUpperCase(),
      wins: existing?.wins ?? 0,
      losses: existing?.losses ?? 0,
      draws: existing?.draws ?? 0,
      bladeAttack: draft.bladeAttack,
      bladeDefense: draft.bladeDefense,
      bladeStamina: draft.bladeStamina,
      ratchetAttack: draft.ratchetAttack,
      ratchetDefense: draft.ratchetDefense,
      ratchetStamina: draft.ratchetStamina,
      ratchetHeight: draft.ratchetHeight,
      bitAttack: draft.bitAttack,
      bitDefense: draft.bitDefense,
      bitStamina: draft.bitStamina,
      bitDash: draft.bitDash,
      bitBurst: draft.bitBurst,
    );

    final notifier = ref.read(beybladeListProvider.notifier);
    if (existing == null) {
      await notifier.addBeyblade(beyblade);
    } else {
      await notifier.updateBeyblade(beyblade);
    }

    HapticFeedback.mediumImpact();
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(_beybladeFormDraftProvider);
    final draftNotifier = ref.read(_beybladeFormDraftProvider.notifier);
    final isEditing = widget.existing != null;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final selectedAccentColor = AppTheme.parseColorHex(draft.colorHex);

    final hasValidImage = draft.imagePath != null &&
        draft.imagePath!.trim().isNotEmpty &&
        File(draft.imagePath!).existsSync();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.92,
      minChildSize: 0.6,
      maxChildSize: 0.96,
      builder: (context, scrollController) {
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset + 20),
          child: Form(
            key: _formKey,
            child: ListView(
              controller: scrollController,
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
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      isEditing ? 'Editar Beyblade X' : 'Registrar Beyblade X',
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.background,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selectedAccentColor.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Text(
                        'ATQ ${draft.totalAttack} • DEF ${draft.totalDefense} • RES ${draft.totalStamina}',
                        style: const TextStyle(
                          color: AppTheme.electricBlue,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Selector de Imagen Local (Avatar / Bestia Bit)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.background,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: selectedAccentColor.withValues(alpha: 0.55),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: selectedAccentColor.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selectedAccentColor,
                            width: 2,
                          ),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: selectedAccentColor.withValues(alpha: 0.3),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: hasValidImage
                            ? Image.file(
                                File(draft.imagePath!),
                                fit: BoxFit.cover,
                              )
                            : Center(
                                child: AppTheme.buildTypeIcon(
                                  draft.type,
                                  size: 36,
                                  color: selectedAccentColor,
                                ),
                              ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Text(
                              'Avatar / Bestia Bit',
                              style: TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: <Widget>[
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    foregroundColor: AppTheme.electricBlue,
                                    side: BorderSide(
                                      color: AppTheme.electricBlue
                                          .withValues(alpha: 0.45),
                                    ),
                                  ),
                                  onPressed: () =>
                                      _pickImage(ImageSource.gallery),
                                  icon: const Icon(
                                    Icons.photo_library_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('Galería'),
                                ),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    foregroundColor: AppTheme.neonOrange,
                                    side: BorderSide(
                                      color: AppTheme.neonOrange
                                          .withValues(alpha: 0.45),
                                    ),
                                  ),
                                  onPressed: () =>
                                      _pickImage(ImageSource.camera),
                                  icon: const Icon(
                                    Icons.camera_alt_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('Cámara'),
                                ),
                                if (hasValidImage)
                                  IconButton(
                                    onPressed: () =>
                                        draftNotifier.setImagePath(null),
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      size: 18,
                                      color: AppTheme.textMuted,
                                    ),
                                    tooltip: 'Quitar imagen',
                                    visualDensity: VisualDensity.compact,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Selector de 9 Colores de Beyblade
                const Text(
                  'Color Principal del Beyblade',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: AppTheme.beybladeColorPalette.map((option) {
                    final isSelected =
                        draft.colorHex.toUpperCase() == option.hex.toUpperCase();
                    return Tooltip(
                      message: '${option.label} (${option.hex})',
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          draftNotifier.setColorHex(option.hex);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: option.color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.2),
                              width: isSelected ? 3.0 : 1.2,
                            ),
                            boxShadow: isSelected
                                ? <BoxShadow>[
                                    BoxShadow(
                                      color:
                                          option.color.withValues(alpha: 0.65),
                                      blurRadius: 12,
                                      spreadRadius: 1,
                                    ),
                                  ]
                                : null,
                          ),
                          child: isSelected
                              ? Icon(
                                  Icons.check_rounded,
                                  size: 20,
                                  color: AppTheme.foregroundForColor(
                                    option.color,
                                  ),
                                )
                              : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                // Selector Segmentado de Línea (BX / UX / CX)
                const Text(
                  'Línea Beyblade X (BX • UX • CX)',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<BeybladeLine>(
                  showSelectedIcon: false,
                  segments: BeybladeLine.values.map((line) {
                    return ButtonSegment<BeybladeLine>(
                      value: line,
                      label: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              line.code,
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              line.fullName,
                              style: const TextStyle(fontSize: 10),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                  selected: <BeybladeLine>{draft.line},
                  onSelectionChanged: (selection) {
                    if (selection.isEmpty) return;
                    HapticFeedback.selectionClick();
                    draftNotifier.setLine(selection.first);
                  },
                ),
                const SizedBox(height: 16),
                // Selector de Sentido de Giro (Derecha / Izquierda)
                const Text(
                  'Sentido de Giro',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<SpinDirection>(
                  showSelectedIcon: false,
                  segments: <ButtonSegment<SpinDirection>>[
                    ButtonSegment<SpinDirection>(
                      value: SpinDirection.right,
                      icon: const Icon(Icons.rotate_right_rounded, size: 18),
                      label: Text(
                        'Giro ${SpinDirection.right.displayName} (R)',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    ButtonSegment<SpinDirection>(
                      value: SpinDirection.left,
                      icon: const Icon(Icons.rotate_left_rounded, size: 18),
                      label: Text(
                        'Giro ${SpinDirection.left.displayName} (L)',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                  selected: <SpinDirection>{draft.spinDirection},
                  onSelectionChanged: (selection) {
                    if (selection.isEmpty) return;
                    HapticFeedback.selectionClick();
                    draftNotifier.setSpinDirection(selection.first);
                  },
                ),
                const SizedBox(height: 16),
                // Selector Maestro: Tipo de Bey (sincroniza Lámina y Punta por defecto)
                const Text(
                  'Tipo de Bey',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Actualiza por defecto la Lámina y la Punta; luego puedes editarlas por separado.',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: BeybladeType.values.map((type) {
                    final color = AppTheme.colorForType(type);
                    final isSelected = draft.type == type;
                    return ChoiceChip(
                      selected: isSelected,
                      showCheckmark: false,
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          AppTheme.buildTypeIcon(
                            type,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            type.displayName,
                            style: TextStyle(
                              color: isSelected
                                  ? color
                                  : AppTheme.textSecondary,
                              fontSize: 12.5,
                              fontWeight: isSelected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      backgroundColor: AppTheme.background,
                      selectedColor: color.withValues(alpha: 0.2),
                      side: BorderSide(
                        color: isSelected
                            ? color.withValues(alpha: 0.85)
                            : AppTheme.borderSubtle,
                        width: isSelected ? 1.5 : 1,
                      ),
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        draftNotifier.setMasterType(type);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                // 1. Sección Lámina (Blade) con "Tipo de Lámina"
                _PartStatsSectionCard(
                  title: '1. Lámina (Blade)',
                  accentColor: AppTheme.colorForType(draft.bladeType),
                  leadingIcon: AppTheme.buildTypeIcon(
                    draft.bladeType,
                    size: 18,
                  ),
                  typeSelector: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Tipo de Lámina',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: BeybladeType.values.map((type) {
                          final color = AppTheme.colorForType(type);
                          final isSelected = draft.bladeType == type;
                          return ChoiceChip(
                            selected: isSelected,
                            showCheckmark: false,
                            visualDensity: VisualDensity.compact,
                            label: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                AppTheme.buildTypeIcon(
                                  type,
                                  size: 15,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  type.displayName,
                                  style: TextStyle(
                                    color: isSelected
                                        ? color
                                        : AppTheme.textSecondary,
                                    fontSize: 12,
                                    fontWeight: isSelected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            backgroundColor: AppTheme.surface,
                            selectedColor: color.withValues(alpha: 0.2),
                            side: BorderSide(
                              color: isSelected
                                  ? color.withValues(alpha: 0.85)
                                  : AppTheme.borderSubtle,
                              width: isSelected ? 1.4 : 1,
                            ),
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              draftNotifier.setBladeType(type);
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                  partNameField: TextFormField(
                    controller: _bladeController,
                    textCapitalization: TextCapitalization.characters,
                    inputFormatters: const <TextInputFormatter>[
                      UpperCaseTextFormatter(),
                    ],
                    style: const TextStyle(color: AppTheme.textPrimary),
                    decoration: const InputDecoration(
                      labelText: 'Nombre de la Lámina (Blade) *',
                      hintText: 'EJ. DRANSWORD / WIZARDROD',
                    ),
                    validator: (value) {
                      if ((value == null || value.trim().isEmpty) &&
                          _ratchetController.text.trim().isEmpty &&
                          _bitController.text.trim().isEmpty) {
                        return 'Ingresa la Lámina (Blade) para generar el nombre';
                      }
                      return null;
                    },
                  ),
                  sliders: <Widget>[
                    _StatSliderRow(
                      label: 'Ataque',
                      value: draft.bladeAttack,
                      color: AppTheme.attackTypeBlue,
                      onChanged: (val) =>
                          draftNotifier.updateStats(bladeAttack: val),
                    ),
                    _StatSliderRow(
                      label: 'Defensa',
                      value: draft.bladeDefense,
                      color: AppTheme.defenseTypeGreen,
                      onChanged: (val) =>
                          draftNotifier.updateStats(bladeDefense: val),
                    ),
                    _StatSliderRow(
                      label: 'Resistencia',
                      value: draft.bladeStamina,
                      color: AppTheme.staminaTypeYellow,
                      onChanged: (val) =>
                          draftNotifier.updateStats(bladeStamina: val),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                // 2. Sección Trinquete (Ratchet) - Sin selector de tipo ni icono
                _PartStatsSectionCard(
                  title: '2. Trinquete (Ratchet)',
                  accentColor: AppTheme.defenseTypeGreen,
                  partNameField: TextFormField(
                    controller: _ratchetController,
                    keyboardType: TextInputType.number,
                    inputFormatters: const <TextInputFormatter>[
                      RatchetFormatter(),
                    ],
                    style: const TextStyle(color: AppTheme.textPrimary),
                    decoration: const InputDecoration(
                      labelText: 'Código del Trinquete (Ratchet)',
                      hintText: 'EJ. 3-60 / 7-55 / 9-80',
                    ),
                  ),
                  sliders: <Widget>[
                    _StatSliderRow(
                      label: 'Ataque',
                      value: draft.ratchetAttack,
                      color: AppTheme.attackTypeBlue,
                      onChanged: (val) =>
                          draftNotifier.updateStats(ratchetAttack: val),
                    ),
                    _StatSliderRow(
                      label: 'Defensa',
                      value: draft.ratchetDefense,
                      color: AppTheme.defenseTypeGreen,
                      onChanged: (val) =>
                          draftNotifier.updateStats(ratchetDefense: val),
                    ),
                    _StatSliderRow(
                      label: 'Resistencia',
                      value: draft.ratchetStamina,
                      color: AppTheme.staminaTypeYellow,
                      onChanged: (val) =>
                          draftNotifier.updateStats(ratchetStamina: val),
                    ),
                    _StatSliderRow(
                      label: 'Altura',
                      value: draft.ratchetHeight,
                      color: AppTheme.balanceTypeRed,
                      onChanged: (val) =>
                          draftNotifier.updateStats(ratchetHeight: val),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                // 3. Sección Piñón / Punta (Bit) con "Tipo de Punta"
                _PartStatsSectionCard(
                  title: '3. Piñón / Punta (Bit)',
                  accentColor: AppTheme.colorForType(draft.bitType),
                  leadingIcon: AppTheme.buildTypeIcon(
                    draft.bitType,
                    size: 18,
                  ),
                  typeSelector: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          const Text(
                            'Tipo de Punta',
                            style: TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (draft.bitType == draft.type)
                            const Text(
                              'Sincronizado con Tipo de Bey',
                              style: TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 10.5,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: BeybladeType.values.map((type) {
                          final color = AppTheme.colorForType(type);
                          final isSelected = draft.bitType == type;
                          return ChoiceChip(
                            selected: isSelected,
                            showCheckmark: false,
                            visualDensity: VisualDensity.compact,
                            label: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                AppTheme.buildTypeIcon(
                                  type,
                                  size: 15,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  type.displayName,
                                  style: TextStyle(
                                    color: isSelected
                                        ? color
                                        : AppTheme.textSecondary,
                                    fontSize: 12,
                                    fontWeight: isSelected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            backgroundColor: AppTheme.surface,
                            selectedColor: color.withValues(alpha: 0.2),
                            side: BorderSide(
                              color: isSelected
                                  ? color.withValues(alpha: 0.85)
                                  : AppTheme.borderSubtle,
                              width: isSelected ? 1.4 : 1,
                            ),
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              draftNotifier.setBitTypeManually(type);
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                  partNameField: TextFormField(
                    controller: _bitController,
                    textCapitalization: TextCapitalization.characters,
                    inputFormatters: const <TextInputFormatter>[
                      UpperCaseTextFormatter(),
                    ],
                    style: const TextStyle(color: AppTheme.textPrimary),
                    decoration: const InputDecoration(
                      labelText: 'Código o Nombre del Piñón (Bit)',
                      hintText: 'EJ. F / B / R / LF',
                    ),
                  ),
                  sliders: <Widget>[
                    _StatSliderRow(
                      label: 'Ataque',
                      value: draft.bitAttack,
                      color: AppTheme.attackTypeBlue,
                      onChanged: (val) =>
                          draftNotifier.updateStats(bitAttack: val),
                    ),
                    _StatSliderRow(
                      label: 'Defensa',
                      value: draft.bitDefense,
                      color: AppTheme.defenseTypeGreen,
                      onChanged: (val) =>
                          draftNotifier.updateStats(bitDefense: val),
                    ),
                    _StatSliderRow(
                      label: 'Resistencia',
                      value: draft.bitStamina,
                      color: AppTheme.staminaTypeYellow,
                      onChanged: (val) =>
                          draftNotifier.updateStats(bitStamina: val),
                    ),
                    _StatSliderRow(
                      label: 'Propulsión (Dash)',
                      value: draft.bitDash,
                      color: AppTheme.balanceTypeRed,
                      onChanged: (val) =>
                          draftNotifier.updateStats(bitDash: val),
                    ),
                    _StatSliderRow(
                      label: 'Explosión (Burst)',
                      value: draft.bitBurst,
                      color: AppTheme.cyberPurple,
                      onChanged: (val) =>
                          draftNotifier.updateStats(bitBurst: val),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _notesController,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: const <TextInputFormatter>[
                    UpperCaseTextFormatter(),
                  ],
                  style: const TextStyle(color: AppTheme.textPrimary),
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Notas / Estrategia',
                    hintText: 'EJ. LANZAMIENTO INCLINADO PARA XTREME DASH...',
                  ),
                ),
                const SizedBox(height: 16),
                // Campo de solo lectura inferior: Nombre del Bey generado automáticamente en MAYÚSCULAS
                TextFormField(
                  controller: _autoNameController,
                  readOnly: true,
                  style: TextStyle(
                    color: selectedAccentColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                  ),
                  decoration: InputDecoration(
                    labelText:
                        'Nombre del Bey (Generado automáticamente en MAYÚSCULAS)',
                    hintText: 'COMPLETA BLADE, RATCHET Y BIT ARRIBA...',
                    prefixIcon: Padding(
                      padding: const EdgeInsets.all(13),
                      child: AppTheme.buildTypeIcon(
                        draft.type,
                        size: 20,
                        color: selectedAccentColor,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: selectedAccentColor.withValues(alpha: 0.65),
                        width: 1.4,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: selectedAccentColor,
                        width: 1.8,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: selectedAccentColor,
                      foregroundColor:
                          AppTheme.foregroundForColor(selectedAccentColor),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _save,
                    icon: Icon(
                      isEditing ? Icons.check_rounded : Icons.save_rounded,
                    ),
                    label: Text(
                      isEditing ? 'Guardar Cambios' : 'Registrar en Garaje',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PartStatsSectionCard extends StatelessWidget {
  final String title;
  final Color accentColor;
  final Widget? leadingIcon;
  final Widget? typeSelector;
  final Widget partNameField;
  final List<Widget> sliders;

  const _PartStatsSectionCard({
    required this.title,
    required this.accentColor,
    this.leadingIcon,
    this.typeSelector,
    required this.partNameField,
    required this.sliders,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.45),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              if (leadingIcon != null) ...<Widget>[
                leadingIcon!,
                const SizedBox(width: 8),
              ],
              Text(
                title,
                style: TextStyle(
                  color: accentColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (typeSelector != null) typeSelector!,
          partNameField,
          const SizedBox(height: 10),
          ...sliders,
        ],
      ),
    );
  }
}

class _StatSliderRow extends StatefulWidget {
  final String label;
  final int value;
  final Color color;
  final ValueChanged<int> onChanged;

  const _StatSliderRow({
    required this.label,
    required this.value,
    required this.color,
    required this.onChanged,
  });

  @override
  State<_StatSliderRow> createState() => _StatSliderRowState();
}

class _StatSliderRowState extends State<_StatSliderRow> {
  late final TextEditingController _numController;
  final FocusNode _focusNode = FocusNode();
  late int _valueBeforeFocus;

  @override
  void initState() {
    super.initState();
    _valueBeforeFocus = widget.value.clamp(0, 100);
    _numController = TextEditingController(
      text: '$_valueBeforeFocus',
    );
    _focusNode.addListener(_handleFocusChange);
  }

  void _handleFocusChange() {
    if (_focusNode.hasFocus) {
      _valueBeforeFocus = widget.value.clamp(0, 100);
      _numController.clear();
    } else {
      if (_numController.text.trim().isEmpty) {
        final restored = _valueBeforeFocus.clamp(0, 100);
        _numController.text = '$restored';
        widget.onChanged(restored);
      } else {
        final clamped = widget.value.clamp(0, 100);
        if (_numController.text != '$clamped') {
          _numController.text = '$clamped';
        }
      }
    }
  }

  @override
  void didUpdateWidget(covariant _StatSliderRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    final clamped = widget.value.clamp(0, 100);
    if (!_focusNode.hasFocus && _numController.text != '$clamped') {
      _numController.text = '$clamped';
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    _numController.dispose();
    super.dispose();
  }

  void _onNumberTyped(String raw) {
    if (raw.trim().isEmpty) {
      return;
    }
    final parsed = int.tryParse(raw) ?? 0;
    final clamped = parsed.clamp(0, 100);
    if (parsed > 100) {
      _numController.value = const TextEditingValue(
        text: '100',
        selection: TextSelection.collapsed(offset: 3),
      );
    }
    widget.onChanged(clamped);
  }

  void _stepValue(int delta) {
    final current = widget.value.clamp(0, 100);
    final updated = (current + delta).clamp(0, 100);
    if (updated == current && _numController.text == '$updated') return;

    HapticFeedback.selectionClick();
    _valueBeforeFocus = updated;
    _numController.value = TextEditingValue(
      text: '$updated',
      selection: TextSelection.collapsed(offset: '$updated'.length),
    );
    widget.onChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    final clamped = widget.value.clamp(0, 100);
    final canDecrement = clamped > 0;
    final canIncrement = clamped < 100;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            widget.label,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            children: <Widget>[
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: widget.color,
                    inactiveTrackColor: AppTheme.surface,
                    thumbColor: widget.color,
                    overlayColor: widget.color.withValues(alpha: 0.16),
                    trackHeight: 4,
                    overlayShape: const RoundSliderOverlayShape(
                      overlayRadius: 14,
                    ),
                  ),
                  child: Slider(
                    value: clamped.toDouble(),
                    min: 0,
                    max: 100,
                    divisions: 100,
                    onChanged: (newVal) {
                      final rounded = newVal.round().clamp(0, 100);
                      _valueBeforeFocus = rounded;
                      if (_numController.text != '$rounded') {
                        _numController.value = TextEditingValue(
                          text: '$rounded',
                          selection: TextSelection.collapsed(
                            offset: '$rounded'.length,
                          ),
                        );
                      }
                      widget.onChanged(rounded);
                    },
                  ),
                ),
              ),
              const SizedBox(width: 4),
              _CompactStepButton(
                icon: Icons.remove_rounded,
                color: widget.color,
                enabled: canDecrement,
                onTap: () => _stepValue(-1),
              ),
              const SizedBox(width: 4),
              _CompactStepButton(
                icon: Icons.add_rounded,
                color: widget.color,
                enabled: canIncrement,
                onTap: () => _stepValue(1),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 52,
                child: TextField(
                  controller: _numController,
                  focusNode: _focusNode,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  style: TextStyle(
                    color: widget.color,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: true,
                    fillColor: AppTheme.surface,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 8,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: widget.color.withValues(alpha: 0.55),
                        width: 1.2,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: widget.color,
                        width: 1.6,
                      ),
                    ),
                  ),
                  onTap: () {
                    if (_numController.text.isNotEmpty) {
                      _valueBeforeFocus = widget.value.clamp(0, 100);
                      _numController.clear();
                    }
                  },
                  onChanged: _onNumberTyped,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompactStepButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final bool enabled;
  final VoidCallback onTap;

  const _CompactStepButton({
    required this.icon,
    required this.color,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 28,
      height: 28,
      child: Material(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: enabled ? onTap : null,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: enabled
                    ? color.withValues(alpha: 0.5)
                    : AppTheme.borderSubtle,
                width: 1,
              ),
            ),
            child: Icon(
              icon,
              size: 16,
              color: enabled ? color : AppTheme.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
