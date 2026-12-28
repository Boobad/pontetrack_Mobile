import 'dart:io';
import 'package:dio/dio.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../../domain/models/vente_charge_models.dart';
import '../services/api_client.dart';

/// Repository Ventes (100 % alvéoles côté mobile), Clients, Encaissements, Créances & Factures PDF.
class VenteRepository {
  VenteRepository({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;

  // ---------------------------------------------------------------------------
  // CLIENTS
  // ---------------------------------------------------------------------------

  Future<List<ClientModel>> listClients(int fermeId, {bool inclureArchives = true}) async {
    try {
      final res = await _api.dio.get<List<dynamic>>(
        '/api/fermes/$fermeId/clients/liste',
        queryParameters: {'inclureArchives': inclureArchives},
      );
      return (res.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ClientModel.fromJson)
          .toList();
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<ClientModel> createClient(
    int fermeId, {
    required String nom,
    String? telephone,
    String? adresse,
    required String typeClient,
  }) async {
    try {
      final res = await _api.dio.post<Map<String, dynamic>>(
        '/api/fermes/$fermeId/clients/creer',
        data: {
          'nom': nom.trim(),
          if (telephone != null && telephone.trim().isNotEmpty) 'telephone': telephone.trim(),
          if (adresse != null && adresse.trim().isNotEmpty) 'adresse': adresse.trim(),
          'typeClient': typeClient,
        },
      );
      return ClientModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<ClientModel> updateClient(
    int fermeId,
    int clientId, {
    required String nom,
    String? telephone,
    String? adresse,
    required String typeClient,
  }) async {
    try {
      final res = await _api.dio.put<Map<String, dynamic>>(
        '/api/fermes/$fermeId/clients/$clientId/update',
        data: {
          'nom': nom.trim(),
          if (telephone != null && telephone.trim().isNotEmpty) 'telephone': telephone.trim(),
          if (adresse != null && adresse.trim().isNotEmpty) 'adresse': adresse.trim(),
          'typeClient': typeClient,
        },
      );
      return ClientModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<ClientModel> updateStatutClient(int fermeId, int clientId, {required bool actif}) async {
    try {
      final res = await _api.dio.patch<Map<String, dynamic>>(
        '/api/fermes/$fermeId/clients/$clientId/statut',
        data: {'actif': actif},
      );
      return ClientModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  // ---------------------------------------------------------------------------
  // VENTES, ENCAISSEMENTS & CRÉANCES
  // ---------------------------------------------------------------------------

  Future<List<VenteModel>> listVentes(int fermeId, {int? clientId}) async {
    try {
      final res = await _api.dio.get<List<dynamic>>(
        '/api/fermes/$fermeId/ventes/liste',
        queryParameters: {'clientId': ?clientId},
      );
      return (res.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(VenteModel.fromJson)
          .toList();
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<VenteModel> createVenteAlveoles(
    int fermeId, {
    required int clientId,
    required int nbAlveoles,
    double? prixAlveole,
    double remise = 0,
    double montantPayeInitial = 0,
    String? modePaiement,
    String? referenceTransaction,
  }) async {
    try {
      final res = await _api.dio.post<Map<String, dynamic>>(
        '/api/fermes/$fermeId/ventes/creer',
        data: {
          'clientId': clientId,
          'lignes': [
            {
              'categorieOeuf': 'COMMERCIALISABLE',
              'format': 'ALVEOLE_30',
              'quantiteFormat': nbAlveoles,
              'prixUnitaire': ?prixAlveole,
            },
          ],
          'remise': remise,
          'montantPayeInitial': montantPayeInitial,
          if (montantPayeInitial > 0 && modePaiement != null && modePaiement != 'CREDIT')
            'modePaiement': modePaiement,
          if (referenceTransaction != null && referenceTransaction.trim().isNotEmpty)
            'referenceTransaction': referenceTransaction.trim(),
        },
      );
      return VenteModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<VenteModel> annulerVente(int fermeId, int venteId, {required String motif}) async {
    try {
      final res = await _api.dio.post<Map<String, dynamic>>(
        '/api/fermes/$fermeId/ventes/$venteId/annuler',
        data: {'motif': motif.trim()},
      );
      return VenteModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<PaiementModel> enregistrerPaiement(
    int fermeId,
    int venteId, {
    required double montant,
    required String modePaiement,
    String? referenceTransaction,
  }) async {
    try {
      final res = await _api.dio.post<Map<String, dynamic>>(
        '/api/fermes/$fermeId/ventes/$venteId/paiements/creer',
        data: {
          'montant': montant,
          'modePaiement': modePaiement,
          if (referenceTransaction != null && referenceTransaction.trim().isNotEmpty)
            'referenceTransaction': referenceTransaction.trim(),
        },
      );
      return PaiementModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<CreancesSummaryModel> getCreances(int fermeId) async {
    try {
      final res = await _api.dio.get<Map<String, dynamic>>(
        '/api/fermes/$fermeId/creances/liste',
      );
      return CreancesSummaryModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  /// Télécharge la facture PDF depuis Spring Boot et l'ouvre dans le lecteur natif Android.
  Future<void> openFacturePdf(
    int fermeId,
    int venteId, {
    required String numeroFacture,
  }) async {
    try {
      final res = await _api.dio.get<List<int>>(
        '/api/fermes/$fermeId/ventes/$venteId/facture-pdf',
        options: Options(
          responseType: ResponseType.bytes,
          headers: const {'Accept': 'application/pdf'},
        ),
      );
      final bytes = res.data;
      if (bytes == null || bytes.isEmpty) {
        throw const ApiFailure('Le fichier PDF généré est vide.');
      }

      final dir = await getTemporaryDirectory();
      final safeName = numeroFacture.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final file = File('${dir.path}/$safeName.pdf');
      await file.writeAsBytes(bytes, flush: true);

      final result = await OpenFilex.open(file.path);
      if (result.type != ResultType.done) {
        throw ApiFailure('Impossible d\'ouvrir le PDF : ${result.message}');
      }
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }
}
