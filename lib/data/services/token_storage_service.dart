import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../domain/models/auth_models.dart';

/// Stockage chiffré (Android Keystore / EncryptedSharedPreferences) pour les jetons
/// d'authentification et le profil utilisateur hors-ligne.
class TokenStorageService {
  TokenStorageService()
      : _storage = const FlutterSecureStorage(
          aOptions: AndroidOptions(encryptedSharedPreferences: true),
        );

  static const _kAccessToken = 'pt_access_token';
  static const _kRefreshToken = 'pt_refresh_token';
  static const _kUserProfile = 'pt_user_profile';
  static const _kActiveFermeId = 'pt_active_ferme_id';
  static const _kOnboardingSeen = 'pt_onboarding_seen';
  static const _kServerUrl = 'pt_server_url';

  final FlutterSecureStorage _storage;

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _storage.write(key: _kAccessToken, value: accessToken);
    await _storage.write(key: _kRefreshToken, value: refreshToken);
  }

  Future<String?> getAccessToken() => _storage.read(key: _kAccessToken);

  Future<String?> getRefreshToken() => _storage.read(key: _kRefreshToken);

  Future<void> saveUserProfile(UserProfile profile) async {
    await _storage.write(
      key: _kUserProfile,
      value: jsonEncode(profile.toJson()),
    );
  }

  Future<UserProfile?> getCachedUserProfile() async {
    final raw = await _storage.read(key: _kUserProfile);
    if (raw == null || raw.isEmpty) return null;
    try {
      return UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveActiveFermeId(int fermeId) async {
    await _storage.write(key: _kActiveFermeId, value: fermeId.toString());
  }

  Future<int?> getActiveFermeId() async {
    final raw = await _storage.read(key: _kActiveFermeId);
    return raw != null ? int.tryParse(raw) : null;
  }

  Future<bool> hasSeenOnboarding() async {
    final raw = await _storage.read(key: _kOnboardingSeen);
    return raw == 'true';
  }

  Future<void> setOnboardingSeen(bool seen) async {
    await _storage.write(key: _kOnboardingSeen, value: seen ? 'true' : 'false');
  }

  Future<String?> getServerUrl() => _storage.read(key: _kServerUrl);

  Future<void> saveServerUrl(String url) async {
    await _storage.write(key: _kServerUrl, value: url.trim());
  }

  Future<void> clearAll() async {
    final seen = await hasSeenOnboarding();
    final serverUrl = await getServerUrl();
    await _storage.deleteAll();
    if (seen) {
      await setOnboardingSeen(true);
    }
    if (serverUrl != null && serverUrl.isNotEmpty) {
      await saveServerUrl(serverUrl);
    }
  }
}
