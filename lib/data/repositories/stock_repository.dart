import '../../domain/models/sante_stocks_models.dart';
import '../services/api_client.dart';

/// Repository Stocks d'Aliments (prêts, matières premières, mélanges maison) & Stocks d'Œufs.
class StockRepository {
  StockRepository({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;

  // ---------------------------------------------------------------------------
  // STOCKS D'ALIMENTS & MÉLANGES MAISON
  // ---------------------------------------------------------------------------

  Future<List<StockAlimentModel>> listStocksAliments(int fermeId) async {
    try {
      final res = await _api.dio.get<List<dynamic>>(
        '/api/fermes/$fermeId/stocks/aliments/liste',
      );
      return (res.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(StockAlimentModel.fromJson)
          .toList();
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<StockAlimentModel> createStockAliment(
    int fermeId, {
    required String typeAliment,
    required double quantiteInitialeKg,
    required double seuilCritiqueKg,
    double prixUnitaireKg = 0,
    bool estMatierePremiere = false,
  }) async {
    try {
      final res = await _api.dio.post<Map<String, dynamic>>(
        '/api/fermes/$fermeId/stocks/aliments/creer',
        data: {
          'typeAliment': typeAliment.trim(),
          'quantiteInitialeKg': quantiteInitialeKg,
          'seuilCritiqueKg': seuilCritiqueKg,
          'prixUnitaireKg': prixUnitaireKg,
          'estMatierePremiere': estMatierePremiere,
        },
      );
      return StockAlimentModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<StockAlimentModel> entreeStockAliment(
    int fermeId,
    int stockId, {
    required double quantiteKg,
    double? prixUnitaireKg,
    String? motif,
    bool enregistrerCharge = true,
  }) async {
    try {
      final res = await _api.dio.post<Map<String, dynamic>>(
        '/api/fermes/$fermeId/stocks/aliments/$stockId/entree',
        data: {
          'quantiteKg': quantiteKg,
          'prixUnitaireKg': ?prixUnitaireKg,
          if (motif != null && motif.trim().isNotEmpty) 'motif': motif.trim(),
          'enregistrerCharge': enregistrerCharge,
        },
      );
      return StockAlimentModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<StockAlimentModel> ajusterStockAliment(
    int fermeId,
    int stockId, {
    required double variationKg,
    required String motif,
  }) async {
    try {
      final res = await _api.dio.post<Map<String, dynamic>>(
        '/api/fermes/$fermeId/stocks/aliments/$stockId/ajuster',
        data: {
          'variationKg': variationKg,
          'motif': motif.trim(),
        },
      );
      return StockAlimentModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  /// Fabrication d'un mélange maison (réservée au Chef d'Élevage).
  Future<StockAlimentModel> fabriquerMelange(
    int fermeId, {
    int? targetAlimentId,
    String? nouveauNomAliment,
    double? seuilCritiqueKg,
    required List<MelangeIngredientStock> ingredientsStock,
    List<MelangeIngredientExtra> ingredientsSupplementaires = const [],
  }) async {
    try {
      final res = await _api.dio.post<Map<String, dynamic>>(
        '/api/fermes/$fermeId/stocks/aliments/fabriquer-melange',
        data: {
          'targetAlimentId': ?targetAlimentId,
          if (nouveauNomAliment != null && nouveauNomAliment.trim().isNotEmpty)
            'nouveauNomAliment': nouveauNomAliment.trim(),
          'seuilCritiqueKg': ?seuilCritiqueKg,
          'ingredientsStock': ingredientsStock.map((i) => i.toJson()).toList(),
          'ingredientsSupplementaires':
              ingredientsSupplementaires.map((e) => e.toJson()).toList(),
        },
      );
      return StockAlimentModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<List<MouvementAlimentModel>> listMouvementsAliment(int fermeId, int stockId) async {
    try {
      final res = await _api.dio.get<List<dynamic>>(
        '/api/fermes/$fermeId/stocks/aliments/$stockId/mouvements/liste',
      );
      return (res.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(MouvementAlimentModel.fromJson)
          .toList();
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  // ---------------------------------------------------------------------------
  // STOCKS D'ŒUFS & TARIFS PAR ALVÉOLE
  // ---------------------------------------------------------------------------

  Future<List<StockOeufModel>> listStocksOeufs(int fermeId) async {
    try {
      final res = await _api.dio.get<List<dynamic>>(
        '/api/fermes/$fermeId/stocks/oeufs/liste',
      );
      return (res.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(StockOeufModel.fromJson)
          .toList();
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  /// Met à jour le prix de l'alvéole (30 œufs) et renseigne automatiquement
  /// prixUnite & prixCarton pour satisfaire la validation backend.
  Future<StockOeufModel> updatePrixOeuf(
    int fermeId,
    String categorie, {
    required double prixAlveole30,
  }) async {
    try {
      final prixUnite = (prixAlveole30 / 30).roundToDouble();
      final prixCarton = prixAlveole30 * 12;
      final res = await _api.dio.put<Map<String, dynamic>>(
        '/api/fermes/$fermeId/stocks/oeufs/$categorie/prix',
        data: {
          'prixUnite': prixUnite,
          'prixAlveole30': prixAlveole30,
          'prixCarton': prixCarton,
        },
      );
      return StockOeufModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<StockOeufModel> ajusterCasseOeufs(
    int fermeId,
    String categorie, {
    required int variationUnites,
    required String motif,
  }) async {
    try {
      final res = await _api.dio.post<Map<String, dynamic>>(
        '/api/fermes/$fermeId/stocks/oeufs/$categorie/ajuster-casse',
        data: {
          'variationUnites': variationUnites,
          'motif': motif.trim(),
        },
      );
      return StockOeufModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<List<MouvementOeufModel>> listMouvementsOeuf(int fermeId, String categorie) async {
    try {
      final res = await _api.dio.get<List<dynamic>>(
        '/api/fermes/$fermeId/stocks/oeufs/$categorie/mouvements/liste',
      );
      return (res.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(MouvementOeufModel.fromJson)
          .toList();
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }
}
