import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/battle_record.dart';
import '../../models/beyblade.dart';
import '../../providers/beyblade_providers.dart';
import '../theme/app_theme.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  List<Beyblade> _computeTop3(List<Beyblade> allBeyblades) {
    final sorted = List<Beyblade>.of(allBeyblades)
      ..sort((a, b) {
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
      });

    return sorted.take(3).toList();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final beybladesAsync = ref.watch(beybladeListProvider);
    final battlesAsync = ref.watch(battleHistoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: <Widget>[
            Icon(
              Icons.emoji_events_rounded,
              color: AppTheme.electricBlue,
              size: 24,
            ),
            SizedBox(width: 10),
            Text('Ranking e Historial'),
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
                    const Row(
                      children: <Widget>[
                        Text(
                          'TOP 3 BEYBLADES POR WIN RATE',
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    beybladesAsync.when(
                      data: (beyblades) {
                        final top3 = _computeTop3(beyblades);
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
                        return _TopPodiumSection(topBeyblades: top3);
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

class _TopPodiumSection extends StatelessWidget {
  final List<Beyblade> topBeyblades;

  const _TopPodiumSection({required this.topBeyblades});

  static const List<Color> _medalColors = <Color>[
    Color(0xFFFFD700),
    Color(0xFFC0C8D8),
    Color(0xFFCD7F32),
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List<Widget>.generate(topBeyblades.length, (index) {
        final bey = topBeyblades[index];
        final rank = index + 1;
        final medalColor = _medalColors[index];
        final typeColor = AppTheme.colorForType(bey.type);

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
                      Icon(
                        AppTheme.iconForType(bey.type),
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
                    '${bey.winRate.toStringAsFixed(1)}%',
                    style: TextStyle(
                      color: bey.totalMatches > 0
                          ? typeColor
                          : AppTheme.textSecondary,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${bey.wins}W - ${bey.losses}L - ${bey.draws}D',
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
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
    final isBey1Winner = battle.winnerId == battle.beyblade1Id ||
        (battle.winnerId == null && battle.score1 > battle.score2);
    final isBey2Winner = battle.winnerId == battle.beyblade2Id ||
        (battle.winnerId == null && battle.score2 > battle.score1);
    final winnerName = isBey1Winner
        ? battle.beyblade1Name
        : (isBey2Winner ? battle.beyblade2Name : null);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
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
          ),
        ],
      ),
    );
  }
}
