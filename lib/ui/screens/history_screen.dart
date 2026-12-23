import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/battle_record.dart';
import '../../models/beyblade.dart';
import '../../providers/beyblade_providers.dart';
import '../theme/app_theme.dart';
import 'beyblade_detail_screen.dart';

enum RankingSortCategory {
  winRate('Mejor Win Rate', null, AppTheme.goldAccent),
  perfectVictories('Victorias Perfectas', null, Color(0xFFFFD700)),
  attack('Más Ataque', BeybladeType.attack, AppTheme.attackTypeBlue),
  defense('Más Defensa', BeybladeType.defense, AppTheme.defenseTypeGreen),
  stamina('Más Resistencia', BeybladeType.stamina, AppTheme.staminaTypeYellow);

  final String label;
  final BeybladeType? beybladeType;
  final Color accentColor;

  const RankingSortCategory(this.label, this.beybladeType, this.accentColor);
}

class RankingCategoryNotifier extends Notifier<RankingSortCategory> {
  @override
  RankingSortCategory build() => RankingSortCategory.winRate;

  void selectCategory(RankingSortCategory category) {
    state = category;
  }
}

final rankingCategoryProvider =
    NotifierProvider<RankingCategoryNotifier, RankingSortCategory>(
  RankingCategoryNotifier.new,
);

enum _BattleTimeCategory {
  today('Hoy', Icons.today_rounded, true),
  yesterday('Ayer', Icons.history_rounded, false),
  thisMonth('Este mes', Icons.date_range_rounded, false),
  thisYear('Este año', Icons.calendar_month_rounded, false),
  previousYears('Años anteriores', Icons.inventory_2_outlined, false);

  final String label;
  final IconData icon;
  final bool expandByDefault;

  const _BattleTimeCategory(this.label, this.icon, this.expandByDefault);
}

class _BattleSubGroup {
  final String storageKey;
  final String label;
  final IconData icon;
  final bool showDateInCard;
  final List<BattleRecord> battles;

  const _BattleSubGroup({
    required this.storageKey,
    required this.label,
    required this.icon,
    required this.showDateInCard,
    required this.battles,
  });
}

class _TimeCategoryBattleGroup {
  final _BattleTimeCategory category;
  final List<BattleRecord> battles;
  final List<_BattleSubGroup> subGroups;

  const _TimeCategoryBattleGroup({
    required this.category,
    required this.battles,
    this.subGroups = const <_BattleSubGroup>[],
  });

