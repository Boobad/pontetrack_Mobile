import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../../domain/models/elevage_models.dart';

/// Base SQLite locale (Offline-First) pour :
/// - Stocker les relevés quotidiens saisis sans réseau (`releves_offline`)
/// - Mettre en cache les lots actifs de la ferme (`lots_cache`) pour travailler hors-ligne
class LocalDbService {
  static const _dbName = 'pontetrack_offline.db';
  static const _dbVersion = 1;

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, _dbName);
    _db = await openDatabase(
      fullPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE releves_offline (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            client_uuid TEXT NOT NULL UNIQUE,
            ferme_id INTEGER NOT NULL,
            lot_id INTEGER NOT NULL,
            code_lot TEXT NOT NULL,
            date_releve TEXT NOT NULL,
            nb_morts INTEGER NOT NULL DEFAULT 0,
            motif_mortalite TEXT,
            nb_reformes INTEGER NOT NULL DEFAULT 0,
            quantite_aliment_kg REAL NOT NULL DEFAULT 0,
            type_aliment TEXT,
            alveoles_commercialisables INTEGER NOT NULL DEFAULT 0,
            oeufs_commercialisables INTEGER NOT NULL DEFAULT 0,
            oeufs_feles_casses INTEGER NOT NULL DEFAULT 0,
            oeufs_sales INTEGER NOT NULL DEFAULT 0,
            oeufs_petits INTEGER NOT NULL DEFAULT 0,
            commentaire TEXT,
            sync_statut TEXT NOT NULL DEFAULT 'EN_ATTENTE',
            erreur_sync TEXT,
            date_saisie_locale TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE lots_cache (
            id INTEGER PRIMARY KEY,
            ferme_id INTEGER NOT NULL,
            code_lot TEXT NOT NULL,
            batiment_code TEXT NOT NULL,
            batiment_nom TEXT NOT NULL,
            souche_nom TEXT NOT NULL,
            effectif_present INTEGER NOT NULL,
            phase TEXT NOT NULL
          )
        ''');
      },
    );
    return _db!;
  }

  // ---------------------------------------------------------------------------
  // CACHE LOTS (HORS-LIGNE)
  // ---------------------------------------------------------------------------

  Future<void> cacheLots(int fermeId, List<LotModel> lots) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('lots_cache', where: 'ferme_id = ?', whereArgs: [fermeId]);
      for (final lot in lots) {
        await txn.insert(
          'lots_cache',
          lot.toCacheMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<List<LotModel>> getCachedLots(int fermeId, {bool actifsSeulement = false}) async {
    final db = await database;
    final rows = await db.query(
      'lots_cache',
      where: actifsSeulement ? 'ferme_id = ? AND phase != ?' : 'ferme_id = ?',
      whereArgs: actifsSeulement ? [fermeId, 'CLOTURE'] : [fermeId],
      orderBy: 'code_lot ASC',
    );
    return rows.map(LotModel.fromCacheMap).toList();
  }

  // ---------------------------------------------------------------------------
  // FILE D'ATTENTE RELEVÉS OFFLINE-FIRST
  // ---------------------------------------------------------------------------

  Future<void> insertOfflineReleve(OfflineReleveRecord record) async {
    final db = await database;
    await db.insert(
      'releves_offline',
      record.toSqlMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<OfflineReleveRecord>> getOfflineReleves(int fermeId, {int limit = 50}) async {
    final db = await database;
    final rows = await db.query(
      'releves_offline',
      where: 'ferme_id = ?',
      whereArgs: [fermeId],
      orderBy: 'date_saisie_locale DESC',
      limit: limit,
    );
    return rows.map(OfflineReleveRecord.fromSqlMap).toList();
  }

  Future<List<OfflineReleveRecord>> getPendingReleves(int fermeId) async {
    final db = await database;
    final rows = await db.query(
      'releves_offline',
      where: 'ferme_id = ? AND sync_statut != ?',
      whereArgs: [fermeId, 'SYNCHRONISE'],
      orderBy: 'date_saisie_locale ASC',
    );
    return rows.map(OfflineReleveRecord.fromSqlMap).toList();
  }

  Future<void> markReleveSynced(String clientUuid) async {
    final db = await database;
    await db.update(
      'releves_offline',
      {'sync_statut': 'SYNCHRONISE', 'erreur_sync': null},
      where: 'client_uuid = ?',
      whereArgs: [clientUuid],
    );
  }

  Future<void> markReleveError(String clientUuid, String error) async {
    final db = await database;
    await db.update(
      'releves_offline',
      {'sync_statut': 'ERREUR', 'erreur_sync': error},
      where: 'client_uuid = ?',
      whereArgs: [clientUuid],
    );
  }

  Future<void> deleteOfflineReleve(String clientUuid) async {
    final db = await database;
    await db.delete(
      'releves_offline',
      where: 'client_uuid = ?',
      whereArgs: [clientUuid],
    );
  }

  Future<int> countPendingReleves(int fermeId) async {
    final db = await database;
    final res = await db.rawQuery(
      'SELECT COUNT(*) as total FROM releves_offline WHERE ferme_id = ? AND sync_statut != ?',
      [fermeId, 'SYNCHRONISE'],
    );
    return Sqflite.firstIntValue(res) ?? 0;
  }

  Future<void> clearCacheForLogout() async {
    final db = await database;
    await db.delete('lots_cache');
  }
}
