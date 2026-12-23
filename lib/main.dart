import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/auth_repository.dart';
import 'data/services/api_client.dart';
import 'data/services/connectivity_service.dart';
import 'data/services/local_db_service.dart';
import 'data/services/token_storage_service.dart';
import 'ui/features/auth/view_models/auth_view_model.dart';
import 'ui/features/auth/views/farm_selection_screen.dart';
import 'ui/features/auth/views/login_screen.dart';
import 'ui/features/home/views/role_home_shell.dart';
import 'ui/features/onboarding/views/onboarding_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final tokenStorage = TokenStorageService();
  final localDb = LocalDbService();
  final connectivity = ConnectivityService();

  late AuthViewModel authViewModel;
  final apiClient = ApiClient(
    tokenStorage: tokenStorage,
    onSessionExpired: () => authViewModel.forceSessionExpired(),
  );
  final authRepository = AuthRepository(
    apiClient: apiClient,
    tokenStorage: tokenStorage,
    localDb: localDb,
  );
  authViewModel = AuthViewModel(authRepository: authRepository)..initialize();

  runApp(
    MultiProvider(
      providers: [
        Provider<TokenStorageService>.value(value: tokenStorage),
        Provider<LocalDbService>.value(value: localDb),
        Provider<ApiClient>.value(value: apiClient),
        Provider<AuthRepository>.value(value: authRepository),
        ChangeNotifierProvider<ConnectivityService>.value(value: connectivity),
        ChangeNotifierProvider<AuthViewModel>.value(value: authViewModel),
      ],
      child: const PonteTrackApp(),
    ),
  );
}

class PonteTrackApp extends StatelessWidget {
  const PonteTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PonteTrack',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const _AuthGate(),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final authVm = context.watch<AuthViewModel>();
    return switch (authVm.status) {
      AuthStatus.initializing => const Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: AppTheme.primaryGreen),
                SizedBox(height: 16),
                Text('Chargement sécurisé de PonteTrack...'),
              ],
            ),
          ),
        ),
      AuthStatus.onboarding => OnboardingScreen(
          onFinished: () => context.read<AuthViewModel>().completeOnboarding(),
        ),
      AuthStatus.unauthenticated => const LoginScreen(),
      AuthStatus.needsFarmSelection => const FarmSelectionScreen(),
      AuthStatus.authenticated => const RoleHomeShell(),
    };
  }
}
