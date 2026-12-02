import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database/database_helper.dart';
import '../models/battle_record.dart';
import '../models/beyblade.dart';
import '../services/backup_service.dart';

final databaseHelperProvider = Provider<DatabaseHelper>((ref) {
  return DatabaseHelper.instance;
});

final backupServiceProvider = Provider<BackupService>((ref) {
  final dbHelper = ref.watch(databaseHelperProvider);
  return BackupService(dbHelper);
});

class BeybladeSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String query) {
    state = query;
  }

  void clear() {
    state = '';
  }
}

final beybladeSearchQueryProvider =
    NotifierProvider<BeybladeSearchQueryNotifier, String>(
  BeybladeSearchQueryNotifier.new,
);

class BeybladeTypeFilterNotifier extends Notifier<BeybladeType?> {
  @override
  BeybladeType? build() => null;

  void setFilter(BeybladeType? type) {
    state = type;
  }

  void clear() {
    state = null;
  }
}

final beybladeTypeFilterProvider =
    NotifierProvider<BeybladeTypeFilterNotifier, BeybladeType?>(
  BeybladeTypeFilterNotifier.new,
);

class BeybladeListNotifier extends AsyncNotifier<List<Beyblade>> {
  @override
  Future<List<Beyblade>> build() async {
    final db = ref.watch(databaseHelperProvider);
    return db.getBeyblades();
  }

  Future<void> refresh() async {
    final db = ref.read(databaseHelperProvider);
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(db.getBeyblades);
  }

  Future<void> addBeyblade(Beyblade beyblade) async {
    final db = ref.read(databaseHelperProvider);
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      await db.insertBeyblade(beyblade);
      return db.getBeyblades();
    });
  }

  Future<void> updateBeyblade(Beyblade beyblade) async {
    final db = ref.read(databaseHelperProvider);
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      await db.updateBeyblade(beyblade);
      return db.getBeyblades();
    });
  }

  Future<void> deleteBeyblade(int id) async {
    final db = ref.read(databaseHelperProvider);
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      await db.deleteBeyblade(id);
      return db.getBeyblades();
    });
  }
}

final beybladeListProvider =
    AsyncNotifierProvider<BeybladeListNotifier, List<Beyblade>>(
  BeybladeListNotifier.new,
);

final filteredBeybladesProvider = Provider<AsyncValue<List<Beyblade>>>((ref) {
  final asyncBeyblades = ref.watch(beybladeListProvider);
  final searchQuery = ref.watch(beybladeSearchQueryProvider).trim().toLowerCase();
  final selectedType = ref.watch(beybladeTypeFilterProvider);

  return asyncBeyblades.whenData((beyblades) {
    return beyblades.where((bey) {
      final matchesType = selectedType == null || bey.type == selectedType;
      if (!matchesType) return false;
      if (searchQuery.isEmpty) return true;

      final matchesName = bey.name.toLowerCase().contains(searchQuery);
      final matchesBlade = bey.blade.toLowerCase().contains(searchQuery);
      final matchesRatchet = bey.ratchet.toLowerCase().contains(searchQuery);
      final matchesBit = bey.bit.toLowerCase().contains(searchQuery);
      final matchesNotes = bey.notes.toLowerCase().contains(searchQuery);
      return matchesName ||
          matchesBlade ||
          matchesRatchet ||
          matchesBit ||
          matchesNotes;
    }).toList();
  });
});

class BattleHistoryNotifier extends AsyncNotifier<List<BattleRecord>> {
  @override
  Future<List<BattleRecord>> build() async {
    final db = ref.watch(databaseHelperProvider);
    return db.getBattles();
  }

  Future<void> refresh() async {
    final db = ref.read(databaseHelperProvider);
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(db.getBattles);
  }

  Future<void> recordBattle(BattleRecord record) async {
    final db = ref.read(databaseHelperProvider);
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      await db.recordBattle(record);
      await ref.read(beybladeListProvider.notifier).refresh();
      return db.getBattles();
    });
  }

  Future<void> deleteBattle(int id) async {
    final db = ref.read(databaseHelperProvider);
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      await db.deleteBattle(id);
      await ref.read(beybladeListProvider.notifier).refresh();
      return db.getBattles();
    });
  }
}

final battleHistoryProvider =
    AsyncNotifierProvider<BattleHistoryNotifier, List<BattleRecord>>(
  BattleHistoryNotifier.new,
);

class FinishRankEntry {
  final Beyblade beyblade;
  final int count;

  const FinishRankEntry({
    required this.beyblade,
    required this.count,
  });
}

class FinishCategoryLeader {
  final Beyblade? leader;
  final List<Beyblade> tiedLeaders;
  final List<FinishRankEntry> top10;
  final int count;
  final int tiedCount;

