import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/battle_record.dart';
import '../../models/beyblade.dart';
import '../../providers/beyblade_providers.dart';
import '../theme/app_theme.dart';

enum RankingSortCategory {
  winRate('Mejor Win Rate', null, AppTheme.goldAccent),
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

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  List<Beyblade> _computeTop3(
    List<Beyblade> allBeyblades,
    RankingSortCategory category,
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
                  Icons.emoji_events_rounded,
                  color: AppTheme.electricBlue,
                  size: 24,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Text('Ranking e Historial'),
          ],
        ),
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: <Widget>[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'PODIO TOP 3 BEYBLADES',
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
                        final top3 = _computeTop3(beyblades, selectedCategory);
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
                        return _TopPodiumSection(
                          topBeyblades: top3,
                          category: selectedCategory,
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
                      'LÍDERES POR TIPO DE FINISH (TOP FINISHES)',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _TopFinishesGridSection(summary: finishLeaders),
                    const SizedBox(height: 24),
                    const Text(
                      'HISTORIAL CRONOLÓGICO DE BATALLAS',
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

                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                  sliver: SliverList.separated(
                    itemCount: battles.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final battle = battles[index];
                      return _BattleHistoryCard(
                        battle: battle,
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
  }
}

class _TopFinishesGridSection extends StatelessWidget {
  final TopFinishLeadersSummary summary;

  const _TopFinishesGridSection({required this.summary});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: _TopFinishLeaderCard(
                title: 'Top Spin',
                pointsBadge: '+1',
                unitLabel: 'Spin',
                leaderData: summary.topSpin,
                accentColor: AppTheme.emeraldGreen,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _TopFinishLeaderCard(
                title: 'Top Over',
                pointsBadge: '+2',
                unitLabel: 'Over',
                leaderData: summary.topOver,
                accentColor: AppTheme.electricBlue,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: _TopFinishLeaderCard(
                title: 'Top Burst',
                pointsBadge: '+2',
                unitLabel: 'Burst',
                leaderData: summary.topBurst,
                accentColor: AppTheme.goldAccent,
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
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TopFinishLeaderCard extends StatelessWidget {
  final String title;
  final String pointsBadge;
  final String unitLabel;
  final FinishCategoryLeader leaderData;
  final Color accentColor;

  const _TopFinishLeaderCard({
    required this.title,
    required this.pointsBadge,
    required this.unitLabel,
    required this.leaderData,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final leader = leaderData.leader;
    final hasData = leaderData.hasData && leader != null;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasData
              ? accentColor.withValues(alpha: 0.55)
              : AppTheme.borderSubtle,
          width: hasData ? 1.2 : 1.0,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Flexible(
                child: Text(
                  title.toUpperCase(),
                  style: TextStyle(
                    color: accentColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  pointsBadge,
                  style: TextStyle(
                    color: accentColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (!hasData)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 4),
              child: Text(
                'Sin datos',
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else ...<Widget>[
            Row(
              children: <Widget>[
                AppTheme.buildTypeIcon(
                  leader.type,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    leader.name,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  '${leaderData.count} $unitLabel',
                  style: TextStyle(
                    color: accentColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (leaderData.hasTie)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.background,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: AppTheme.borderSubtle),
                    ),
                    child: Text(
                      'Empate (${leaderData.tiedCount})',
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TopPodiumSection extends StatelessWidget {
  final List<Beyblade> topBeyblades;
  final RankingSortCategory category;

  const _TopPodiumSection({
    required this.topBeyblades,
    required this.category,
  });

  static const List<Color> _medalColors = <Color>[
    Color(0xFFFFD700),
    Color(0xFFC0C8D8),
    Color(0xFFCD7F32),
  ];

  String _primaryMetricText(Beyblade bey) {
    switch (category) {
      case RankingSortCategory.winRate:
        return '${bey.winRate.toStringAsFixed(1)}%';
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
        return '${bey.wins}W - ${bey.losses}L - ${bey.draws}D';
      case RankingSortCategory.attack:
        return 'B:${bey.bladeAttack} • R:${bey.ratchetAttack} • P:${bey.bitAttack}';
      case RankingSortCategory.defense:
        return 'B:${bey.bladeDefense} • R:${bey.ratchetDefense} • P:${bey.bitDefense}';
      case RankingSortCategory.stamina:
        return 'B:${bey.bladeStamina} • R:${bey.ratchetStamina} • P:${bey.bitStamina}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List<Widget>.generate(topBeyblades.length, (index) {
        final bey = topBeyblades[index];
        final rank = index + 1;
        final medalColor = _medalColors[index];
        final typeColor = AppTheme.colorForType(bey.type);
        final hasPhoto = bey.imagePath != null &&
            bey.imagePath!.trim().isNotEmpty &&
            File(bey.imagePath!).existsSync();

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              left: index == 0 ? 0 : 5,
              right: index == topBeyblades.length - 1 ? 0 : 5,
            ),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: rank == 1
                      ? medalColor.withValues(alpha: 0.65)
                      : AppTheme.borderSubtle,
                  width: rank == 1 ? 1.4 : 1.0,
                ),
                boxShadow: rank == 1
                    ? <BoxShadow>[
                        BoxShadow(
                          color: medalColor.withValues(alpha: 0.12),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: medalColor.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '#$rank',
                          style: TextStyle(
                            color: medalColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      if (hasPhoto)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Image.file(
                            File(bey.imagePath!),
                            width: 22,
                            height: 22,
                            fit: BoxFit.cover,
                          ),
                        )
                      else
                        AppTheme.buildTypeIcon(
                          bey.type,
                          size: 16,
                          color: typeColor,
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    bey.name,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _primaryMetricText(bey),
                    style: TextStyle(
                      color: category.accentColor,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _secondaryMetricText(bey),
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _BattleHistoryCard extends StatelessWidget {
  final BattleRecord battle;
  final VoidCallback? onDelete;

  const _BattleHistoryCard({
    required this.battle,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final formattedDate =
        DateFormat('dd/MM/yyyy • HH:mm').format(battle.timestamp);
    final isThreePlayer = battle.isThreePlayer;
    final isBey1Winner = battle.winnerId == battle.beyblade1Id ||
        (!isThreePlayer &&
            battle.winnerId == null &&
            battle.score1 > battle.score2);
    final isBey2Winner = battle.winnerId == battle.beyblade2Id ||
        (!isThreePlayer &&
            battle.winnerId == null &&
            battle.score2 > battle.score1);
    final isBey3Winner =
        isThreePlayer && battle.winnerId == battle.beyblade3Id;
    final winnerName = isBey1Winner
        ? battle.beyblade1Name
        : (isBey2Winner
            ? battle.beyblade2Name
            : (isBey3Winner ? battle.beyblade3Name : null));

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.schedule_rounded,
                    size: 14,
                    color: AppTheme.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    formattedDate,
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              Row(
                children: <Widget>[
                  if (winnerName != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.emeraldGreen.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: AppTheme.emeraldGreen.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(
                            Icons.emoji_events_rounded,
                            size: 12,
                            color: AppTheme.emeraldGreen,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            winnerName,
                            style: const TextStyle(
                              color: AppTheme.emeraldGreen,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.textMuted.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'EMPATE',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 11,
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
                          size: 18,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (!isThreePlayer)
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    battle.beyblade1Name,
                    style: TextStyle(
                      color: isBey1Winner
                          ? AppTheme.electricBlue
                          : AppTheme.textPrimary,
                      fontSize: 15,
                      fontWeight:
                          isBey1Winner ? FontWeight.w800 : FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        '${battle.score1}',
                        style: TextStyle(
                          color: isBey1Winner
                              ? AppTheme.electricBlue
                              : AppTheme.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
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
                          color: isBey2Winner
                              ? AppTheme.neonOrange
                              : AppTheme.textPrimary,
                          fontSize: 16,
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
                      color: isBey2Winner
                          ? AppTheme.neonOrange
                          : AppTheme.textPrimary,
                      fontSize: 15,
                      fontWeight:
                          isBey2Winner ? FontWeight.w800 : FontWeight.w600,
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
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.borderSubtle),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: _ThreePlayerScoreCell(
                      name: battle.beyblade1Name,
                      score: battle.score1,
                      isWinner: isBey1Winner,
                      accentColor: AppTheme.electricBlue,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 28,
                    color: AppTheme.borderSubtle,
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  Expanded(
                    child: _ThreePlayerScoreCell(
                      name: battle.beyblade2Name,
                      score: battle.score2,
                      isWinner: isBey2Winner,
                      accentColor: AppTheme.neonOrange,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 28,
                    color: AppTheme.borderSubtle,
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  Expanded(
                    child: _ThreePlayerScoreCell(
                      name: battle.beyblade3Name ?? 'BLADER 3',
                      score: battle.score3 ?? 0,
                      isWinner: isBey3Winner,
                      accentColor: AppTheme.emeraldGreen,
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

class _ThreePlayerScoreCell extends StatelessWidget {
  final String name;
  final int score;
  final bool isWinner;
  final Color accentColor;

  const _ThreePlayerScoreCell({
    required this.name,
    required this.score,
    required this.isWinner,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          name,
          style: TextStyle(
            color: isWinner ? accentColor : AppTheme.textSecondary,
            fontSize: 12,
            fontWeight: isWinner ? FontWeight.w800 : FontWeight.w600,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 3),
        Text(
          '$score pts',
          style: TextStyle(
            color: isWinner ? accentColor : AppTheme.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}
