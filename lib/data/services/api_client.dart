import 'dart:async';
import 'package:dio/dio.dart';
import '../../core/config/api_config.dart';
import 'token_storage_service.dart';

class ApiFailure implements Exception {
  const ApiFailure(this.message, {this.statusCode, this.isNetworkError = false});

  final String message;
  final int? statusCode;
  final bool isNetworkError;

  @override
  String toString() => message;
}

/// Client HTTP Dio sécurisé :
/// - Injecte automatiquement le header `Authorization: Bearer <accessToken>`
/// - Gère la rotation automatique du Refresh Token sur `401` (avec verrou pour éviter les doublons)
/// - Traduit proprement les erreurs réseau / API en messages français clairs
class ApiClient {
  ApiClient({
    required TokenStorageService tokenStorage,
    this.onSessionExpired,
  }) : _tokenStorage = tokenStorage {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: ApiConfig.connectTimeout,
        receiveTimeout: ApiConfig.receiveTimeout,
        headers: const {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    _refreshDio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: ApiConfig.connectTimeout,
        receiveTimeout: ApiConfig.receiveTimeout,
        headers: const {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final skipAuth = options.extra['skipAuth'] == true;
          if (!skipAuth) {
            final token = await _tokenStorage.getAccessToken();
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          }
          handler.next(options);
        },
        onError: (err, handler) async {
          final status = err.response?.statusCode;
          final isAuthEndpoint = err.requestOptions.path.startsWith('/api/auth/login') ||
              err.requestOptions.path.startsWith('/api/auth/refresh');
          final alreadyRetried = err.requestOptions.extra['_retried'] == true;

          if (status == 401 && !isAuthEndpoint && !alreadyRetried) {
            final refreshed = await _tryRefreshToken();
            if (refreshed) {
              final newAccess = await _tokenStorage.getAccessToken();
              final retryOpts = err.requestOptions;
              retryOpts.headers['Authorization'] = 'Bearer $newAccess';
              retryOpts.extra['_retried'] = true;
              try {
                final response = await _dio.fetch<dynamic>(retryOpts);
                return handler.resolve(response);
              } on DioException catch (retryErr) {
                return handler.next(retryErr);
              }
            }
          }
          handler.next(err);
        },
      ),
    );
  }

  late final Dio _dio;
  late final Dio _refreshDio;
  final TokenStorageService _tokenStorage;
  final Future<void> Function()? onSessionExpired;

  Completer<bool>? _refreshCompleter;

  Dio get dio => _dio;

  String get currentBaseUrl => _dio.options.baseUrl;

  Future<void> loadSavedBaseUrl() async {
    final saved = await _tokenStorage.getServerUrl();
    if (saved != null && saved.isNotEmpty) {
      setBaseUrl(saved);
    }
  }

  void setBaseUrl(String url) {
    final cleaned = url.trim().replaceAll(RegExp(r'/+$'), '');
    if (cleaned.isEmpty) return;
    _dio.options.baseUrl = cleaned;
    _refreshDio.options.baseUrl = cleaned;
  }

  Future<bool> _tryRefreshToken() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    _refreshCompleter = Completer<bool>();
    try {
      final currentRefresh = await _tokenStorage.getRefreshToken();
      if (currentRefresh == null || currentRefresh.isEmpty) {
        await _handleExpired();
        _refreshCompleter!.complete(false);
        return false;
      }

      final response = await _refreshDio.post<Map<String, dynamic>>(
        '/api/auth/refresh',
        data: {'refreshToken': currentRefresh},
      );

      final data = response.data;
      if (data != null && data['accessToken'] != null && data['refreshToken'] != null) {
        await _tokenStorage.saveTokens(
          accessToken: data['accessToken'] as String,
          refreshToken: data['refreshToken'] as String,
        );
        _refreshCompleter!.complete(true);
        return true;
      }

      await _handleExpired();
      _refreshCompleter!.complete(false);
      return false;
    } catch (_) {
      await _handleExpired();
      _refreshCompleter!.complete(false);
      return false;
    } finally {
      _refreshCompleter = null;
    }
  }

  Future<void> _handleExpired() async {
    await _tokenStorage.clearAll();
    if (onSessionExpired != null) {
      await onSessionExpired!();
    }
  }

  static ApiFailure parseError(Object error) {
    if (error is ApiFailure) return error;
    if (error is DioException) {
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          error.type == DioExceptionType.connectionError) {
        return const ApiFailure(
          'Connexion au serveur impossible. Vérifiez votre connexion internet.',
          isNetworkError: true,
        );
      }

      final status = error.response?.statusCode;
      final body = error.response?.data;
      if (body is Map<String, dynamic>) {
        final details = body['details'];
        if (details is Map<String, dynamic> && details.isNotEmpty) {
          final firstDetail = details.values.first?.toString();
          if (firstDetail != null && firstDetail.isNotEmpty) {
            return ApiFailure(firstDetail, statusCode: status);
          }
        }
        final msg = body['message']?.toString();
        if (msg != null && msg.isNotEmpty) {
          return ApiFailure(msg, statusCode: status);
        }
      }
      return ApiFailure(
        'Erreur serveur (code ${status ?? "inconnu"}).',
        statusCode: status,
      );
    }
    return const ApiFailure('Une erreur inattendue est survenue.');
  }
}
