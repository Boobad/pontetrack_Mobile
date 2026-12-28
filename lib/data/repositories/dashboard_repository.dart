import 'dart:io';
import 'package:dio/dio.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../../domain/models/dashboard_equipe_models.dart';
import '../services/api_client.dart';

/// Repository Tableaux de Bord KPIs, Courbes de Ponte & Exports PDF / Excel.
class DashboardRepository {
  DashboardRepository({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;

  Future<DashboardResumeModel> getResume(int fermeId) async {
    try {
      final res = await _api.dio.get<Map<String, dynamic>>(
        '/api/fermes/$fermeId/dashboard/resume',
      );
      return DashboardResumeModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<CourbePonteLotModel> getCourbePonteLot(int fermeId, int lotId) async {
    try {
      final res = await _api.dio.get<Map<String, dynamic>>(
        '/api/fermes/$fermeId/dashboard/lots/$lotId/courbe-ponte',
      );
      return CourbePonteLotModel.fromJson(res.data!);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  /// Télécharge un rapport PDF ou Excel depuis le backend et l'ouvre dans l'app native.
  /// - [type] : `'elevage'` ou `'ventes'`
  /// - [format] : `'pdf'` ou `'excel'`
  Future<void> openRapportExport(
    int fermeId, {
    required String type,
    required String format,
    String? debut,
    String? fin,
  }) async {
    try {
      final isPdf = format == 'pdf';
      final res = await _api.dio.get<List<int>>(
        '/api/fermes/$fermeId/rapports/$type/$format',
        queryParameters: {
          'debut': ?debut,
          'fin': ?fin,
        },
        options: Options(
          responseType: ResponseType.bytes,
          headers: {
            'Accept': isPdf
                ? 'application/pdf'
                : 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
          },
        ),
      );
      final bytes = res.data;
      if (bytes == null || bytes.isEmpty) {
        throw const ApiFailure('Le fichier exporté est vide.');
      }

      final ext = isPdf ? 'pdf' : 'xlsx';
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/rapport_${type}_ferme_$fermeId.$ext');
      await file.writeAsBytes(bytes, flush: true);

      final result = await OpenFilex.open(file.path);
      if (result.type != ResultType.done) {
        throw ApiFailure('Impossible d\'ouvrir le fichier : ${result.message}');
      }
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }
}
