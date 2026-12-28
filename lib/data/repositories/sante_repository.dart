import '../../domain/models/sante_stocks_models.dart';
import '../services/api_client.dart';

/// Repository Santé, Prophylaxie & Alertes de la ferme.
class SanteRepository {
  SanteRepository({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;

  Future<List<ProphylaxieModel>> listInterventions(int fermeId, {int? lotId}) async {
    try {
      final res = await _api.dio.get<List<dynamic>>(
        '/api/fermes/$fermeId/prophylaxie/liste',
        queryParameters: {'lotId': ?lotId},
      );
      return (res.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ProphylaxieModel.fromJson)
          .toList();
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<ProphylaxieModel> planifier(
    int fermeId, {
    required int lotId,
    required String type,
    required String produit,
    String? dosage,
    required String datePrevueIso,
    double? cout,
    String? intervenant,
    String? notes,
  }) async {
    try {
      final res = await _api.dio.post<Map<String, dynamic>>(
        '/api/fermes/$fermeId/prophylaxie/creer',
        data: {
          'lotId': lotId,
          'type': type,
          'produit': produit.trim(),
          if (dosage != null && dosage.trim().isNotEmpty) 'dosage': dosage.trim(),
          'datePrevue': datePrevueIso,
          'cout': ?cout,
          if (intervenant != null && intervenant.trim().isNotEmpty)
            'intervenant': intervenant.trim(),
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        },
      );
      return ProphylaxieModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<ProphylaxieModel> executer(
    int fermeId,
    int interventionId, {
    String? dateExecutionIso,
    String? dosage,
    double? cout,
    String? intervenant,
    String? notes,
  }) async {
    try {
      final res = await _api.dio.put<Map<String, dynamic>>(
        '/api/fermes/$fermeId/prophylaxie/$interventionId/executer',
        data: {
          'dateExecution': ?dateExecutionIso,
          if (dosage != null && dosage.trim().isNotEmpty) 'dosage': dosage.trim(),
          'cout': ?cout,
          if (intervenant != null && intervenant.trim().isNotEmpty)
            'intervenant': intervenant.trim(),
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        },
      );
      return ProphylaxieModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<ProphylaxieModel> annuler(int fermeId, int interventionId) async {
    try {
      final res = await _api.dio.patch<Map<String, dynamic>>(
        '/api/fermes/$fermeId/prophylaxie/$interventionId/annuler',
      );
      return ProphylaxieModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<int> verifierRappels(int fermeId) async {
    try {
      final res = await _api.dio.post<Map<String, dynamic>>(
        '/api/fermes/$fermeId/prophylaxie/verifier-rappels',
      );
      return (res.data?['rappelsGeneres'] as num?)?.toInt() ?? 0;
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<List<AlerteModel>> listAlertes(int fermeId, {bool nonLuesSeulement = false}) async {
    try {
      final res = await _api.dio.get<List<dynamic>>(
        '/api/fermes/$fermeId/alertes/liste',
        queryParameters: {'nonLuesSeulement': nonLuesSeulement},
      );
      return (res.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(AlerteModel.fromJson)
          .toList();
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<AlerteModel> marquerAlerteLue(int fermeId, int alerteId) async {
    try {
      final res = await _api.dio.patch<Map<String, dynamic>>(
        '/api/fermes/$fermeId/alertes/$alerteId/lire',
      );
      return AlerteModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<int> marquerToutesAlertesLues(int fermeId) async {
    try {
      final res = await _api.dio.patch<Map<String, dynamic>>(
        '/api/fermes/$fermeId/alertes/tout-lire',
      );
      return (res.data?['alertesLues'] as num?)?.toInt() ?? 0;
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }
}
