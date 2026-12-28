import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/charge_repository.dart';
import 'data/repositories/dashboard_repository.dart';
import 'data/repositories/elevage_repository.dart';
import 'data/repositories/employe_repository.dart';
import 'data/repositories/sante_repository.dart';
import 'data/repositories/stock_repository.dart';
import 'data/repositories/vente_repository.dart';
import 'data/services/api_client.dart';
import 'data/services/connectivity_service.dart';
import 'data/services/local_db_service.dart';
import 'data/services/token_storage_service.dart';
import 'ui/features/auth/view_models/auth_view_model.dart';
import 'ui/features/auth/views/farm_selection_screen.dart';
import 'ui/features/auth/views/login_screen.dart';
import 'ui/features/home/views/role_home_shell.dart';
import 'ui/features/onboarding/views/onboarding_screen.dart';
import 'ui/features/splash/views/splash_screen.dart';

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
  final elevageRepository = ElevageRepository(
    apiClient: apiClient,
    localDb: localDb,
  );
  final santeRepository = SanteRepository(apiClient: apiClient);
  final stockRepository = StockRepository(apiClient: apiClient);
  final venteRepository = VenteRepository(apiClient: apiClient);
  final chargeRepository = ChargeRepository(apiClient: apiClient);
  final dashboardRepository = DashboardRepository(apiClient: apiClient);
  final employeRepository = EmployeRepository(apiClient: apiClient);
  authViewModel = AuthViewModel(authRepository: authRepository)..initialize();

  runApp(
    MultiProvider(
      providers: [
        Provider<TokenStorageService>.value(value: tokenStorage),
        Provider<LocalDbService>.value(value: localDb),
        Provider<ApiClient>.value(value: apiClient),
        Provider<AuthRepository>.value(value: authRepository),
        Provider<ElevageRepository>.value(value: elevageRepository),
        Provider<SanteRepository>.value(value: santeRepository),
        Provider<StockRepository>.value(value: stockRepository),
        Provider<VenteRepository>.value(value: venteRepository),
        Provider<ChargeRepository>.value(value: chargeRepository),
        Provider<DashboardRepository>.value(value: dashboardRepository),
        Provider<EmployeRepository>.value(value: employeRepository),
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

class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  bool _minSplashDone = false;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 2000), () {
      if (mounted) {
        setState(() => _minSplashDone = true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final authVm = context.watch<AuthViewModel>();
    final showSplash = !_minSplashDone || authVm.status == AuthStatus.initializing;

    final Widget screen = showSplash
        ? const SplashScreen(key: ValueKey('splash'))
        : switch (authVm.status) {
            AuthStatus.initializing => const SplashScreen(key: ValueKey('splash')),
            AuthStatus.onboarding => OnboardingScreen(
                key: const ValueKey('onboarding'),
                onFinished: () => context.read<AuthViewModel>().completeOnboarding(),
              ),
            AuthStatus.unauthenticated => const LoginScreen(key: ValueKey('login')),
            AuthStatus.needsFarmSelection => const FarmSelectionScreen(key: ValueKey('farm')),
            AuthStatus.authenticated => const RoleHomeShell(key: ValueKey('home')),
          };

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      child: screen,
    );
  }
}
