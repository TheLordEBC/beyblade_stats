import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/battle_record.dart';
import '../../models/beyblade.dart';
import '../../providers/beyblade_providers.dart';
import '../theme/app_theme.dart';
import '../widgets/beyblade_image_dialog.dart';
import 'garage_screen.dart';

class BeybladeDetailScreen extends ConsumerStatefulWidget {
  final Beyblade initialBeyblade;
  final List<Beyblade>? beybladeList;
  final int initialIndex;

  const BeybladeDetailScreen({
    super.key,
    required this.initialBeyblade,
    this.beybladeList,
    this.initialIndex = 0,
  });

  @override
  ConsumerState<BeybladeDetailScreen> createState() =>
      _BeybladeDetailScreenState();
}

class _BeybladeDetailScreenState extends ConsumerState<BeybladeDetailScreen> {
  late final PageController _pageController;
  late final ValueNotifier<int> _currentPageIndex;

  @override
  void initState() {
    super.initState();
    final total = widget.beybladeList?.length ?? 1;
    final safeStart = total > 0 ? widget.initialIndex.clamp(0, total - 1) : 0;
    _pageController = PageController(initialPage: safeStart);
    _currentPageIndex = ValueNotifier<int>(safeStart);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _currentPageIndex.dispose();
    super.dispose();
  }

  Beyblade _resolveLatest(Beyblade snapshot, List<Beyblade>? allBeyblades) {
    final targetId = snapshot.id;
    if (allBeyblades == null || targetId == null) return snapshot;
    for (final bey in allBeyblades) {
      if (bey.id == targetId) return bey;
    }
    return snapshot;
  }

  @override
  Widget build(BuildContext context) {
    final beybladesAsync = ref.watch(beybladeListProvider);
    final battlesAsync = ref.watch(battleHistoryProvider);
    final allLiveBeyblades = beybladesAsync.valueOrNull;
    final allBattles = battlesAsync.valueOrNull ?? const <BattleRecord>[];

    final sourceList =
        (widget.beybladeList != null && widget.beybladeList!.isNotEmpty)
            ? widget.beybladeList!
            : <Beyblade>[widget.initialBeyblade];

    final resolvedList = sourceList
        .map((snapshot) => _resolveLatest(snapshot, allLiveBeyblades))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Perfil del Beyblade'),
        actions: <Widget>[
          ValueListenableBuilder<int>(
            valueListenable: _currentPageIndex,
            builder: (context, pageIdx, _) {
              final safeIdx = resolvedList.isEmpty
                  ? 0
                  : pageIdx.clamp(0, resolvedList.length - 1);
              final currentBey = resolvedList[safeIdx];
              return IconButton(
                onPressed: () => showBeybladeFormModal(
                  context,
                  existing: currentBey,
                ),
                icon: const Icon(
                  Icons.edit_rounded,
                  color: AppTheme.electricBlue,
                ),
                tooltip: 'Editar Beyblade',
              );
            },
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        child: PageView.builder(
          controller: _pageController,
          scrollDirection: Axis.horizontal,
          itemCount: resolvedList.length,
          onPageChanged: (index) {
            HapticFeedback.selectionClick();
            _currentPageIndex.value = index;
          },
          itemBuilder: (context, pageIndex) {
            return _BeybladeProfileBody(
              beyblade: resolvedList[pageIndex],
              allBattles: allBattles,
            );
          },
        ),
      ),
    );
  }
}

class _BeybladeProfileBody extends ConsumerWidget {
  final Beyblade beyblade;
  final List<BattleRecord> allBattles;

