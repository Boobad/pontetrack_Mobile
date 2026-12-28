import '../../domain/models/vente_charge_models.dart';
import '../services/api_client.dart';

/// Repository Charges d'exploitation (dépenses de la ferme).
class ChargeRepository {
  ChargeRepository({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;

  Future<List<ChargeModel>> listCharges(
    int fermeId, {
    int? lotId,
    String? debut,
    String? fin,
  }) async {
    try {
      final res = await _api.dio.get<List<dynamic>>(
        '/api/fermes/$fermeId/charges/liste',
        queryParameters: {
          'lotId': ?lotId,
          'debut': ?debut,
          'fin': ?fin,
        },
      );
      return (res.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ChargeModel.fromJson)
          .toList();
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<ChargeModel> createCharge(
    int fermeId, {
    int? lotId,
    String categorie = 'AUTRE',
    String? categoriePersonnalisee,
    required String libelle,
    required double montant,
    String? dateDepenseIso,
  }) async {
    try {
      final res = await _api.dio.post<Map<String, dynamic>>(
        '/api/fermes/$fermeId/charges/creer',
        data: {
          'lotId': ?lotId,
          'categorie': categorie,
          if (categoriePersonnalisee != null && categoriePersonnalisee.trim().isNotEmpty)
            'categoriePersonnalisee': categoriePersonnalisee.trim(),
          'libelle': libelle.trim(),
          'montant': montant,
          'dateDepense': ?dateDepenseIso,
        },
      );
      return ChargeModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<void> deleteCharge(int fermeId, int chargeId) async {
    try {
      await _api.dio.delete<dynamic>('/api/fermes/$fermeId/charges/$chargeId/supprimer');
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }
}
