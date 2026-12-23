/// Configuration centrale de l'API PonteTrack.
///
/// Par défaut, `10.0.2.2` pointe vers `localhost` de la machine hôte depuis un émulateur Android.
/// Sur un téléphone physique (Wi-Fi local), lancer avec :
/// `flutter run --dart-define=API_BASE_URL=http://192.168.1.X:8080`
class ApiConfig {
  const ApiConfig._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);
}
