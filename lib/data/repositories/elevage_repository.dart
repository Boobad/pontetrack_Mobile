import 'package:uuid/uuid.dart';
import '../../domain/models/elevage_models.dart';
import '../services/api_client.dart';
import '../services/local_db_service.dart';

/// Repository Élevage & Relevés Quotidiens (Online + Offline-First SQLite).
class ElevageRepository {
  ElevageRepository({
    required ApiClient apiClient,
    required LocalDbService localDb,
  })  : _api = apiClient,
        _db = localDb;

  final ApiClient _api;
  final LocalDbService _db;
  final Uuid _uuid = const Uuid();
  List<SoucheModel>? _souchesCache;

  // ---------------------------------------------------------------------------
  // SOUCHES, BÂTIMENTS & LOTS
  // ---------------------------------------------------------------------------

  Future<List<SoucheModel>> listSouches({bool forceRefresh = false}) async {
    if (!forceRefresh && _souchesCache != null && _souchesCache!.isNotEmpty) {
      return _souchesCache!;
    }
    try {
      final res = await _api.dio.get<List<dynamic>>('/api/souches/liste');
      final list = res.data ?? const [];
      _souchesCache = list
          .whereType<Map<String, dynamic>>()
          .map(SoucheModel.fromJson)
          .toList();
      return _souchesCache!;
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<List<BatimentModel>> listBatiments(int fermeId) async {
    try {
      final res = await _api.dio.get<List<dynamic>>('/api/fermes/$fermeId/batiments/liste');
      final list = res.data ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(BatimentModel.fromJson)
          .toList();
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<BatimentModel> createBatiment(
    int fermeId, {
    required String code,
    required String nom,
    required int capaciteMax,
    String statut = 'LIBRE',
  }) async {
    try {
      final res = await _api.dio.post<Map<String, dynamic>>(
        '/api/fermes/$fermeId/batiments/creer',
        data: {
          'code': code.trim(),
          'nom': nom.trim(),
          'capaciteMax': capaciteMax,
          'statut': statut,
        },
      );
      return BatimentModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<BatimentModel> updateBatiment(
    int fermeId,
    int batimentId, {
    required String code,
    required String nom,
    required int capaciteMax,
    required String statut,
  }) async {
    try {
      final res = await _api.dio.put<Map<String, dynamic>>(
        '/api/fermes/$fermeId/batiments/$batimentId/update',
        data: {
          'code': code.trim(),
          'nom': nom.trim(),
          'capaciteMax': capaciteMax,
          'statut': statut,
        },
      );
      return BatimentModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  /// Charge les lots depuis le backend et met à jour le cache SQLite.
  /// En cas de coupure réseau, renvoie automatiquement le cache SQLite local !
  Future<List<LotModel>> listLots(int fermeId, {bool actifsSeulement = false}) async {
    try {
      final res = await _api.dio.get<List<dynamic>>(
        '/api/fermes/$fermeId/lots/liste',
        queryParameters: {'actifsSeulement': actifsSeulement},
      );
      final list = (res.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(LotModel.fromJson)
          .toList();

      // Mettre en cache les lots pour usage hors-ligne
      if (!actifsSeulement || list.isNotEmpty) {
        await _db.cacheLots(fermeId, list);
      }
      return list;
    } catch (e) {
      final failure = ApiClient.parseError(e);
      if (failure.isNetworkError) {
        final cached = await _db.getCachedLots(
          fermeId,
          actifsSeulement: actifsSeulement,
        );
        if (cached.isNotEmpty) {
          return cached;
        }
      }
      throw failure;
    }
  }

  Future<LotModel> createLot(
    int fermeId, {
    required int batimentId,
    int? soucheId,
    String? typePoulet,
    required String codeLot,
    required String dateArrivee,
    required int effectifInitial,
    int ageInitialSemaines = 0,
    int ageInitialJours = 0,
    String? fournisseur,
    double? coutAchat,
  }) async {
    try {
      final res = await _api.dio.post<Map<String, dynamic>>(
        '/api/fermes/$fermeId/lots/creer',
        data: {
          'batimentId': batimentId,
          'soucheId': ?soucheId,
          if (typePoulet != null && typePoulet.trim().isNotEmpty)
            'typePoulet': typePoulet.trim(),
          'codeLot': codeLot.trim(),
          'dateArrivee': dateArrivee,
          'effectifInitial': effectifInitial,
          'ageInitialSemaines': ageInitialSemaines,
          'ageInitialJours': ageInitialJours,
          if (fournisseur != null && fournisseur.trim().isNotEmpty)
            'fournisseur': fournisseur.trim(),
          'coutAchat': ?coutAchat,
        },
      );
      return LotModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<LotModel> updatePhaseLot(int fermeId, int lotId, String phase) async {
    try {
      final res = await _api.dio.patch<Map<String, dynamic>>(
        '/api/fermes/$fermeId/lots/$lotId/phase',
        data: {'phase': phase},
      );
      return LotModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<TransfertLotResult> transfererLot(
    int fermeId,
    int lotId, {
    required int batimentDestinationId,
    required int quantite,
    String? nouveauCodeLot,
  }) async {
    try {
      final res = await _api.dio.post<Map<String, dynamic>>(
        '/api/fermes/$fermeId/lots/$lotId/transferer',
        data: {
          'batimentDestinationId': batimentDestinationId,
          'quantite': quantite,
          if (nouveauCodeLot != null && nouveauCodeLot.trim().isNotEmpty)
            'nouveauCodeLot': nouveauCodeLot.trim(),
        },
      );
      return TransfertLotResult.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<LotModel> cloturerLot(int fermeId, int lotId) async {
    try {
      final res = await _api.dio.post<Map<String, dynamic>>(
        '/api/fermes/$fermeId/lots/$lotId/cloturer',
      );
      return LotModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  // ---------------------------------------------------------------------------
  // RELEVÉS QUOTIDIENS & SYNCHRONISATION OFFLINE-FIRST
  // ---------------------------------------------------------------------------

  Future<List<ReleveModel>> listReleves(
    int fermeId, {
    String? debut,
    String? fin,
  }) async {
    try {
      final res = await _api.dio.get<List<dynamic>>(
        '/api/fermes/$fermeId/releves/liste',
        queryParameters: {
          'debut': ?debut,
          'fin': ?fin,
        },
      );
      final list = (res.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ReleveModel.fromJson)
          .toList();
      // Tri du plus récent au plus ancien pour l'affichage terrain
      list.sort((a, b) {
        final cmpDate = b.dateReleve.compareTo(a.dateReleve);
        if (cmpDate != 0) return cmpDate;
        return b.id.compareTo(a.id);
      });
      return list;
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<List<OfflineReleveRecord>> getLocalReleves(int fermeId) {
    return _db.getOfflineReleves(fermeId);
  }

  Future<int> countPendingReleves(int fermeId) {
    return _db.countPendingReleves(fermeId);
  }

  Future<void> deleteLocalReleve(String clientUuid) {
    return _db.deleteOfflineReleve(clientUuid);
  }

  /// Sauvegarde Offline-First :
  /// 1) Écrit immédiatement dans SQLite avec un `clientUuid` unique.
  /// 2) Tente l'envoi immédiat sur `POST /api/fermes/{fermeId}/releves/creer`.
  ///    - Succès → marqué `SYNCHRONISE` dans SQLite.
  ///    - Hors-ligne / erreur réseau → reste `EN_ATTENTE` pour sync ultérieure.
  ///    - Erreur métier (ex: lot clôturé) → nettoyé de SQLite et remonté à l'utilisateur.
  Future<SaveReleveOutcome> saveReleveOfflineFirst({
    required int fermeId,
    required int lotId,
    required String codeLot,
    required String dateReleve,
    required String passage,
    required int alveolesCommercialisables,
    int oeufsCommercialisablesExtra = 0,
    int oeufsFelesCasses = 0,
    int oeufsSales = 0,
    int oeufsPetits = 0,
    double quantiteAlimentKg = 0,
    String? typeAliment,
    int nbMorts = 0,
    String? motifMortalite,
    int nbReformes = 0,
    String? commentaire,
  }) async {
    final uuid = _uuid.v4();
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final cleanNote = commentaire?.trim();
    final fullComment = cleanNote != null && cleanNote.isNotEmpty
        ? '[$passage] $cleanNote'
        : '[$passage]';

    final record = OfflineReleveRecord(
      clientUuid: uuid,
      fermeId: fermeId,
      lotId: lotId,
      codeLot: codeLot,
      dateReleve: dateReleve,
      nbMorts: nbMorts,
      motifMortalite: nbMorts > 0 ? mapMotifMortaliteToApi(motifMortalite ?? 'AUTRE') : null,
      nbReformes: nbReformes,
      quantiteAlimentKg: quantiteAlimentKg,
      typeAliment: typeAliment,
      alveolesCommercialisables: alveolesCommercialisables,
      oeufsCommercialisables: oeufsCommercialisablesExtra,
      oeufsFelesCasses: oeufsFelesCasses,
      oeufsSales: oeufsSales,
      oeufsPetits: oeufsPetits,
      commentaire: fullComment,
      syncStatut: 'EN_ATTENTE',
      dateSaisieLocale: nowIso,
    );

    // 1. Persistance locale immédiate (Offline-First)
    await _db.insertOfflineReleve(record);

    // 2. Tentative d'envoi direct au serveur
    try {
      final res = await _api.dio.post<Map<String, dynamic>>(
        '/api/fermes/$fermeId/releves/creer',
        data: record.toApiRequestJson(),
      );
      await _db.markReleveSynced(uuid);
      final serverReleve = res.data != null ? ReleveModel.fromJson(res.data!) : null;
      return SaveReleveOutcome(
        syncedImmediately: true,
        record: record,
        serverReleve: serverReleve,
      );
    } catch (e) {
      final failure = ApiClient.parseError(e);
      if (failure.isNetworkError) {
        // Pas d'internet : on conserve précieusement en SQLite
        return SaveReleveOutcome(
          syncedImmediately: false,
          record: record,
        );
      }
      // Erreur métier/validation (400/409/403) : ne pas bloquer la file d'attente
      await _db.deleteOfflineReleve(uuid);
      throw failure;
    }
  }

  /// Synchronise en lot tous les relevés en attente (`POST /api/fermes/{fermeId}/releves/sync`).
  Future<SyncBatchResult> syncPendingReleves(int fermeId) async {
    final pending = await _db.getPendingReleves(fermeId);
    if (pending.isEmpty) {
      return const SyncBatchResult(
        totalRecus: 0,
        synchronises: 0,
        dejaExistants: 0,
        erreurs: 0,
      );
    }

    try {
      final res = await _api.dio.post<Map<String, dynamic>>(
        '/api/fermes/$fermeId/releves/sync',
        data: {
          'releves': pending.map((r) => r.toApiRequestJson()).toList(),
        },
      );

      final data = res.data ?? const <String, dynamic>{};
      final resultats = (data['resultats'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>();

      for (final item in resultats) {
        final uuid = item['clientUuid']?.toString() ?? '';
        final statut = item['statut']?.toString() ?? '';
        final msg = item['message']?.toString() ?? 'Erreur de synchronisation';
        if (uuid.isEmpty) continue;

        if (statut == 'SYNCHRONISE' || statut == 'DEJA_EXISTANT') {
          await _db.markReleveSynced(uuid);
        } else {
          await _db.markReleveError(uuid, msg);
        }
      }

      return SyncBatchResult(
        totalRecus: (data['totalRecus'] as num?)?.toInt() ?? pending.length,
        synchronises: (data['synchronises'] as num?)?.toInt() ?? 0,
        dejaExistants: (data['dejaExistants'] as num?)?.toInt() ?? 0,
        erreurs: (data['erreurs'] as num?)?.toInt() ?? 0,
      );
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }
}