  const FinishCategoryLeader({
    this.leader,
    this.tiedLeaders = const <Beyblade>[],
    this.top10 = const <FinishRankEntry>[],
    this.count = 0,
    this.tiedCount = 0,
  });

  bool get hasData => leader != null && count > 0;
  bool get hasTie => tiedLeaders.length > 1;

  bool isLeader(int? beybladeId) {
    if (!hasData || beybladeId == null) return false;
    return tiedLeaders.any((b) => b.id == beybladeId);
  }

  String get concatenatedLeaderNames {
    if (tiedLeaders.isEmpty) return leader?.name ?? 'Sin datos';
    return tiedLeaders.map((b) => b.name).join(' • ');
  }
}

class TopFinishLeadersSummary {
  final FinishCategoryLeader topSpin;
  final FinishCategoryLeader topOver;
  final FinishCategoryLeader topBurst;
  final FinishCategoryLeader topXtreme;

  const TopFinishLeadersSummary({
    this.topSpin = const FinishCategoryLeader(),
    this.topOver = const FinishCategoryLeader(),
    this.topBurst = const FinishCategoryLeader(),
    this.topXtreme = const FinishCategoryLeader(),
  });
}

final topFinishLeadersProvider = Provider<TopFinishLeadersSummary>((ref) {
  final beyblades =
      ref.watch(beybladeListProvider).valueOrNull ?? const <Beyblade>[];
  final battles =
      ref.watch(battleHistoryProvider).valueOrNull ?? const <BattleRecord>[];

  if (beyblades.isEmpty || battles.isEmpty) {
    return const TopFinishLeadersSummary();
  }

  final beyMap = <int, Beyblade>{
    for (final b in beyblades)
      if (b.id != null) b.id!: b,
  };

  final spinTotals = <int, int>{};
  final overTotals = <int, int>{};
  final burstTotals = <int, int>{};
  final xtremeTotals = <int, int>{};

  void accumulate(int? beyId, int spin, int over, int burst, int xtreme) {
    if (beyId == null || !beyMap.containsKey(beyId)) return;
    if (spin > 0) spinTotals[beyId] = (spinTotals[beyId] ?? 0) + spin;
    if (over > 0) overTotals[beyId] = (overTotals[beyId] ?? 0) + over;
    if (burst > 0) burstTotals[beyId] = (burstTotals[beyId] ?? 0) + burst;
    if (xtreme > 0) xtremeTotals[beyId] = (xtremeTotals[beyId] ?? 0) + xtreme;
  }

  for (final battle in battles) {
    accumulate(
      battle.beyblade1Id,
      battle.p1Spin,
      battle.p1Over,
      battle.p1Burst,
      battle.p1Xtreme,
    );
    accumulate(
      battle.beyblade2Id,
      battle.p2Spin,
      battle.p2Over,
      battle.p2Burst,
      battle.p2Xtreme,
    );
    if (battle.isThreePlayer && battle.beyblade3Id != null) {
      accumulate(
        battle.beyblade3Id,
        battle.p3Spin,
        battle.p3Over,
        battle.p3Burst,
        battle.p3Xtreme,
      );
    }
  }

  FinishCategoryLeader resolveLeader(Map<int, int> totals) {
    final entries = <FinishRankEntry>[];
    for (final entry in totals.entries) {
      if (entry.value > 0) {
        final b = beyMap[entry.key];
        if (b != null) {
          entries.add(FinishRankEntry(beyblade: b, count: entry.value));
        }
      }
    }

    if (entries.isEmpty) {
      return const FinishCategoryLeader();
    }

    entries.sort((a, b) {
      final countCmp = b.count.compareTo(a.count);
      if (countCmp != 0) return countCmp;
      final rateCmp = b.beyblade.winRate.compareTo(a.beyblade.winRate);
      if (rateCmp != 0) return rateCmp;
      final winsCmp = b.beyblade.wins.compareTo(a.beyblade.wins);
      if (winsCmp != 0) return winsCmp;
      return a.beyblade.name.compareTo(b.beyblade.name);
    });

    final maxCount = entries.first.count;
    final tiedBeys = entries
        .where((e) => e.count == maxCount)
        .map((e) => e.beyblade)
        .toList();
    final top10 = entries.take(10).toList();

    return FinishCategoryLeader(
      leader: tiedBeys.first,
      tiedLeaders: tiedBeys,
      top10: top10,
      count: maxCount,
      tiedCount: tiedBeys.length,
    );
  }

  return TopFinishLeadersSummary(
    topSpin: resolveLeader(spinTotals),
    topOver: resolveLeader(overTotals),
    topBurst: resolveLeader(burstTotals),
    topXtreme: resolveLeader(xtremeTotals),
  );
});
