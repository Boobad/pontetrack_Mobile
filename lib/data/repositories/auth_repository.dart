import 'package:dio/dio.dart';
import '../../domain/models/auth_models.dart';
import '../services/api_client.dart';
import '../services/local_db_service.dart';
import '../services/token_storage_service.dart';

class AuthRepository {
  AuthRepository({
    required ApiClient apiClient,
    required TokenStorageService tokenStorage,
    required LocalDbService localDb,
  })  : _apiClient = apiClient,
        _tokenStorage = tokenStorage,
        _localDb = localDb;

  final ApiClient _apiClient;
  final TokenStorageService _tokenStorage;
  final LocalDbService _localDb;

  /// Connecte un utilisateur de ferme (Propriétaire, Chef d'Élevage, Agent Terrain ou Commercial).
  /// Le rôle SUPER_ADMIN est volontairement réservé à l'application Web.
  Future<UserProfile> login({
    required String email,
    required String motDePasse,
  }) async {
    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/api/auth/login',
        data: {
          'email': email.trim(),
          'motDePasse': motDePasse,
        },
        options: Options(extra: {'skipAuth': true}),
      );

      final data = response.data!;
      final profile = UserProfile.fromJson(data['utilisateur'] as Map<String, dynamic>);

      if (profile.role == UserRole.superAdmin) {
        // Révoquer immédiatement côté client sans stocker les jetons
        throw const ApiFailure(
          'L\'espace Super Admin est accessible uniquement sur la plateforme Web.',
          statusCode: 403,
        );
      }

      if (profile.fermes.isEmpty) {
        throw const ApiFailure(
          'Aucune ferme active n\'est assignée à votre compte.',
          statusCode: 403,
        );
      }

      await _tokenStorage.saveTokens(
        accessToken: data['accessToken'] as String,
        refreshToken: data['refreshToken'] as String,
      );
      await _tokenStorage.saveUserProfile(profile);

      if (profile.fermes.length == 1) {
        await _tokenStorage.saveActiveFermeId(profile.fermes.first.id);
      }

      return profile;
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  /// Restaure la session au démarrage : tente `/api/auth/me` en ligne,
  /// ou bascule automatiquement sur le profil chiffré en cache en mode hors-ligne !
  Future<UserProfile?> restoreSession() async {
    final accessToken = await _tokenStorage.getAccessToken();
    final refreshToken = await _tokenStorage.getRefreshToken();
    if (accessToken == null || refreshToken == null) {
      return null;
    }

    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>('/api/auth/me');
      final profile = UserProfile.fromJson(response.data!);
      if (profile.role == UserRole.superAdmin) {
        await _tokenStorage.clearAll();
        return null;
      }
      await _tokenStorage.saveUserProfile(profile);
      return profile;
    } catch (e) {
      final failure = ApiClient.parseError(e);
      if (failure.isNetworkError) {
        // Mode Offline-First : autoriser l'ouverture de l'app avec la session locale chiffrée
        return _tokenStorage.getCachedUserProfile();
      }
      await _tokenStorage.clearAll();
      return null;
    }
  }

  Future<bool> hasSeenOnboarding() => _tokenStorage.hasSeenOnboarding();

  Future<void> markOnboardingSeen() => _tokenStorage.setOnboardingSeen(true);

  Future<int?> getSavedActiveFermeId() => _tokenStorage.getActiveFermeId();

  Future<void> saveActiveFermeId(int fermeId) => _tokenStorage.saveActiveFermeId(fermeId);

  Future<String> getServerUrl() async {
    await _apiClient.loadSavedBaseUrl();
    return _apiClient.currentBaseUrl;
  }

  Future<void> updateServerUrl(String url) async {
    final cleaned = url.trim().replaceAll(RegExp(r'/+$'), '');
    if (cleaned.isEmpty) return;
    await _tokenStorage.saveServerUrl(cleaned);
    _apiClient.setBaseUrl(cleaned);
  }

  Future<void> changePassword({
    required String ancienMotDePasse,
    required String nouveauMotDePasse,
  }) async {
    try {
      await _apiClient.dio.post<void>(
        '/api/auth/change-password',
        data: {
          'ancienMotDePasse': ancienMotDePasse,
          'nouveauMotDePasse': nouveauMotDePasse,
        },
      );
      await _tokenStorage.clearAll();
      await _localDb.clearCacheForLogout();
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<void> logout({bool allDevices = false}) async {
    try {
      final opts = Options(
        sendTimeout: const Duration(seconds: 3),
        receiveTimeout: const Duration(seconds: 3),
      );
      if (allDevices) {
        await _apiClient.dio.post<void>('/api/auth/logout-all', options: opts);
      } else {
        final refresh = await _tokenStorage.getRefreshToken();
        await _apiClient.dio.post<void>(
          '/api/auth/logout',
          data: refresh != null ? {'refreshToken': refresh} : null,
          options: opts,
        );
      }
    } catch (_) {
      // Même hors-ligne, on purge toujours les jetons locaux
    } finally {
      await _tokenStorage.clearAll();
      await _localDb.clearCacheForLogout();
    }
  }
}
