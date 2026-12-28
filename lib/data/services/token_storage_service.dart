import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../domain/models/auth_models.dart';

/// Stockage chiffré (Android Keystore / EncryptedSharedPreferences) avec cache mémoire
/// pour éviter de solliciter le Keystore Android à chaque requête HTTP (gain massif de fluidité).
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

  // Cache mémoire (évite 200-800 ms de déchiffrement Keystore par requête HTTP)
  String? _cachedAccessToken;
  bool _accessTokenLoaded = false;
  String? _cachedRefreshToken;
  bool _refreshTokenLoaded = false;
  UserProfile? _cachedProfile;
  bool _profileLoaded = false;
  int? _cachedActiveFermeId;
  bool _activeFermeLoaded = false;
  bool? _cachedOnboardingSeen;
  String? _cachedServerUrl;
  bool _serverUrlLoaded = false;

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _cachedAccessToken = accessToken;
    _accessTokenLoaded = true;
    _cachedRefreshToken = refreshToken;
    _refreshTokenLoaded = true;
    await Future.wait([
      _storage.write(key: _kAccessToken, value: accessToken),
      _storage.write(key: _kRefreshToken, value: refreshToken),
    ]);
  }

  Future<String?> getAccessToken() async {
    if (_accessTokenLoaded) return _cachedAccessToken;
    _cachedAccessToken = await _storage.read(key: _kAccessToken);
    _accessTokenLoaded = true;
    return _cachedAccessToken;
  }

  Future<String?> getRefreshToken() async {
    if (_refreshTokenLoaded) return _cachedRefreshToken;
    _cachedRefreshToken = await _storage.read(key: _kRefreshToken);
    _refreshTokenLoaded = true;
    return _cachedRefreshToken;
  }

  Future<void> saveUserProfile(UserProfile profile) async {
    _cachedProfile = profile;
    _profileLoaded = true;
    await _storage.write(
      key: _kUserProfile,
      value: jsonEncode(profile.toJson()),
    );
  }

  Future<UserProfile?> getCachedUserProfile() async {
    if (_profileLoaded) return _cachedProfile;
    final raw = await _storage.read(key: _kUserProfile);
    _profileLoaded = true;
    if (raw == null || raw.isEmpty) {
      _cachedProfile = null;
      return null;
    }
    try {
      _cachedProfile = UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      return _cachedProfile;
    } catch (_) {
      _cachedProfile = null;
      return null;
    }
  }

  Future<void> saveActiveFermeId(int fermeId) async {
    _cachedActiveFermeId = fermeId;
    _activeFermeLoaded = true;
    await _storage.write(key: _kActiveFermeId, value: fermeId.toString());
  }

  Future<int?> getActiveFermeId() async {
    if (_activeFermeLoaded) return _cachedActiveFermeId;
    final raw = await _storage.read(key: _kActiveFermeId);
    _cachedActiveFermeId = raw != null ? int.tryParse(raw) : null;
    _activeFermeLoaded = true;
    return _cachedActiveFermeId;
  }

  Future<bool> hasSeenOnboarding() async {
    if (_cachedOnboardingSeen != null) return _cachedOnboardingSeen!;
    final raw = await _storage.read(key: _kOnboardingSeen);
    _cachedOnboardingSeen = raw == 'true';
    return _cachedOnboardingSeen!;
  }

  Future<void> setOnboardingSeen(bool seen) async {
    _cachedOnboardingSeen = seen;
    await _storage.write(key: _kOnboardingSeen, value: seen ? 'true' : 'false');
  }

  Future<String?> getServerUrl() async {
    if (_serverUrlLoaded) return _cachedServerUrl;
    _cachedServerUrl = await _storage.read(key: _kServerUrl);
    _serverUrlLoaded = true;
    return _cachedServerUrl;
  }

  Future<void> saveServerUrl(String url) async {
    final cleaned = url.trim();
    _cachedServerUrl = cleaned;
    _serverUrlLoaded = true;
    await _storage.write(key: _kServerUrl, value: cleaned);
  }

  Future<void> clearAll() async {
    final seen = await hasSeenOnboarding();
    final serverUrl = await getServerUrl();
    _cachedAccessToken = null;
    _accessTokenLoaded = true;
    _cachedRefreshToken = null;
    _refreshTokenLoaded = true;
    _cachedProfile = null;
    _profileLoaded = true;
    _cachedActiveFermeId = null;
    _activeFermeLoaded = true;

    await _storage.deleteAll();
    if (seen) {
      await setOnboardingSeen(true);
    }
    if (serverUrl != null && serverUrl.isNotEmpty) {
      await saveServerUrl(serverUrl);
    }
  }
}
