import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database/database_helper.dart';
import '../models/battle_record.dart';
import '../models/beyblade.dart';

final databaseHelperProvider = Provider<DatabaseHelper>((ref) {
  return DatabaseHelper.instance;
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
