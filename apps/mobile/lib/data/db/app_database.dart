import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

class CachedEntries extends Table {
  TextColumn get cacheKey => text()();

  TextColumn get payloadJson => text()();

  DateTimeColumn get cachedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {cacheKey};
}

@DriftDatabase(tables: [CachedEntries])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  AppDatabase.inMemory() : super(NativeDatabase.memory());

  @override
  int get schemaVersion => 1;

  Future<void> writeEntry(String key, Map<String, dynamic> payload) {
    return into(cachedEntries).insertOnConflictUpdate(
      CachedEntriesCompanion.insert(
        cacheKey: key,
        payloadJson: jsonEncode(payload),
        cachedAt: DateTime.now().toUtc(),
      ),
    );
  }

  Future<Map<String, dynamic>?> readEntry(String key) async {
    final row = await (select(cachedEntries)..where((t) => t.cacheKey.equals(key)))
        .getSingleOrNull();
    if (row == null) {
      return null;
    }
    final decoded = jsonDecode(row.payloadJson);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    return null;
  }

  Future<void> deleteEntry(String key) {
    return (delete(cachedEntries)..where((t) => t.cacheKey.equals(key))).go();
  }

  Future<void> clearAll() {
    return delete(cachedEntries).go();
  }
}

Future<AppDatabase> openAppDatabase() async {
  final directory = await getApplicationDocumentsDirectory();
  final file = File(p.join(directory.path, 'crypto_signals_cache.sqlite'));
  return AppDatabase(NativeDatabase(file));
}