  bool get isToday => category == _BattleTimeCategory.today;
  bool get hasSubGroups => subGroups.isNotEmpty;
  bool get showDateInCard =>
      category != _BattleTimeCategory.today &&
      category != _BattleTimeCategory.yesterday;
}

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  static const List<String> _spanishMonthsShort = <String>[
    'Ene',
    'Feb',
    'Mar',
    'Abr',
    'May',
    'Jun',
    'Jul',
    'Ago',
    'Sep',
    'Oct',
    'Nov',
    'Dic',
  ];

  static const List<String> _spanishMonthsFull = <String>[
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre',
  ];

  Map<int, int> _computePerfectWinsMap(List<BattleRecord> battles) {
    final counts = <int, int>{};
    for (final battle in battles) {
      if (battle.isPerfectVictory) {
        for (final wId in battle.winningBeybladeIds) {
          counts[wId] = (counts[wId] ?? 0) + 1;
        }
      }
    }
    return counts;
  }

  List<Beyblade> _computeTop3(
    List<Beyblade> allBeyblades,
    RankingSortCategory category,
    Map<int, int> perfectWinsMap,
  ) {
    final sorted = List<Beyblade>.of(allBeyblades)
      ..sort((a, b) {
        switch (category) {
          case RankingSortCategory.winRate:
            final aHasMatches = a.totalMatches > 0 ? 1 : 0;
            final bHasMatches = b.totalMatches > 0 ? 1 : 0;
            if (aHasMatches != bHasMatches) {
              return bHasMatches.compareTo(aHasMatches);
            }
            final rateCmp = b.winRate.compareTo(a.winRate);
            if (rateCmp != 0) return rateCmp;
            final winsCmp = b.wins.compareTo(a.wins);
            if (winsCmp != 0) return winsCmp;
            return a.name.compareTo(b.name);
          case RankingSortCategory.perfectVictories:
            final aPerfect = a.id != null ? (perfectWinsMap[a.id!] ?? 0) : 0;
            final bPerfect = b.id != null ? (perfectWinsMap[b.id!] ?? 0) : 0;
            final perfectCmp = bPerfect.compareTo(aPerfect);
            if (perfectCmp != 0) return perfectCmp;
            final rateCmp = b.winRate.compareTo(a.winRate);
            if (rateCmp != 0) return rateCmp;
            final winsCmp = b.wins.compareTo(a.wins);
            if (winsCmp != 0) return winsCmp;
            return a.name.compareTo(b.name);
          case RankingSortCategory.attack:
            final cmp = b.totalAttack.compareTo(a.totalAttack);
            if (cmp != 0) return cmp;
            return b.winRate.compareTo(a.winRate);
          case RankingSortCategory.defense:
            final cmp = b.totalDefense.compareTo(a.totalDefense);
            if (cmp != 0) return cmp;
            return b.winRate.compareTo(a.winRate);
          case RankingSortCategory.stamina:
            final cmp = b.totalStamina.compareTo(a.totalStamina);
            if (cmp != 0) return cmp;
            return b.winRate.compareTo(a.winRate);
        }
      });

    return sorted.take(3).toList();
  }

  List<_BattleSubGroup> _buildDaySubGroups(List<BattleRecord> monthBattles) {
    final byDay = <DateTime, List<BattleRecord>>{};
    for (final battle in monthBattles) {
      final localTs = battle.timestamp.toLocal();
      final dayKey = DateTime(localTs.year, localTs.month, localTs.day);
      byDay.putIfAbsent(dayKey, () => <BattleRecord>[]).add(battle);
    }

    final sortedDays = byDay.keys.toList()..sort((a, b) => b.compareTo(a));
    return sortedDays.map((dayKey) {
      final monthShort = _spanishMonthsShort[(dayKey.month - 1).clamp(0, 11)];
      return _BattleSubGroup(
        storageKey: 'sub_day_${dayKey.year}_${dayKey.month}_${dayKey.day}',
        label: '${dayKey.day} $monthShort ${dayKey.year}',
        icon: Icons.event_rounded,
        showDateInCard: false,
        battles: byDay[dayKey]!,
      );
    }).toList();
  }

  List<_BattleSubGroup> _buildMonthSubGroups(List<BattleRecord> yearBattles) {
    final byMonth = <DateTime, List<BattleRecord>>{};
    for (final battle in yearBattles) {
      final localTs = battle.timestamp.toLocal();
      final monthKey = DateTime(localTs.year, localTs.month, 1);
      byMonth.putIfAbsent(monthKey, () => <BattleRecord>[]).add(battle);
    }

    final sortedMonths = byMonth.keys.toList()..sort((a, b) => b.compareTo(a));
    return sortedMonths.map((monthKey) {
      final monthFull = _spanishMonthsFull[(monthKey.month - 1).clamp(0, 11)];
      return _BattleSubGroup(
        storageKey: 'sub_month_${monthKey.year}_${monthKey.month}',
        label: '$monthFull ${monthKey.year}',
        icon: Icons.calendar_today_rounded,
        showDateInCard: true,
        battles: byMonth[monthKey]!,
      );
    }).toList();
  }

  List<_TimeCategoryBattleGroup> _groupBattlesByTimeCategory(
    List<BattleRecord> battles,
  ) {
    if (battles.isEmpty) return const <_TimeCategoryBattleGroup>[];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    final buckets = <_BattleTimeCategory, List<BattleRecord>>{
      for (final cat in _BattleTimeCategory.values) cat: <BattleRecord>[],
    };

    for (final battle in battles) {
      final localTs = battle.timestamp.toLocal();
      final day = DateTime(localTs.year, localTs.month, localTs.day);

      if (day == today) {
        buckets[_BattleTimeCategory.today]!.add(battle);
      } else if (day == yesterday) {
        buckets[_BattleTimeCategory.yesterday]!.add(battle);
      } else if (localTs.year == now.year && localTs.month == now.month) {
        buckets[_BattleTimeCategory.thisMonth]!.add(battle);
      } else if (localTs.year == now.year) {
        buckets[_BattleTimeCategory.thisYear]!.add(battle);
      } else {
        buckets[_BattleTimeCategory.previousYears]!.add(battle);
      }
    }

    final result = <_TimeCategoryBattleGroup>[];
    for (final cat in _BattleTimeCategory.values) {
      final catBattles = buckets[cat]!;
      if (catBattles.isEmpty) continue;

      final List<_BattleSubGroup> subGroups;
      if (cat == _BattleTimeCategory.thisMonth) {
        subGroups = _buildDaySubGroups(catBattles);
      } else if (cat == _BattleTimeCategory.thisYear) {
        subGroups = _buildMonthSubGroups(catBattles);
      } else {
        subGroups = const <_BattleSubGroup>[];
      }

      result.add(
        _TimeCategoryBattleGroup(
          category: cat,
          battles: catBattles,
          subGroups: subGroups,
        ),
      );
    }
    return result;
  }

  Future<void> _showTop10FinishModal({
    required BuildContext context,
    required String categoryTitle,
    required String pointsBadge,
    required String unitLabel,
    required Color accentColor,
    required IconData categoryIcon,
    required FinishCategoryLeader leaderData,
  }) async {
    HapticFeedback.mediumImpact();
    final maxCount = leaderData.count > 0 ? leaderData.count : 1;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          minChildSize: 0.48,
          maxChildSize: 0.92,
          builder: (context, scrollController) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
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
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: accentColor.withValues(alpha: 0.55),
                          ),
                        ),
                        child: Icon(
                          categoryIcon,
                          size: 19,
                          color: accentColor,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Top 10 • $categoryTitle',
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              'Ranking de $unitLabel acumulados ($pointsBadge)',
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppTheme.textSecondary,
                        ),
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Cerrar',
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (leaderData.top10.isEmpty)
                    Expanded(
                      child: Center(
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: AppTheme.background,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppTheme.borderSubtle),
                          ),
                          child: const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                Icons.emoji_events_outlined,
                                color: AppTheme.textMuted,
                                size: 32,
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Sin registros en esta categoría aún',
                                style: TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    Expanded(
                      child: ListView.separated(
                        controller: scrollController,
                        itemCount: leaderData.top10.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final entry = leaderData.top10[index];
                          final rank = index + 1;
                          final isTop1 = entry.count == leaderData.count;
                          final rankColor = isTop1
                              ? const Color(0xFFFFD700)
                              : (rank == 2
                                  ? const Color(0xFFC0C0C0)
                                  : (rank == 3
                                      ? const Color(0xFFCD7F32)
                                      : AppTheme.textSecondary));
                          final ratio = (entry.count / maxCount).clamp(0.0, 1.0);
                          final photoPath = entry.beyblade.imagePath;
                          final hasPhoto = photoPath != null &&
                              photoPath.trim().isNotEmpty &&
                              File(photoPath).existsSync();

                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.background,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isTop1
                                    ? accentColor.withValues(alpha: 0.6)
                                    : AppTheme.borderSubtle,
                                width: isTop1 ? 1.4 : 1.0,
                              ),
                            ),
                            child: Row(
                              children: <Widget>[
                                SizedBox(
                                  width: 28,
                                  child: Text(
                                    '#$rank',
                                    style: TextStyle(
                                      color: rankColor,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 36,
                                  height: 36,
                                  child: hasPhoto
                                      ? Image.file(
                                          File(photoPath),
                                          fit: BoxFit.contain,
                                        )
                                      : Center(
                                          child: AppTheme.buildTypeIcon(
                                            entry.beyblade.type,
                                            size: 24,
                                          ),
                                        ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      Row(
                                        children: <Widget>[
                                          Expanded(
                                            child: Text(
                                              entry.beyblade.name,
                                              style: const TextStyle(
                                                color: AppTheme.textPrimary,
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w800,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            '${entry.count} $unitLabel',
                                            style: TextStyle(
                                              color: accentColor,
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 5),
                                      ClipRRect(
                                        borderRadius:
                                            BorderRadius.circular(999),
                                        child: LinearProgressIndicator(
                                          value: ratio,
                                          minHeight: 4,
                                          backgroundColor: AppTheme.surface,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                            isTop1
                                                ? accentColor
                                                : accentColor.withValues(
                                                    alpha: 0.72,
                                                  ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final beybladesAsync = ref.watch(beybladeListProvider);
    final battlesAsync = ref.watch(battleHistoryProvider);
    final selectedCategory = ref.watch(rankingCategoryProvider);
    final finishLeaders = ref.watch(topFinishLeadersProvider);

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
                  Icons.workspace_premium_rounded,
                  color: AppTheme.electricBlue,
                  size: 24,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Text('Ranking'),
          ],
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
                child: CustomScrollView(
                  slivers: <Widget>[
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPad,
                        8,
                        horizontalPad,
                        0,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                    const Text(
                      'PODIO OLÍMPICO • TOP 3 BEYBLADES',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: RankingSortCategory.values.map((category) {
                          final isSelected = selectedCategory == category;
                          final chipColor = isSelected
                              ? category.accentColor
                              : AppTheme.textSecondary;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              selected: isSelected,
                              showCheckmark: false,
                              label: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  if (category.beybladeType != null)
                                    AppTheme.buildTypeIcon(
                                      category.beybladeType!,
                                      size: 18,
                                    )
                                  else if (category ==
                                      RankingSortCategory.perfectVictories)
                                    Icon(
                                      Icons.workspace_premium_rounded,
                                      size: 16,
                                      color: chipColor,
                                    )
                                  else
                                    Icon(
                                      Icons.emoji_events_rounded,
                                      size: 16,
                                      color: chipColor,
                                    ),
                                  const SizedBox(width: 6),
                                  Text(
                                    category.label,
                                    style: TextStyle(
                                      color: chipColor,
                                      fontWeight: isSelected
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              backgroundColor: AppTheme.surface,
                              selectedColor: category.accentColor
                                  .withValues(alpha: 0.16),
                              side: BorderSide(
                                color: isSelected
                                    ? category.accentColor
                                        .withValues(alpha: 0.65)
                                    : AppTheme.borderSubtle,
                              ),
                              onSelected: (_) {
                                HapticFeedback.selectionClick();
                                ref
                                    .read(rankingCategoryProvider.notifier)
                                    .selectCategory(category);
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    beybladesAsync.when(
                      data: (beyblades) {
                        final perfectWinsMap = _computePerfectWinsMap(
                          battlesAsync.valueOrNull ?? const <BattleRecord>[],
                        );
                        final top3 = _computeTop3(
                          beyblades,
                          selectedCategory,
                          perfectWinsMap,
                        );
                        if (top3.isEmpty) {
                          return Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: AppTheme.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppTheme.borderSubtle),
                            ),
                            child: const Text(
                              'Registra Beyblades y combates para desbloquear el podio.',
                              style: TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 13,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          );
                        }
                        return _OlympicPodiumSection(
                          topBeyblades: top3,
                          category: selectedCategory,
                          perfectWinsMap: perfectWinsMap,
                          onTapBeyblade: (bey) {
                            HapticFeedback.selectionClick();
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    BeybladeDetailScreen(initialBeyblade: bey),
                              ),
                            );
                          },
                        );
                      },
                      loading: () => const SizedBox(
                        height: 120,
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppTheme.electricBlue,
                          ),
                        ),
                      ),
                      error: (err, _) => Text(
                        'Error al cargar ranking: $err',
                        style: const TextStyle(color: Color(0xFFEF4444)),
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      'LÍDERES POR TIPO DE FINISH',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _TopFinishesGridSection(
                      summary: finishLeaders,
                      onTapCategory: (title, badge, unit, color, icon, data) {
                        _showTop10FinishModal(
                          context: context,
                          categoryTitle: title,
                          pointsBadge: badge,
                          unitLabel: unit,
                          accentColor: color,
                          categoryIcon: icon,
                          leaderData: data,
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'HISTORIAL DE BATALLAS',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
            battlesAsync.when(
              data: (battles) {
                if (battles.isEmpty) {
                  return SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverToBoxAdapter(
                      child: Container(
                        padding: const EdgeInsets.all(28),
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
                              size: 36,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'Aún no hay batallas guardadas',
                              style: TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Usa el marcador del Estadio y guarda el resultado al finalizar un combate.',
                              style: TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 13,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                final timeGroups = _groupBattlesByTimeCategory(battles);

                return SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPad,
                    0,
                    horizontalPad,
                    32,
                  ),
                  sliver: SliverList.separated(
                    itemCount: timeGroups.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final group = timeGroups[index];
                      return _TimeCategoryBattleGroupTile(
                        group: group,
                        onDeleteBattle: (battleId) async {
                          HapticFeedback.lightImpact();
                          await ref
                              .read(battleHistoryProvider.notifier)
                              .deleteBattle(battleId);
                        },
                      );
                    },
                  ),
                );
              },
              loading: () => const SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(
                    color: AppTheme.electricBlue,
                  ),
                ),
              ),
              error: (error, _) => SliverFillRemaining(
                child: Center(
                  child: Text(
                    'Error al cargar batallas: $error',
                    style: const TextStyle(color: Color(0xFFEF4444)),
                  ),
                ),
              ),
            ),
          ],
        ),
        ),
        );
        },
        ),
      ),
    );
  }
}

class _OlympicPodiumSection extends StatelessWidget {
  final List<Beyblade> topBeyblades;
  final RankingSortCategory category;
  final Map<int, int> perfectWinsMap;
  final ValueChanged<Beyblade> onTapBeyblade;

  const _OlympicPodiumSection({
    required this.topBeyblades,
    required this.category,
    required this.perfectWinsMap,
    required this.onTapBeyblade,
  });

  static const Color _goldColor = Color(0xFFFFD700);
  static const Color _silverColor = Color(0xFFC0C0C0);
  static const Color _bronzeColor = Color(0xFFCD7F32);

  String _primaryMetricText(Beyblade bey) {
    switch (category) {
      case RankingSortCategory.winRate:
        return '${bey.winRate.toStringAsFixed(1)}%';
      case RankingSortCategory.perfectVictories:
        final count = bey.id != null ? (perfectWinsMap[bey.id!] ?? 0) : 0;
        return '$count ${count == 1 ? "Perfecta" : "Perfectas"}';
      case RankingSortCategory.attack:
        return '${bey.totalAttack} ATQ';
      case RankingSortCategory.defense:
        return '${bey.totalDefense} DEF';
      case RankingSortCategory.stamina:
        return '${bey.totalStamina} RES';
    }
  }

  String _secondaryMetricText(Beyblade bey) {
    switch (category) {
      case RankingSortCategory.winRate:
        return '${bey.wins}W-${bey.losses}L-${bey.draws}D';
      case RankingSortCategory.perfectVictories:
        return '${bey.wins}W • ${bey.winRate.toStringAsFixed(0)}%';
      case RankingSortCategory.attack:
        return 'B:${bey.bladeAttack}•R:${bey.ratchetAttack}•P:${bey.bitAttack}';
      case RankingSortCategory.defense:
        return 'B:${bey.bladeDefense}•R:${bey.ratchetDefense}•P:${bey.bitDefense}';
      case RankingSortCategory.stamina:
        return 'B:${bey.bladeStamina}•R:${bey.ratchetStamina}•P:${bey.bitStamina}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final first = topBeyblades.isNotEmpty ? topBeyblades[0] : null;
    final second = topBeyblades.length > 1 ? topBeyblades[1] : null;
    final third = topBeyblades.length > 2 ? topBeyblades[2] : null;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        // Izquierda: 2º Lugar (Plata)
        Expanded(
          flex: 10,
          child: second != null
              ? _OlympicPodiumCard(
                  rank: 2,
                  beyblade: second,
                  medalColor: _silverColor,
                  borderThickness: 2.0,
                  minHeight: 194,
                  topPadding: 11,
                  imageMaxSize: 76,
                  primaryMetric: _primaryMetricText(second),
                  secondaryMetric: _secondaryMetricText(second),
                  metricAccent: category.accentColor,
                  onTap: () => onTapBeyblade(second),
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(width: 8),
        // Centro: 1º Lugar (Oro - Más alta y ancha)
        Expanded(
          flex: 12,
          child: first != null
              ? _OlympicPodiumCard(
                  rank: 1,
                  beyblade: first,
                  medalColor: _goldColor,
                  borderThickness: 2.5,
                  minHeight: 222,
                  topPadding: 14,
                  imageMaxSize: 94,
                  isChampion: true,
                  primaryMetric: _primaryMetricText(first),
                  secondaryMetric: _secondaryMetricText(first),
                  metricAccent: category.accentColor,
                  onTap: () => onTapBeyblade(first),
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(width: 8),
        // Derecha: 3º Lugar (Bronce - Ligeramente más baja que el 2º)
        Expanded(
          flex: 10,
          child: third != null
              ? _OlympicPodiumCard(
                  rank: 3,
                  beyblade: third,
                  medalColor: _bronzeColor,
                  borderThickness: 2.0,
                  minHeight: 180,
                  topPadding: 10,
                  imageMaxSize: 70,
                  primaryMetric: _primaryMetricText(third),
                  secondaryMetric: _secondaryMetricText(third),
                  metricAccent: category.accentColor,
                  onTap: () => onTapBeyblade(third),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _OlympicPodiumCard extends StatelessWidget {
  final int rank;
  final Beyblade beyblade;
  final Color medalColor;
  final double borderThickness;
  final double minHeight;
  final double topPadding;
  final double imageMaxSize;
  final bool isChampion;
  final String primaryMetric;
  final String secondaryMetric;
  final Color metricAccent;
  final VoidCallback onTap;

  const _OlympicPodiumCard({
    required this.rank,
    required this.beyblade,
    required this.medalColor,
    required this.borderThickness,
    required this.minHeight,
    required this.topPadding,
    required this.imageMaxSize,
    this.isChampion = false,
    required this.primaryMetric,
    required this.secondaryMetric,
    required this.metricAccent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final beyColor = AppTheme.accentForBeyblade(beyblade);
    final hasPhoto = beyblade.imagePath != null &&
        beyblade.imagePath!.trim().isNotEmpty &&
        File(beyblade.imagePath!).existsSync();

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.fromLTRB(9, topPadding, 9, 10),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              gradient: isChampion
                  ? LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        medalColor.withValues(alpha: 0.14),
                        AppTheme.surface,
                      ],
                    )
                  : null,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: medalColor,
                width: borderThickness,
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: medalColor.withValues(alpha: isChampion ? 0.22 : 0.10),
                  blurRadius: isChampion ? 18 : 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final avatarSize =
                    (constraints.maxWidth * (isChampion ? 0.88 : 0.84))
                        .clamp(52.0, imageMaxSize);

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    // 1. Arriba: Badge de posición centrado
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: medalColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: medalColor.withValues(alpha: 0.65),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          if (isChampion) ...<Widget>[
                            Icon(
                              Icons.emoji_events_rounded,
                              size: 12,
                              color: medalColor,
                            ),
                            const SizedBox(width: 3),
                          ],
                          Text(
                            '#$rank',
                            style: TextStyle(
                              color: medalColor,
                              fontSize: isChampion ? 12 : 11,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: isChampion ? 10 : 8),
                    // 2. Centro: Imagen limpia del Beyblade sin marco ni fondo de color
                    SizedBox(
                      width: avatarSize,
                      height: avatarSize,
                      child: Stack(
                        alignment: Alignment.center,
                        children: <Widget>[
                          Positioned(
                            bottom: 2,
                            child: Container(
                              width: avatarSize * 0.62,
                              height: 8,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                boxShadow: <BoxShadow>[
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.45),
                                    blurRadius: 10,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (hasPhoto)
                            Image.file(
                              File(beyblade.imagePath!),
                              width: avatarSize,
                              height: avatarSize,
                              fit: BoxFit.contain,
                            )
                          else
                            AppTheme.buildTypeIcon(
                              beyblade.type,
                              size: avatarSize * 0.62,
                              color: beyColor,
                            ),
                        ],
                      ),
                    ),
                    SizedBox(height: isChampion ? 9 : 7),
                    // 3. Debajo de la imagen: Nombre compacto en 1 línea
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        beyblade.name,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: isChampion ? 11.5 : 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    // 4. Abajo: Estadística principal destacada + récord compacto
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        primaryMetric,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        style: TextStyle(
                          color: isChampion ? medalColor : metricAccent,
                          fontSize: isChampion ? 18.5 : 16,
                          fontWeight: FontWeight.w900,
                          height: 1.05,
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        secondaryMetric,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

typedef _OnTapFinishCategory = void Function(
  String title,
  String pointsBadge,
  String unitLabel,
  Color accentColor,
  IconData categoryIcon,
  FinishCategoryLeader leaderData,
);

class _TopFinishesGridSection extends StatelessWidget {
  final TopFinishLeadersSummary summary;
  final _OnTapFinishCategory onTapCategory;

  const _TopFinishesGridSection({
    required this.summary,
    required this.onTapCategory,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: _TopFinishLeaderCard(
                  title: 'Top Spin',
                  pointsBadge: '+1',
                  unitLabel: 'Spin',
                  leaderData: summary.topSpin,
                  accentColor: AppTheme.emeraldGreen,
                  onTap: () => onTapCategory(
                    'Spin Finish',
                    '+1',
                    'Spin',
                    AppTheme.emeraldGreen,
                    Icons.cyclone_rounded,
                    summary.topSpin,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _TopFinishLeaderCard(
                  title: 'Top Over',
                  pointsBadge: '+2',
                  unitLabel: 'Over',
                  leaderData: summary.topOver,
                  accentColor: const Color(0xFF06B6D4),
                  onTap: () => onTapCategory(
                    'Over Finish',
                    '+2',
                    'Over',
                    const Color(0xFF06B6D4),
                    Icons.logout_rounded,
                    summary.topOver,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: _TopFinishLeaderCard(
                  title: 'Top Burst',
                  pointsBadge: '+2',
                  unitLabel: 'Burst',
                  leaderData: summary.topBurst,
                  accentColor: AppTheme.goldAccent,
                  onTap: () => onTapCategory(
                    'Burst Finish',
                    '+2',
                    'Burst',
                    AppTheme.goldAccent,
                    Icons.flare_rounded,
                    summary.topBurst,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _TopFinishLeaderCard(
                  title: 'Top Xtreme',
                  pointsBadge: '+3',
                  unitLabel: 'Xtreme',
                  leaderData: summary.topXtreme,
                  accentColor: AppTheme.neonOrange,
                  onTap: () => onTapCategory(
                    'Xtreme Finish',
                    '+3',
                    'Xtreme',
                    AppTheme.neonOrange,
                    Icons.bolt_rounded,
                    summary.topXtreme,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TopFinishLeaderCard extends StatefulWidget {
  final String title;
  final String pointsBadge;
  final String unitLabel;
  final FinishCategoryLeader leaderData;
  final Color accentColor;
  final VoidCallback onTap;

  const _TopFinishLeaderCard({
    required this.title,
    required this.pointsBadge,
    required this.unitLabel,
    required this.leaderData,
    required this.accentColor,
    required this.onTap,
  });

  @override
  State<_TopFinishLeaderCard> createState() => _TopFinishLeaderCardState();
}

class _TopFinishLeaderCardState extends State<_TopFinishLeaderCard> {
  Timer? _rotationTimer;
  late final ValueNotifier<int> _currentIndexNotifier;

  @override
  void initState() {
    super.initState();
    _currentIndexNotifier = ValueNotifier<int>(0);
    _configureRotationTimer();
  }

  @override
  void didUpdateWidget(covariant _TopFinishLeaderCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldKey = oldWidget.leaderData.concatenatedLeaderNames;
    final newKey = widget.leaderData.concatenatedLeaderNames;
    final oldCount = oldWidget.leaderData.tiedLeaders.length;
    final newCount = widget.leaderData.tiedLeaders.length;

    if (oldKey != newKey || oldCount != newCount) {
      _currentIndexNotifier.value = 0;
      _configureRotationTimer();
    }
  }

  void _configureRotationTimer() {
    _rotationTimer?.cancel();
    _rotationTimer = null;

    final tiedCount = widget.leaderData.tiedLeaders.length;
    if (tiedCount > 1) {
      _rotationTimer = Timer.periodic(
        const Duration(seconds: 3),
        (_) {
          if (!mounted) return;
          final count = widget.leaderData.tiedLeaders.length;
          if (count <= 1) return;
          _currentIndexNotifier.value =
              (_currentIndexNotifier.value + 1) % count;
        },
      );
    }
  }

  @override
  void dispose() {
    _rotationTimer?.cancel();
    _currentIndexNotifier.dispose();
    super.dispose();
  }

  String _shortBladeName(Beyblade bey) {
    final blade = bey.blade.trim();
    return blade.isNotEmpty ? blade : bey.name;
  }

  Widget _buildCleanMiniImage(Beyblade bey, {double size = 38}) {
    final photoPath = bey.imagePath;
    final hasPhoto = photoPath != null &&
        photoPath.trim().isNotEmpty &&
        File(photoPath).existsSync();

    return SizedBox(
      width: size,
      height: size,
      child: hasPhoto
          ? Image.file(
              File(photoPath),
              fit: BoxFit.contain,
            )
          : Center(
              child: AppTheme.buildTypeIcon(
                bey.type,
                size: size * 0.72,
              ),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final leader = widget.leaderData.leader;
    final hasData = widget.leaderData.hasData && leader != null;
    final tiedLeaders = widget.leaderData.tiedLeaders.isNotEmpty
        ? widget.leaderData.tiedLeaders
        : (leader != null ? <Beyblade>[leader] : const <Beyblade>[]);
    final hasTie = tiedLeaders.length > 1;

    return Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: hasData
                  ? widget.accentColor.withValues(alpha: 0.55)
                  : AppTheme.borderSubtle,
              width: hasData ? 1.2 : 1.0,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // 1. Fila superior: Título + badge de puntos + flecha >
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Flexible(
                    child: Text(
                      widget.title.toUpperCase(),
                      style: TextStyle(
                        color: widget.accentColor,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5.5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: widget.accentColor.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          widget.pointsBadge,
                          style: TextStyle(
                            color: widget.accentColor,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 15,
                        color: widget.accentColor.withValues(alpha: 0.8),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // 2. Cuerpo compacto horizontal (rotación suave cada 3s si hay empate)
              if (!hasData)
                const SizedBox(
                  height: 38,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Sin datos',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                )
              else
                ValueListenableBuilder<int>(
                  valueListenable: _currentIndexNotifier,
                  builder: (context, currentIdx, _) {
                    final safeIdx = currentIdx.clamp(0, tiedLeaders.length - 1);
                    final activeBey = tiedLeaders[safeIdx];

                    return AnimatedSwitcher(
                      duration: const Duration(milliseconds: 400),
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: child,
                      ),
                      child: Row(
                        key: ValueKey<String>(
                          '${activeBey.id ?? activeBey.name}_$safeIdx',
                        ),
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: <Widget>[
                          _buildCleanMiniImage(activeBey, size: 38),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  _shortBladeName(activeBey),
                                  style: const TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: <Widget>[
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          '${widget.leaderData.count} ${widget.unitLabel}',
                                          style: TextStyle(
                                            color: widget.accentColor,
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w900,
                                            height: 1.05,
                                          ),
                                          maxLines: 1,
                                        ),
                                      ),
                                    ),
                                    if (hasTie) ...<Widget>[
                                      const SizedBox(width: 4),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 5,
                                          vertical: 1.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.background,
                                          borderRadius:
                                              BorderRadius.circular(5),
                                          border: Border.all(
                                            color: AppTheme.borderSubtle,
                                          ),
                                        ),
                                        child: Text(
                                          '${safeIdx + 1}/${tiedLeaders.length}',
                                          style: const TextStyle(
                                            color: AppTheme.textSecondary,
                                            fontSize: 8.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimeCategoryBattleGroupTile extends StatelessWidget {
  final _TimeCategoryBattleGroup group;
  final ValueChanged<int> onDeleteBattle;

  const _TimeCategoryBattleGroupTile({
    required this.group,
    required this.onDeleteBattle,
  });

  @override
  Widget build(BuildContext context) {
    final accentColor =
        group.isToday ? AppTheme.electricBlue : AppTheme.textSecondary;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: group.isToday
              ? AppTheme.electricBlue.withValues(alpha: 0.45)
              : AppTheme.borderSubtle,
        ),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
        ),
        child: ExpansionTile(
          key: PageStorageKey<String>(
            'time_group_${group.category.name}',
          ),
          initiallyExpanded: group.category.expandByDefault,
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          iconColor: accentColor,
          collapsedIconColor: AppTheme.textSecondary,
          leading: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              group.category.icon,
              size: 18,
              color: accentColor,
            ),
          ),
          title: Text(
            group.category.label,
            style: TextStyle(
              color: group.isToday
                  ? AppTheme.textPrimary
                  : AppTheme.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.background,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: Text(
                  '${group.battles.length} ${group.battles.length == 1 ? "batalla" : "batallas"}',
                  style: TextStyle(
                    color: accentColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.expand_more_rounded),
            ],
          ),
          children: group.hasSubGroups
              ? List<Widget>.generate(group.subGroups.length, (idx) {
                  final subGroup = group.subGroups[idx];
                  return Padding(
                    padding: EdgeInsets.only(top: idx == 0 ? 4 : 8),
                    child: _NestedBattleSubGroupTile(
                      subGroup: subGroup,
                      onDeleteBattle: onDeleteBattle,
                    ),
                  );
                })
              : List<Widget>.generate(group.battles.length, (idx) {
                  final battle = group.battles[idx];
                  return Padding(
                    padding: EdgeInsets.only(top: idx == 0 ? 4 : 10),
                    child: _BattleHistoryCard(
                      battle: battle,
                      showDate: group.showDateInCard,
                      onDelete: battle.id == null
                          ? null
                          : () => onDeleteBattle(battle.id!),
                    ),
                  );
                }),
        ),
      ),
    );
  }
}

class _NestedBattleSubGroupTile extends StatelessWidget {
  final _BattleSubGroup subGroup;
  final ValueChanged<int> onDeleteBattle;

  const _NestedBattleSubGroupTile({
    required this.subGroup,
    required this.onDeleteBattle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.background.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: AppTheme.borderSubtle.withValues(alpha: 0.75),
        ),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
        ),
        child: ExpansionTile(
          key: PageStorageKey<String>(subGroup.storageKey),
          initiallyExpanded: false,
          dense: true,
          tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
          childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
          iconColor: AppTheme.electricBlue,
          collapsedIconColor: AppTheme.textMuted,
          leading: Icon(
            subGroup.icon,
            size: 16,
            color: AppTheme.textMuted,
          ),
          title: Text(
            subGroup.label,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: Text(
                  '${subGroup.battles.length} ${subGroup.battles.length == 1 ? "batalla" : "batallas"}',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.expand_more_rounded, size: 19),
            ],
          ),
          children: List<Widget>.generate(subGroup.battles.length, (idx) {
            final battle = subGroup.battles[idx];
            return Padding(
              padding: EdgeInsets.only(top: idx == 0 ? 4 : 8),
              child: _BattleHistoryCard(
                battle: battle,
                showDate: subGroup.showDateInCard,
                onDelete: battle.id == null
                    ? null
                    : () => onDeleteBattle(battle.id!),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _BattleHistoryCard extends StatelessWidget {
  final BattleRecord battle;
  final bool showDate;
  final VoidCallback? onDelete;

  const _BattleHistoryCard({
    required this.battle,
    this.showDate = false,
    this.onDelete,
  });

  static const Color _standardWinnerColor = Color(0xFF00E676);
  static const Color _perfectGoldColor = Color(0xFFFFD700);
  static const Color _player1Green = Color(0xFF22C55E);
  static const Color _player2Blue = Color(0xFF3B82F6);
  static const Color _player3Red = Color(0xFFEF4444);

  @override
  Widget build(BuildContext context) {
    final formattedTime = showDate
        ? DateFormat('dd/MM/yy • HH:mm').format(battle.timestamp)
        : DateFormat('HH:mm').format(battle.timestamp);
    final isThreePlayer = battle.isThreePlayer;
    final winPlayer = battle.winningPlayerNumber;
    final isPerfectVictory = battle.isPerfectVictory;

    final isP1Winner = winPlayer == 1;
    final isP2Winner = winPlayer == 2;
    final isP3Winner = isThreePlayer && winPlayer == 3;

    final String? winnerName;
    if (winPlayer == null) {
      winnerName = null;
    } else if (isThreePlayer) {
      winnerName = battle.displayPlayerName(winPlayer);
    } else {
      winnerName = isP1Winner ? battle.beyblade1Name : battle.beyblade2Name;
    }

    final winnerHighlightColor =
        isPerfectVictory ? _perfectGoldColor : _standardWinnerColor;

    final String? threePlayerMetaBadge = isThreePlayer
        ? (battle.targetScore != null
            ? '3J • Meta ${battle.targetScore}P'
            : '3J')
        : null;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isPerfectVictory
              ? _perfectGoldColor.withValues(alpha: 0.45)
              : AppTheme.borderSubtle,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(
                    Icons.schedule_rounded,
                    size: 13,
                    color: AppTheme.textMuted,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    formattedTime,
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (threePlayerMetaBadge != null) ...<Widget>[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: Text(
                        threePlayerMetaBadge,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (winnerName != null)
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: winnerHighlightColor.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color:
                                  winnerHighlightColor.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                isPerfectVictory
                                    ? Icons.workspace_premium_rounded
                                    : Icons.emoji_events_rounded,
                                size: 12,
                                color: winnerHighlightColor,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  winnerName,
                                  style: TextStyle(
                                    color: winnerHighlightColor,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.textMuted.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'EMPATE',
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    if (onDelete != null) ...<Widget>[
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: onDelete,
                        borderRadius: BorderRadius.circular(8),
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(
                            Icons.delete_outline_rounded,
                            size: 17,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (!isThreePlayer)
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    battle.beyblade1Name,
                    style: TextStyle(
                      color: isP1Winner
                          ? winnerHighlightColor
                          : AppTheme.textPrimary,
                      fontSize: 14,
                      fontWeight:
                          isP1Winner ? FontWeight.w800 : FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isPerfectVictory
                          ? _perfectGoldColor.withValues(alpha: 0.45)
                          : AppTheme.borderSubtle,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        '${battle.score1}',
                        style: TextStyle(
                          color: isP1Winner
                              ? winnerHighlightColor
                              : AppTheme.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 7),
                        child: Text(
                          '-',
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        '${battle.score2}',
                        style: TextStyle(
                          color: isP2Winner
                              ? winnerHighlightColor
                              : AppTheme.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Text(
                    battle.beyblade2Name,
                    style: TextStyle(
                      color: isP2Winner
                          ? winnerHighlightColor
                          : AppTheme.textPrimary,
                      fontSize: 14,
                      fontWeight:
                          isP2Winner ? FontWeight.w800 : FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: isPerfectVictory
                      ? _perfectGoldColor.withValues(alpha: 0.45)
                      : AppTheme.borderSubtle,
                ),
              ),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Expanded(
                      child: _ThreePlayerScoreCell(
                        name: battle.displayPlayerName(1),
                        score: battle.score1,
                        isWinner: isP1Winner,
                        isPerfectWinner: isP1Winner && isPerfectVictory,
                        playerColor: _player1Green,
                        teamNames: battle.hasThreePlayerTeamData
                            ? battle.teamNamesForPlayer(1)
                            : const <String>[],
                      ),
                    ),
                    Container(
                      width: 1,
                      color: AppTheme.borderSubtle,
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                    ),
                    Expanded(
                      child: _ThreePlayerScoreCell(
                        name: battle.displayPlayerName(2),
                        score: battle.score2,
                        isWinner: isP2Winner,
                        isPerfectWinner: isP2Winner && isPerfectVictory,
                        playerColor: _player2Blue,
                        teamNames: battle.hasThreePlayerTeamData
                            ? battle.teamNamesForPlayer(2)
                            : const <String>[],
                      ),
                    ),
                    Container(
                      width: 1,
                      color: AppTheme.borderSubtle,
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                    ),
                    Expanded(
                      child: _ThreePlayerScoreCell(
                        name: battle.displayPlayerName(3),
                        score: battle.score3 ?? 0,
                        isWinner: isP3Winner,
                        isPerfectWinner: isP3Winner && isPerfectVictory,
                        playerColor: _player3Red,
                        teamNames: battle.hasThreePlayerTeamData
                            ? battle.teamNamesForPlayer(3)
                            : const <String>[],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ThreePlayerScoreCell extends StatelessWidget {
  final String name;
  final int score;
  final bool isWinner;
  final bool isPerfectWinner;
  final Color playerColor;
  final List<String> teamNames;

  const _ThreePlayerScoreCell({
    required this.name,
    required this.score,
    required this.isWinner,
    required this.isPerfectWinner,
    required this.playerColor,
    this.teamNames = const <String>[],
  });

  static const Color _perfectGoldColor = Color(0xFFFFD700);

  @override
  Widget build(BuildContext context) {
    final effectiveColor = isPerfectWinner ? _perfectGoldColor : playerColor;

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Text(
          name,
          style: TextStyle(
            color: effectiveColor,
            fontSize: 11.5,
            fontWeight: isWinner ? FontWeight.w900 : FontWeight.w700,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 2),
        Text(
          '$score pts',
          style: TextStyle(
            color: isWinner ? effectiveColor : AppTheme.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w900,
          ),
        ),
        if (teamNames.isNotEmpty) ...<Widget>[
          const SizedBox(height: 5),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              for (var i = 0; i < teamNames.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(height: 2),
                Text(
                  teamNames[i],
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    height: 1.15,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}