  const _BeybladeProfileBody({
    required this.beyblade,
    required this.allBattles,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final beyAccent = AppTheme.accentForBeyblade(beyblade);
    final typeColor = AppTheme.colorForType(beyblade.type);
    final bladeTypeColor = AppTheme.colorForType(beyblade.bladeType);
    final bitTypeColor = AppTheme.colorForType(beyblade.bitType);
    final lineColor = AppTheme.colorForLine(beyblade.line);

    final hasValidPhoto = beyblade.imagePath != null &&
        beyblade.imagePath!.trim().isNotEmpty &&
        File(beyblade.imagePath!).existsSync();

    final beyId = beyblade.id;
    final ownBattles = beyId == null
        ? const <BattleRecord>[]
        : allBattles.where((b) => b.involvesBeyblade(beyId)).toList();

    var totalFinishes = const PlayerFinishBreakdown();
    if (beyId != null) {
      for (final battle in ownBattles) {
        totalFinishes = totalFinishes + battle.finishesForBeyblade(beyId);
      }
    }

    return LayoutBuilder(
          builder: (context, constraints) {
            final isCompact = constraints.maxWidth < 380;
            final horizontalPad = isCompact ? 14.0 : 20.0;

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPad,
                    10,
                    horizontalPad,
                    32,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
              // 1. Encabezado del Beyblade
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: beyAccent.withValues(alpha: 0.75),
                    width: 1.5,
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: beyAccent.withValues(alpha: 0.14),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        GestureDetector(
                          onTap: () => showBeybladeImageDialog(
                            context,
                            beyblade,
                          ),
                          child: Container(
                            width: 78,
                            height: 78,
                            decoration: BoxDecoration(
                              color: beyAccent.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: beyAccent,
                                width: 2,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: hasValidPhoto
                                ? Image.file(
                                    File(beyblade.imagePath!),
                                    fit: BoxFit.cover,
                                  )
                                : Center(
                                    child: AppTheme.buildTypeIcon(
                                      beyblade.type,
                                      size: 40,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: <Widget>[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: lineColor.withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: lineColor.withValues(alpha: 0.6),
                                      ),
                                    ),
                                    child: Text(
                                      '${beyblade.line.code} • ${beyblade.line.fullName.toUpperCase()}',
                                      style: TextStyle(
                                        color: lineColor,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                  AppTheme.buildSpinBadge(
                                    beyblade.spinDirection,
                                    showFullLabel: true,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                beyblade.name,
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: typeColor.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: typeColor.withValues(alpha: 0.5),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    AppTheme.buildTypeIcon(
                                      beyblade.type,
                                      size: 14,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'TIPO: ${beyblade.type.displayName.toUpperCase()}',
                                      style: TextStyle(
                                        color: typeColor,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Resumen de piezas: Lámina (con tipo), Trinquete (sin ícono), Punta (con tipo)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.background,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: _PartSummaryChip(
                              label: 'LÁMINA (BLADE)',
                              value: beyblade.blade.trim().isNotEmpty
                                  ? beyblade.blade.trim()
                                  : beyblade.name,
                              icon: AppTheme.buildTypeIcon(
                                beyblade.bladeType,
                                size: 15,
                              ),
                              accentColor: bladeTypeColor,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 32,
                            color: AppTheme.borderSubtle,
                            margin: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          Expanded(
                            child: _PartSummaryChip(
                              label: 'TRINQUETE',
                              value: beyblade.ratchet.trim().isNotEmpty
                                  ? beyblade.ratchet.trim()
                                  : '-',
                              accentColor: AppTheme.defenseTypeGreen,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 32,
                            color: AppTheme.borderSubtle,
                            margin: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          Expanded(
                            child: _PartSummaryChip(
                              label: 'PUNTA (BIT)',
                              value: beyblade.bit.trim().isNotEmpty
                                  ? beyblade.bit.trim()
                                  : '-',
                              icon: AppTheme.buildTypeIcon(
                                beyblade.bitType,
                                size: 15,
                              ),
                              accentColor: bitTypeColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Totales de Atributos
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _MiniAttributePill(
                            label: 'ATAQUE',
                            value: '${beyblade.totalAttack}',
                            color: AppTheme.attackTypeBlue,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _MiniAttributePill(
                            label: 'DEFENSA',
                            value: '${beyblade.totalDefense}',
                            color: AppTheme.defenseTypeGreen,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _MiniAttributePill(
                            label: 'RESISTENCIA',
                            value: '${beyblade.totalStamina}',
                            color: AppTheme.staminaTypeYellow,
                          ),
                        ),
                      ],
                    ),
                    if (beyblade.notes.trim().isNotEmpty) ...<Widget>[
                      const SizedBox(height: 12),
                      Text(
                        'NOTAS: ${beyblade.notes.trim()}',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // 2. Desglose de Rendimiento
              const Text(
                'DESGLOSE DE RENDIMIENTO EN COMBATE',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const Text(
                                'BATALLAS GANADAS / JUGADAS',
                                style: TextStyle(
                                  color: AppTheme.textMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.5,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 8,
                                runSpacing: 2,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: <Widget>[
                                  Text(
                                    '${beyblade.wins} / ${beyblade.totalMatches}',
                                    style: const TextStyle(
                                      color: AppTheme.textPrimary,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    '(${beyblade.wins}W - ${beyblade.losses}L - ${beyblade.draws}D)',
                                    style: const TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: <Widget>[
                            const Text(
                              'WIN RATE',
                              style: TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${beyblade.winRate.toStringAsFixed(1)}%',
                              style: TextStyle(
                                color: beyblade.totalMatches > 0
                                    ? beyAccent
                                    : AppTheme.textSecondary,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: (beyblade.winRate / 100.0).clamp(0.0, 1.0),
                        minHeight: 8,
                        backgroundColor: AppTheme.background,
                        valueColor: AlwaysStoppedAnimation<Color>(beyAccent),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _FinishMetricCounterCard(
                            title: 'Spin Finish',
                            pointsTag: '+1 PT',
                            count: totalFinishes.spinCount,
                            accentColor: AppTheme.emeraldGreen,
                            icon: Icons.cyclone_rounded,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _FinishMetricCounterCard(
                            title: 'Over Finish',
                            pointsTag: '+2 PTS',
                            count: totalFinishes.overCount,
                            accentColor: const Color(0xFF06B6D4),
                            icon: Icons.logout_rounded,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _FinishMetricCounterCard(
                            title: 'Burst Finish',
                            pointsTag: '+2 PTS',
                            count: totalFinishes.burstCount,
                            accentColor: AppTheme.goldAccent,
                            icon: Icons.flare_rounded,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _FinishMetricCounterCard(
                            title: 'Xtreme Finish',
                            pointsTag: '+3 PTS',
                            count: totalFinishes.xtremeCount,
                            accentColor: AppTheme.neonOrange,
                            icon: Icons.bolt_rounded,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // 3. Historial Propio de Batallas
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  const Text(
                    'HISTORIAL PROPIO DE BATALLAS',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                  Text(
                    '${ownBattles.length} combates',
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (ownBattles.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.history_rounded,
                        color: AppTheme.textMuted,
                        size: 32,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Sin batallas registradas para este Beyblade',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Elige este Beyblade en el Estadio y guarda una partida para ver su historial y desglose de finishes.',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              else ...<Widget>[
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: ownBattles.length > 4 ? 4 : ownBattles.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final battle = ownBattles[index];
                    return _IndividualBattleHistoryTile(
                      battle: battle,
                      currentBeybladeId: beyId!,
                      onDelete: battle.id == null
                          ? null
                          : () async {
                              HapticFeedback.lightImpact();
                              await ref
                                  .read(battleHistoryProvider.notifier)
                                  .deleteBattle(battle.id!);
                            },
                    );
                  },
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: beyAccent,
                      backgroundColor: beyAccent.withValues(alpha: 0.1),
                      side: BorderSide(
                        color: beyAccent.withValues(alpha: 0.45),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 13,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: AppTheme.surface,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(24),
                          ),
                        ),
                        builder: (_) => _FullOwnBattleHistorySheet(
                          beyblade: beyblade,
                          accentColor: beyAccent,
                        ),
                      );
                    },
                    icon: const Icon(Icons.history_rounded, size: 18),
                    label: Text(
                      'Ver historial completo (${ownBattles.length})',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      );
      },
    );
  }
}

class _PartSummaryChip extends StatelessWidget {
  final String label;
  final String value;
  final Widget? icon;
  final Color accentColor;

  const _PartSummaryChip({
    required this.label,
    required this.value,
    this.icon,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: const TextStyle(
            color: AppTheme.textMuted,
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Row(
          children: <Widget>[
            if (icon != null) ...<Widget>[
              icon!,
              const SizedBox(width: 5),
            ],
            Expanded(
              child: Text(
                value,
                style: TextStyle(
                  color: accentColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MiniAttributePill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniAttributePill({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _FinishMetricCounterCard extends StatelessWidget {
  final String title;
  final String pointsTag;
  final int count;
  final Color accentColor;
  final IconData icon;

  const _FinishMetricCounterCard({
    required this.title,
    required this.pointsTag,
    required this.count,
    required this.accentColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              size: 19,
              color: accentColor,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      pointsTag,
                      style: TextStyle(
                        color: accentColor,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '$count',
                  style: TextStyle(
                    color: accentColor,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IndividualBattleHistoryTile extends StatelessWidget {
  final BattleRecord battle;
  final int currentBeybladeId;
  final VoidCallback? onDelete;

  const _IndividualBattleHistoryTile({
    required this.battle,
    required this.currentBeybladeId,
    this.onDelete,
  });

  static const Color _standardWinnerColor = Color(0xFF00E676);
  static const Color _perfectGoldColor = Color(0xFFFFD700);

  @override
  Widget build(BuildContext context) {
    final formattedDate =
        DateFormat('dd/MM/yyyy • HH:mm').format(battle.timestamp);
    final isDraw = battle.isDraw;
    final isVictory = battle.didBeybladeWin(currentBeybladeId);
    final isPerfectVictory = battle.isPerfectVictoryFor(currentBeybladeId);

    final inTeam1 = battle.teamIdsForPlayer(1).contains(currentBeybladeId);
    final inTeam2 = battle.teamIdsForPlayer(2).contains(currentBeybladeId);
    final inTeam3 = battle.isThreePlayer &&
        battle.teamIdsForPlayer(3).contains(currentBeybladeId);

    final myScore = inTeam1
        ? battle.score1
        : (inTeam2 ? battle.score2 : (battle.score3 ?? 0));

    final rivals = <String>[];
    if (!inTeam1) {
      final label = battle.hasThreePlayerTeamData
          ? battle.displayPlayerName(1)
          : battle.beyblade1Name;
      rivals.add('$label (${battle.score1})');
    }
    if (!inTeam2) {
      final label = battle.hasThreePlayerTeamData
          ? battle.displayPlayerName(2)
          : battle.beyblade2Name;
      rivals.add('$label (${battle.score2})');
    }
    if (battle.isThreePlayer && !inTeam3) {
      final s3 = battle.score3 ?? 0;
      final label = battle.hasThreePlayerTeamData
          ? battle.displayPlayerName(3)
          : (battle.beyblade3Name ?? 'BLADER 3');
      rivals.add('$label ($s3)');
    }

    final statusLabel = isDraw
        ? 'EMPATE'
        : (isPerfectVictory
            ? 'VICTORIA PERFECTA'
            : (isVictory ? 'VICTORIA' : 'DERROTA'));

    final statusColor = isDraw
        ? AppTheme.textSecondary
        : (isPerfectVictory
            ? _perfectGoldColor
            : (isVictory ? _standardWinnerColor : const Color(0xFFEF4444)));

    final myFinishes = battle.finishesForBeyblade(currentBeybladeId);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: statusColor.withValues(alpha: isPerfectVictory ? 0.65 : 0.4),
          width: isPerfectVictory ? 1.5 : 1.0,
        ),
        boxShadow: isPerfectVictory
            ? <BoxShadow>[
                BoxShadow(
                  color: _perfectGoldColor.withValues(alpha: 0.14),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          if (isPerfectVictory) ...<Widget>[
                            const Icon(
                              Icons.workspace_premium_rounded,
                              size: 12,
                              color: _perfectGoldColor,
                            ),
                            const SizedBox(width: 4),
                          ],
                          Text(
                            statusLabel,
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      formattedDate,
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (onDelete != null)
                InkWell(
                  onTap: onDelete,
                  borderRadius: BorderRadius.circular(8),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Text(
                  'VS ${rivals.join(" • ")}',
                  style: TextStyle(
                    color: isPerfectVictory
                        ? _perfectGoldColor
                        : AppTheme.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isPerfectVictory
                        ? _perfectGoldColor.withValues(alpha: 0.55)
                        : AppTheme.borderSubtle,
                  ),
                ),
                child: Text(
                  '$myScore PTS',
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          if (myFinishes.totalFinishes > 0) ...<Widget>[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: <Widget>[
                if (myFinishes.spinCount > 0)
                  _SmallFinishTag(
                    text: '${myFinishes.spinCount}x Spin',
                    color: isPerfectVictory
                        ? _perfectGoldColor
                        : AppTheme.emeraldGreen,
                  ),
                if (myFinishes.overCount > 0)
                  _SmallFinishTag(
                    text: '${myFinishes.overCount}x Over',
                    color: isPerfectVictory
                        ? _perfectGoldColor
                        : AppTheme.electricBlue,
                  ),
                if (myFinishes.burstCount > 0)
                  _SmallFinishTag(
                    text: '${myFinishes.burstCount}x Burst',
                    color: isPerfectVictory
                        ? _perfectGoldColor
                        : AppTheme.goldAccent,
                  ),
                if (myFinishes.xtremeCount > 0)
                  _SmallFinishTag(
                    text: '${myFinishes.xtremeCount}x Xtreme',
                    color: isPerfectVictory
                        ? _perfectGoldColor
                        : AppTheme.neonOrange,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SmallFinishTag extends StatelessWidget {
  final String text;
  final Color color;

  const _SmallFinishTag({
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

enum _OwnBattleFilter {
  all('Todas'),
  victories('Victorias'),
  defeats('Derrotas'),
  perfect('Perfectas');

  final String label;
  const _OwnBattleFilter(this.label);
}

class _OwnBattleFilterNotifier extends AutoDisposeNotifier<_OwnBattleFilter> {
  @override
  _OwnBattleFilter build() => _OwnBattleFilter.all;

  void select(_OwnBattleFilter filter) {
    state = filter;
  }
}

final _ownBattleFilterProvider =
    NotifierProvider.autoDispose<_OwnBattleFilterNotifier, _OwnBattleFilter>(
  _OwnBattleFilterNotifier.new,
);

class _FullOwnBattleHistorySheet extends ConsumerWidget {
  final Beyblade beyblade;
  final Color accentColor;

  const _FullOwnBattleHistorySheet({
    required this.beyblade,
    required this.accentColor,
  });

  static const Color _perfectGoldColor = Color(0xFFFFD700);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final beyId = beyblade.id;
    final selectedFilter = ref.watch(_ownBattleFilterProvider);
    final allBattles =
        ref.watch(battleHistoryProvider).valueOrNull ?? const <BattleRecord>[];

    final ownBattles = beyId == null
        ? const <BattleRecord>[]
        : allBattles.where((b) => b.involvesBeyblade(beyId)).toList();

    final victoriesCount = beyId == null
        ? 0
        : ownBattles.where((b) => b.didBeybladeWin(beyId)).length;
    final defeatsCount = beyId == null
        ? 0
        : ownBattles
            .where((b) => !b.isDraw && !b.didBeybladeWin(beyId))
            .length;
    final perfectCount = beyId == null
        ? 0
        : ownBattles.where((b) => b.isPerfectVictoryFor(beyId)).length;

    final filteredBattles = beyId == null
        ? const <BattleRecord>[]
        : ownBattles.where((b) {
            switch (selectedFilter) {
              case _OwnBattleFilter.all:
                return true;
              case _OwnBattleFilter.victories:
                return b.didBeybladeWin(beyId);
              case _OwnBattleFilter.defeats:
                return !b.isDraw && !b.didBeybladeWin(beyId);
              case _OwnBattleFilter.perfect:
                return b.isPerfectVictoryFor(beyId);
            }
          }).toList();

    int countFor(_OwnBattleFilter filter) {
      switch (filter) {
        case _OwnBattleFilter.all:
          return ownBattles.length;
        case _OwnBattleFilter.victories:
          return victoriesCount;
        case _OwnBattleFilter.defeats:
          return defeatsCount;
        case _OwnBattleFilter.perfect:
          return perfectCount;
      }
    }

    Color colorFor(_OwnBattleFilter filter) {
      switch (filter) {
        case _OwnBattleFilter.all:
          return accentColor;
        case _OwnBattleFilter.victories:
          return AppTheme.emeraldGreen;
        case _OwnBattleFilter.defeats:
          return const Color(0xFFEF4444);
        case _OwnBattleFilter.perfect:
          return _perfectGoldColor;
      }
    }

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      minChildSize: 0.48,
      maxChildSize: 0.94,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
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
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Text(
                          'Historial Completo',
                          style: TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          beyblade.name,
                          style: TextStyle(
                            color: accentColor,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppTheme.textSecondary,
                    ),
                    tooltip: 'Cerrar',
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _OwnBattleFilter.values.map((filter) {
                    final isSelected = selectedFilter == filter;
                    final chipAccent = colorFor(filter);
                    final count = countFor(filter);
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        selected: isSelected,
                        showCheckmark: false,
                        label: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            if (filter == _OwnBattleFilter.perfect) ...<Widget>[
                              Icon(
                                Icons.workspace_premium_rounded,
                                size: 14,
                                color: isSelected
                                    ? _perfectGoldColor
                                    : AppTheme.textSecondary,
                              ),
                              const SizedBox(width: 4),
                            ],
                            Text(
                              '${filter.label} ($count)',
                              style: TextStyle(
                                color: isSelected
                                    ? chipAccent
                                    : AppTheme.textSecondary,
                                fontSize: 12,
                                fontWeight: isSelected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        backgroundColor: AppTheme.background,
                        selectedColor: chipAccent.withValues(alpha: 0.16),
                        side: BorderSide(
                          color: isSelected
                              ? chipAccent.withValues(alpha: 0.65)
                              : AppTheme.borderSubtle,
                        ),
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          ref
                              .read(_ownBattleFilterProvider.notifier)
                              .select(filter);
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: filteredBattles.isEmpty
                    ? Center(
                        child: Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: AppTheme.background,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppTheme.borderSubtle),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                selectedFilter == _OwnBattleFilter.perfect
                                    ? Icons.workspace_premium_rounded
                                    : Icons.filter_list_off_rounded,
                                color: AppTheme.textMuted,
                                size: 32,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Sin combates en "${selectedFilter.label}"',
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        itemCount: filteredBattles.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final battle = filteredBattles[index];
                          return _IndividualBattleHistoryTile(
                            battle: battle,
                            currentBeybladeId: beyId!,
                            onDelete: battle.id == null
                                ? null
                                : () async {
                                    HapticFeedback.lightImpact();
                                    await ref
                                        .read(battleHistoryProvider.notifier)
                                        .deleteBattle(battle.id!);
                                  },
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
