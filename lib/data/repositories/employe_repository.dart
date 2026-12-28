import '../../domain/models/dashboard_equipe_models.dart';
import '../services/api_client.dart';

/// Repository Gestion d'Équipe & Journal d'Audit (réservé au Propriétaire).
class EmployeRepository {
  EmployeRepository({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;

  Future<List<EmployeModel>> listEmployes(int fermeId) async {
    try {
      final res = await _api.dio.get<List<dynamic>>(
        '/api/fermes/$fermeId/employes/liste',
      );
      return (res.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(EmployeModel.fromJson)
          .toList();
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<EmployeModel> createEmploye(
    int fermeId, {
    required String nom,
    required String prenom,
    required String email,
    String? telephone,
    required String motDePasse,
    required String role,
  }) async {
    try {
      final res = await _api.dio.post<Map<String, dynamic>>(
        '/api/fermes/$fermeId/employes/creer',
        data: {
          'nom': nom.trim(),
          'prenom': prenom.trim(),
          'email': email.trim(),
          if (telephone != null && telephone.trim().isNotEmpty) 'telephone': telephone.trim(),
          'motDePasse': motDePasse,
          'role': role,
        },
      );
      return EmployeModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<EmployeModel> updateEmploye(
    int fermeId,
    int employeId, {
    required String nom,
    required String prenom,
    String? telephone,
    required String role,
  }) async {
    try {
      final res = await _api.dio.put<Map<String, dynamic>>(
        '/api/fermes/$fermeId/employes/$employeId/update',
        data: {
          'nom': nom.trim(),
          'prenom': prenom.trim(),
          if (telephone != null && telephone.trim().isNotEmpty) 'telephone': telephone.trim(),
          'role': role,
        },
      );
      return EmployeModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<EmployeModel> updateStatutEmploye(
    int fermeId,
    int employeId, {
    required bool actif,
  }) async {
    try {
      final res = await _api.dio.patch<Map<String, dynamic>>(
        '/api/fermes/$fermeId/employes/$employeId/statut',
        data: {'actif': actif},
      );
      return EmployeModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<List<JournalAuditModel>> getAuditFerme(
    int fermeId, {
    int page = 0,
    int size = 30,
  }) async {
    try {
      final res = await _api.dio.get<Map<String, dynamic>>(
        '/api/fermes/$fermeId/audit/liste',
        queryParameters: {'page': page, 'size': size},
      );
      final content = res.data?['content'] as List<dynamic>? ?? const [];
      return content
          .whereType<Map<String, dynamic>>()
          .map(JournalAuditModel.fromJson)
          .toList();
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }
}
