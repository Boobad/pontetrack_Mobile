import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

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

  Future<int> countPendingReleves(int fermeId) async {
    final db = await database;
    final res = await db.rawQuery(
      'SELECT COUNT(*) as total FROM releves_offline WHERE ferme_id = ? AND sync_statut = ?',
      [fermeId, 'EN_ATTENTE'],
    );
    return Sqflite.firstIntValue(res) ?? 0;
  }

  Future<void> clearCacheForLogout() async {
    final db = await database;
    await db.delete('lots_cache');
  }
}
