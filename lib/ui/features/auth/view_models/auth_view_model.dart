import 'package:flutter/foundation.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../../domain/models/auth_models.dart';

enum AuthStatus {
  initializing,
  onboarding,
  unauthenticated,
  needsFarmSelection,
  authenticated,
}

class AuthViewModel extends ChangeNotifier {
  AuthViewModel({required AuthRepository authRepository})
      : _authRepository = authRepository;

  final AuthRepository _authRepository;

  AuthStatus _status = AuthStatus.initializing;
  AuthStatus get status => _status;

  UserProfile? _user;
  UserProfile? get user => _user;

  FermeResume? _activeFerme;
  FermeResume? get activeFerme => _activeFerme;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isPreviewMode = false;
  bool get isPreviewMode => _isPreviewMode;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Future<void> initialize() async {
    _status = AuthStatus.initializing;
    notifyListeners();

    await _authRepository.getServerUrl();

    final seenOnboarding = await _authRepository.hasSeenOnboarding();
    if (!seenOnboarding) {
      _status = AuthStatus.onboarding;
      notifyListeners();
      return;
    }

    await _restoreSessionOrLogin();
  }

  Future<void> completeOnboarding() async {
    await _authRepository.markOnboardingSeen();
    await _restoreSessionOrLogin();
  }

  void replayOnboarding() {
    _status = AuthStatus.onboarding;
    notifyListeners();
  }

  /// Mode Aperçu UI (sans appel API) pour valider visuellement les écrans d'un rôle.
  void enterUiPreviewMode(UserRole role) {
    const demoFermes = [
      FermeResume(
        id: 1,
        nom: 'Ferme Avicole Soleil',
        localisation: 'Songon, Abidjan',
        statut: 'ACTIF',
      ),
      FermeResume(
        id: 2,
        nom: 'Ferme Espoir Nord',
        localisation: 'Bouaké',
        statut: 'ACTIF',
      ),
    ];

    _user = UserProfile(
      id: 100,
      nom: 'Kouassi',
      prenom: 'Jean',
      email: 'apercu@pontetrack.com',
      telephone: '+2250700000002',
      role: role,
      actif: true,
      fermes: role == UserRole.proprietaire ? demoFermes : [demoFermes.first],
    );
    _activeFerme = demoFermes.first;
    _isPreviewMode = true;
    _errorMessage = null;
    _status = AuthStatus.authenticated;
    notifyListeners();
  }

  Future<void> _restoreSessionOrLogin() async {
    final profile = await _authRepository.restoreSession();
    if (profile == null || profile.fermes.isEmpty) {
      _user = null;
      _activeFerme = null;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }

    _user = profile;
    final savedFermeId = await _authRepository.getSavedActiveFermeId();
    if (savedFermeId != null) {
      final matching = profile.fermes.where((f) => f.id == savedFermeId);
      if (matching.isNotEmpty) {
        _activeFerme = matching.first;
        _status = AuthStatus.authenticated;
        notifyListeners();
        return;
      }
    }

    if (profile.fermes.length == 1) {
      _activeFerme = profile.fermes.first;
      await _authRepository.saveActiveFermeId(_activeFerme!.id);
      _status = AuthStatus.authenticated;
    } else {
      _status = AuthStatus.needsFarmSelection;
    }
    notifyListeners();
  }

  Future<bool> login({required String email, required String motDePasse}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final profile = await _authRepository.login(
        email: email,
        motDePasse: motDePasse,
      );
      _isPreviewMode = false;
      _user = profile;
      if (profile.fermes.length == 1) {
        _activeFerme = profile.fermes.first;
        await _authRepository.saveActiveFermeId(_activeFerme!.id);
        _status = AuthStatus.authenticated;
      } else {
        _activeFerme = null;
        _status = AuthStatus.needsFarmSelection;
      }
      return true;
    } on ApiFailure catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> selectFerme(FermeResume ferme) async {
    _activeFerme = ferme;
    await _authRepository.saveActiveFermeId(ferme.id);
    _status = AuthStatus.authenticated;
    notifyListeners();
  }

  /// Re-vérifie le profil et le statut d'abonnement auprès du serveur (ex: après paiement).
  Future<void> refreshProfile() async {
    if (_isPreviewMode) return;
    final profile = await _authRepository.restoreSession();
    if (profile == null) return;
    _user = profile;
    final curId = _activeFerme?.id;
    if (curId != null) {
      final match = profile.fermes.where((f) => f.id == curId).firstOrNull;
      if (match != null) {
        _activeFerme = match;
      } else if (profile.fermes.isNotEmpty) {
        _activeFerme = profile.fermes.first;
      }
    }
    notifyListeners();
  }

  Future<String> getServerUrl() => _authRepository.getServerUrl();

  Future<void> updateServerUrl(String url) => _authRepository.updateServerUrl(url);

  Future<String?> changePassword({
    required String ancienMotDePasse,
    required String nouveauMotDePasse,
  }) async {
    if (_isPreviewMode) {
      return 'Indisponible en mode aperçu UI. Connectez-vous au serveur.';
    }
    try {
      await _authRepository.changePassword(
        ancienMotDePasse: ancienMotDePasse,
        nouveauMotDePasse: nouveauMotDePasse,
      );
      _user = null;
      _activeFerme = null;
      _isPreviewMode = false;
      _errorMessage = null;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return null;
    } on ApiFailure catch (e) {
      return e.message;
    }
  }

  Future<void> logout({bool allDevices = false}) async {
    _isLoading = true;
    notifyListeners();
    try {
      if (!_isPreviewMode) {
        await _authRepository.logout(allDevices: allDevices);
      }
    } finally {
      _user = null;
      _activeFerme = null;
      _isPreviewMode = false;
      _errorMessage = null;
      _isLoading = false;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
    }
  }

  Future<void> forceSessionExpired() async {
    _user = null;
    _activeFerme = null;
    _errorMessage = 'Votre session a expiré. Veuillez vous reconnecter.';
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }
}
