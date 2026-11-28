import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/beyblade.dart';
import '../../providers/beyblade_providers.dart';
import '../theme/app_theme.dart';
import '../widgets/beyblade_card.dart';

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
    HapticFeedback.mediumImpact();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      builder: (sheetContext) {
        return _BeybladeFormSheet(existing: existing);
      },
    );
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

    if (_searchController.text != searchQuery) {
      _searchController.value = TextEditingValue(
        text: searchQuery,
        selection: TextSelection.collapsed(offset: searchQuery.length),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: <Widget>[
            Icon(
              Icons.precision_manufacturing_rounded,
              color: AppTheme.electricBlue,
              size: 24,
            ),
            SizedBox(width: 10),
            Text('Garaje Beyblade'),
          ],
        ),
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
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const SizedBox(height: 8),
              TextField(
                controller: _searchController,
                onChanged: (value) {
                  ref
                      .read(beybladeSearchQueryProvider.notifier)
                      .setQuery(value);
                },
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Buscar por nombre, Blade, Ratchet o Bit...',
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
                      label: 'Todos',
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
                        label: type.labelEs,
                        icon: AppTheme.iconForType(type),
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
                          onTap: () => _openBeybladeForm(existing: bey),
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
  }
}

class _TypeFilterChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isSelected;
  final Color accentColor;
  final VoidCallback onSelected;

  const _TypeFilterChip({
    required this.label,
    this.icon,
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
      avatar: icon == null
          ? null
          : Icon(
              icon,
              size: 16,
              color: isSelected ? accentColor : AppTheme.textSecondary,
            ),
      label: Text(
        label,
        style: TextStyle(
          color: isSelected ? accentColor : AppTheme.textSecondary,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
        ),
      ),
      backgroundColor: AppTheme.surface,
      selectedColor: accentColor.withValues(alpha: 0.16),
      side: BorderSide(
        color: isSelected
            ? accentColor.withValues(alpha: 0.65)
            : AppTheme.borderSubtle,
        width: 1,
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
      child: Container(
        padding: const EdgeInsets.all(28),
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
              child: const Icon(
                Icons.catching_pokemon_rounded,
                color: AppTheme.electricBlue,
                size: 30,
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
                  : 'Registra tu primer Beyblade con su combinación Blade, Ratchet y Bit.',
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
    );
  }
}

final _formTypeSelectionProvider =
    NotifierProvider.autoDispose<_FormTypeNotifier, BeybladeType>(
  _FormTypeNotifier.new,
);

class _FormTypeNotifier extends AutoDisposeNotifier<BeybladeType> {
  @override
  BeybladeType build() => BeybladeType.attack;

  void select(BeybladeType type) {
    state = type;
  }
}

class _BeybladeFormSheet extends ConsumerStatefulWidget {
  final Beyblade? existing;

  const _BeybladeFormSheet({this.existing});

  @override
  ConsumerState<_BeybladeFormSheet> createState() => _BeybladeFormSheetState();
}

class _BeybladeFormSheetState extends ConsumerState<_BeybladeFormSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _bladeController;
  late final TextEditingController _ratchetController;
  late final TextEditingController _bitController;
  late final TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _bladeController = TextEditingController(text: existing?.blade ?? '');
    _ratchetController = TextEditingController(text: existing?.ratchet ?? '');
    _bitController = TextEditingController(text: existing?.bit ?? '');
    _notesController = TextEditingController(text: existing?.notes ?? '');

    if (existing != null) {
      Future<void>.microtask(() {
        if (!mounted) return;
        ref.read(_formTypeSelectionProvider.notifier).select(existing.type);
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bladeController.dispose();
    _ratchetController.dispose();
    _bitController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) return;

    final selectedType = ref.read(_formTypeSelectionProvider);
    final existing = widget.existing;

    final beyblade = Beyblade(
      id: existing?.id,
      name: _nameController.text.trim(),
      type: selectedType,
      blade: _bladeController.text.trim(),
      ratchet: _ratchetController.text.trim(),
      bit: _bitController.text.trim(),
      notes: _notesController.text.trim(),
      wins: existing?.wins ?? 0,
      losses: existing?.losses ?? 0,
      draws: existing?.draws ?? 0,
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
    final selectedType = ref.watch(_formTypeSelectionProvider);
    final isEditing = widget.existing != null;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, bottomInset + 24),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.borderSubtle,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isEditing ? 'Editar Beyblade' : 'Registrar Beyblade',
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Nombre del Beyblade *',
                  hintText: 'Ej. Dran Sword 3-60F',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ingresa el nombre del Beyblade';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              const Text(
                'Tipo de Beyblade',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: BeybladeType.values.map((type) {
                  final color = AppTheme.colorForType(type);
                  final isSelected = selectedType == type;
                  return ChoiceChip(
                    selected: isSelected,
                    showCheckmark: false,
                    avatar: Icon(
                      AppTheme.iconForType(type),
                      size: 16,
                      color: isSelected ? color : AppTheme.textSecondary,
                    ),
                    label: Text(
                      type.labelEs,
                      style: TextStyle(
                        color: isSelected ? color : AppTheme.textSecondary,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                    backgroundColor: AppTheme.background,
                    selectedColor: color.withValues(alpha: 0.16),
                    side: BorderSide(
                      color: isSelected
                          ? color.withValues(alpha: 0.7)
                          : AppTheme.borderSubtle,
                    ),
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      ref.read(_formTypeSelectionProvider.notifier).select(type);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextFormField(
                      controller: _bladeController,
                      style: const TextStyle(color: AppTheme.textPrimary),
                      decoration: const InputDecoration(
                        labelText: 'Blade',
                        hintText: 'Dran Sword',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _ratchetController,
                      style: const TextStyle(color: AppTheme.textPrimary),
                      decoration: const InputDecoration(
                        labelText: 'Ratchet',
                        hintText: '3-60',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _bitController,
                      style: const TextStyle(color: AppTheme.textPrimary),
                      decoration: const InputDecoration(
                        labelText: 'Bit',
                        hintText: 'Flat (F)',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _notesController,
                style: const TextStyle(color: AppTheme.textPrimary),
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notas / Estrategia',
                  hintText: 'Ej. Lanzamiento inclinado para Xtreme Dash...',
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.electricBlue,
                    foregroundColor: const Color(0xFF04131A),
                    padding: const EdgeInsets.symmetric(vertical: 14),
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
      ),
    );
  }
}
