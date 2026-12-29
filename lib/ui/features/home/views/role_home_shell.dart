import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/success_popup.dart';
import '../../../../data/repositories/elevage_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../../data/services/connectivity_service.dart';
import '../../../../data/services/local_db_service.dart';
import '../../../../domain/models/auth_models.dart';
import '../../agent/views/agent_lots_tab.dart';
import '../../agent/views/agent_releve_tab.dart';
import '../../agent/views/agent_sync_tab.dart';
import '../../auth/view_models/auth_view_model.dart';
import '../../common/subscription_payment_card.dart';
import '../../chef/views/chef_dashboard_tab.dart';
import '../../chef/views/chef_lots_tab.dart';
import '../../chef/views/chef_releves_tab.dart';
import '../../chef/views/chef_sante_tab.dart';
import '../../chef/views/chef_stocks_tab.dart';
import '../../commercial/views/commercial_clients_tab.dart';
import '../../commercial/views/commercial_creances_tab.dart';
import '../../commercial/views/commercial_stock_oeufs_tab.dart';
import '../../commercial/views/commercial_ventes_tab.dart';
import '../../owner/views/owner_dashboard_tab.dart';
import '../../owner/views/owner_elevage_tab.dart';
import '../../owner/views/owner_equipe_tab.dart';
import '../../owner/views/owner_stocks_tab.dart';
import '../../owner/views/owner_ventes_tab.dart';

class RoleHomeShell extends StatefulWidget {
  const RoleHomeShell({super.key});

  @override
  State<RoleHomeShell> createState() => _RoleHomeShellState();
}

class _RoleHomeShellState extends State<RoleHomeShell> {
  int _selectedIndex = 0;
  int _pendingSyncCount = 0;
  bool _isBannerSyncing = false;

  // Garde les onglets déjà visités en mémoire (lazy IndexedStack) pour éviter de
  // recharger toutes les API à chaque changement d'onglet.
  String? _activeScopeKey;
  final Set<int> _visitedTabs = {0};
  int _dashboardRefreshTick = 0;

  void _selectTab(int index) {
    setState(() {
      _selectedIndex = index;
      _visitedTabs.add(index);
      if (index == 0) {
        _dashboardRefreshTick++;
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _refreshPendingCount();
  }

  Future<void> _refreshPendingCount() async {
    final authVm = context.read<AuthViewModel>();
    if (authVm.isPreviewMode) return;
    final fermeId = authVm.activeFerme?.id;
    if (fermeId == null) return;
    final count = await context.read<LocalDbService>().countPendingReleves(fermeId);
    if (mounted) {
      setState(() => _pendingSyncCount = count);
    }
  }

  Future<void> _syncFromBanner() async {
    final authVm = context.read<AuthViewModel>();
    final fermeId = authVm.activeFerme?.id;
    if (authVm.isPreviewMode || fermeId == null || _isBannerSyncing) return;
    setState(() => _isBannerSyncing = true);
    try {
      final result = await context.read<ElevageRepository>().syncPendingReleves(fermeId);
      await _refreshPendingCount();
      if (!mounted) return;
      final totalOk = result.synchronises + result.dejaExistants;
      await showSuccessPopup(
        context,
        title: result.erreurs == 0 ? 'Synchronisation réussie !' : 'Synchronisation partielle',
        subtitle: result.erreurs == 0
            ? 'Tous les ramassages en attente sont envoyés.'
            : '${result.erreurs} ramassage(s) en erreur à vérifier.',
        highlight: '$totalOk ramassage(s) synchronisé(s)',
        icon: Icons.cloud_done_rounded,
      );
    } on ApiFailure catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppTheme.dangerRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isBannerSyncing = false);
    }
  }

  List<_NavTab> _tabsForRole(UserRole role) {
    return switch (role) {
      UserRole.proprietaire => const [
          _NavTab('Accueil', Icons.home_rounded, 'Résumé de la ferme & bénéfices'),
          _NavTab('Poulaillers', Icons.egg_outlined, 'Poulaillers, bandes & ramassages'),
          _NavTab('Stocks', Icons.inventory_2_outlined, 'Aliments, œufs, prix & vaccins'),
          _NavTab('Ventes', Icons.point_of_sale_outlined, 'Ventes, clients, impayés & dépenses'),
          _NavTab('Équipe', Icons.groups_outlined, 'Employés & historique'),
        ],
      UserRole.chefElevage => const [
          _NavTab('Accueil', Icons.home_rounded, 'Santé des poules & ponte du jour'),
          _NavTab('Poulaillers', Icons.egg_outlined, 'Poulaillers & bandes de poules'),
          _NavTab('Ramassages', Icons.edit_note_rounded, 'Ramassages d\'œufs & aliment'),
          _NavTab('Vaccins', Icons.vaccines_outlined, 'Vaccins, soins & alertes'),
          _NavTab('Stocks', Icons.inventory_2_outlined, 'Aliments, œufs & prix'),
        ],
      UserRole.agentTerrain => const [
          _NavTab('Ramasser', Icons.add_circle_rounded, 'Noter les œufs ramassés en 3 étapes'),
          _NavTab('Poulaillers', Icons.home_work_outlined, 'Mes poulaillers du jour'),
          _NavTab('Envois', Icons.cloud_upload_outlined, 'Mes ramassages envoyés ou en attente'),
        ],
      UserRole.commercial => const [
          _NavTab('Ventes', Icons.point_of_sale_outlined, 'Nouvelle vente & reçus PDF'),
          _NavTab('Clients', Icons.people_outline, 'Mes clients & contacts'),
          _NavTab('Impayés', Icons.account_balance_wallet_outlined, 'Crédits & encaissements'),
          _NavTab('Œufs', Icons.egg_alt_outlined, 'Stock d\'œufs & tarifs'),
        ],
      UserRole.superAdmin => const [],
    };
  }

  @override
  Widget build(BuildContext context) {
    final authVm = context.watch<AuthViewModel>();
    final isOnline = context.watch<ConnectivityService>().isOnline;
    final user = authVm.user;
    final ferme = authVm.activeFerme;
    if (user == null || ferme == null) {
      return const Scaffold(
        backgroundColor: Color(0xFFF6F9F6),
        body: SizedBox.shrink(),
      );
    }

    // Écran dédié si l'abonnement de la ferme a expiré ou si la ferme est suspendue
    if (!authVm.isPreviewMode && ferme.isSuspendueOuExpiree) {
      return _SubscriptionExpiredScreen(
        ferme: ferme,
        canSwitchFarm: user.fermes.length > 1,
        onRefresh: () => authVm.refreshProfile(),
        onSwitchFarm: () => _showFarmSwitcher(context, authVm),
        onLogout: () => _confirmLogout(context, authVm),
      );
    }

    final tabs = _tabsForRole(user.role);
    final scopeKey = 'ferme_${ferme.id}_${user.role.name}_${authVm.isPreviewMode}';
    if (_activeScopeKey != scopeKey) {
      _activeScopeKey = scopeKey;
      _selectedIndex = 0;
      _visitedTabs
        ..clear()
        ..add(0);
    }
    final safeIndex = _selectedIndex >= tabs.length ? 0 : _selectedIndex;
    _visitedTabs.add(safeIndex);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Image.asset(
                'assets/images/logo_pontetrack_icon.png',
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ferme.nom, overflow: TextOverflow.ellipsis),
                  Text(
                    '${user.nomComplet} • ${user.role.label}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (user.fermes.length > 1)
            IconButton(
              tooltip: 'Changer de ferme',
              icon: const Icon(Icons.swap_horiz_rounded),
              onPressed: () => _showFarmSwitcher(context, authVm),
            ),
          if (!authVm.isPreviewMode)
            IconButton(
              tooltip: 'Changer mon mot de passe',
              icon: const Icon(Icons.key_rounded),
              onPressed: () => _showChangePasswordSheet(context, authVm),
            ),
          IconButton(
            tooltip: 'Déconnexion',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => _confirmLogout(context, authVm),
          ),
        ],
      ),
      body: Column(
        children: [
          _NetworkStatusBanner(
            isOnline: isOnline,
            pendingCount: _pendingSyncCount,
            isSyncing: _isBannerSyncing,
            onSyncNow: (!authVm.isPreviewMode && isOnline && _pendingSyncCount > 0)
                ? _syncFromBanner
                : null,
          ),
          if (!authVm.isPreviewMode && (ferme.isExpireBientot || ferme.isGrace))
            _SubscriptionReminderBanner(ferme: ferme),
          Expanded(
            child: KeyedSubtree(
              key: ValueKey(scopeKey),
              child: IndexedStack(
                index: safeIndex,
                children: [
                  for (var i = 0; i < tabs.length; i++)
                    _visitedTabs.contains(i)
                        ? _buildTabBody(user.role, ferme, tabs, i, isOnline, authVm.isPreviewMode)
                        : const SizedBox.shrink(),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIndex,
        onDestinationSelected: _selectTab,
        destinations: [
          for (final t in tabs)
            NavigationDestination(icon: Icon(t.icon), label: t.label),
        ],
      ),
    );
  }

  Widget _buildTabBody(
    UserRole role,
    FermeResume ferme,
    List<_NavTab> tabs,
    int safeIndex,
    bool isOnline,
    bool isPreviewMode,
  ) {
    void onReleveSaved() {
      if (isPreviewMode) {
        setState(() => _pendingSyncCount++);
      } else {
        _refreshPendingCount();
      }
    }

    void onSyncDone() {
      if (isPreviewMode) {
        setState(() => _pendingSyncCount = 0);
      } else {
        _refreshPendingCount();
      }
    }

    if (role == UserRole.proprietaire && safeIndex == 0) {
      return OwnerDashboardTab(
        fermeNom: ferme.nom,
        refreshTick: _dashboardRefreshTick,
        onNavigateTab: _selectTab,
      );
    }
    if (role == UserRole.proprietaire && safeIndex == 1) {
      return const OwnerElevageTab();
    }
    if (role == UserRole.proprietaire && safeIndex == 2) {
      return const OwnerStocksTab();
    }
    if (role == UserRole.proprietaire && safeIndex == 3) {
      return const OwnerVentesTab();
    }
    if (role == UserRole.proprietaire && safeIndex == 4) {
      return const OwnerEquipeTab();
    }
    if (role == UserRole.agentTerrain && safeIndex == 0) {
      return AgentReleveTab(
        onReleveSavedLocally: onReleveSaved,
      );
    }
    if (role == UserRole.agentTerrain && safeIndex == 1) {
      return AgentLotsTab(
        onGoToReleve: () => _selectTab(0),
      );
    }
    if (role == UserRole.agentTerrain && safeIndex == 2) {
      return AgentSyncTab(
        isOnline: isOnline,
        onSyncCompleted: onSyncDone,
        onGoToReleve: () => _selectTab(0),
      );
    }
    if (role == UserRole.chefElevage && safeIndex == 0) {
      return ChefDashboardTab(
        fermeNom: ferme.nom,
        refreshTick: _dashboardRefreshTick,
        onNavigateTab: _selectTab,
      );
    }
    if (role == UserRole.chefElevage && safeIndex == 1) {
      return ChefLotsTab(
        onNavigateTab: _selectTab,
      );
    }
    if (role == UserRole.chefElevage && safeIndex == 2) {
      return ChefRelevesTab(
        onReleveSavedLocally: onReleveSaved,
      );
    }
    if (role == UserRole.chefElevage && safeIndex == 3) {
      return const ChefSanteTab();
    }
    if (role == UserRole.chefElevage && safeIndex == 4) {
      return const ChefStocksTab();
    }
    if (role == UserRole.commercial && safeIndex == 0) {
      return const CommercialVentesTab();
    }
    if (role == UserRole.commercial && safeIndex == 1) {
      return CommercialClientsTab(
        onGoToVentes: () => _selectTab(0),
        onGoToCreances: () => _selectTab(2),
      );
    }
    if (role == UserRole.commercial && safeIndex == 2) {
      return const CommercialCreancesTab();
    }
    if (role == UserRole.commercial && safeIndex == 3) {
      return CommercialStockOeufsTab(
        onGoToVentes: () => _selectTab(0),
      );
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: AppTheme.surfaceTint,
                  child: Icon(
                    tabs[safeIndex].icon,
                    size: 36,
                    color: AppTheme.primaryGreen,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  tabs[safeIndex].label,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  tabs[safeIndex].description,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 16),
                Chip(
                  avatar: const Icon(Icons.construction_rounded, size: 18, color: AppTheme.primaryGreen),
                  label: Text('Prochaine page UI • Ferme #${ferme.id}'),
                  backgroundColor: AppTheme.surfaceTint,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showFarmSwitcher(BuildContext context, AuthViewModel authVm) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Changer de ferme active',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            for (final f in (authVm.user?.fermes ?? const <FermeResume>[]))
              ListTile(
                leading: const Icon(Icons.agriculture, color: AppTheme.primaryGreen),
                title: Text(f.nom),
                subtitle: Text(f.localisation ?? ''),
                trailing: f.id == authVm.activeFerme?.id
                    ? const Icon(Icons.check_circle, color: AppTheme.primaryGreen)
                    : null,
                onTap: () {
                  Navigator.pop(ctx);
                  authVm.selectFerme(f);
                  _refreshPendingCount();
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showChangePasswordSheet(BuildContext context, AuthViewModel authVm) async {
    final oldCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? errorMsg;
    bool loading = false;

    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              MediaQuery.viewInsetsOf(ctx).bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Changer mon mot de passe',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                if (errorMsg != null) ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      errorMsg!,
                      style: const TextStyle(color: AppTheme.dangerRed, fontSize: 13),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                TextField(
                  controller: oldCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Ancien mot de passe',
                    prefixIcon: Icon(Icons.lock_outline_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: newCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Nouveau mot de passe (min. 8 car.)',
                    prefixIcon: Icon(Icons.vpn_key_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: confirmCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirmer le nouveau mot de passe',
                    prefixIcon: Icon(Icons.check_circle_outline_rounded),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: loading
                      ? null
                      : () async {
                          if (newCtrl.text.length < 8) {
                            setModalState(() => errorMsg = 'Minimum 8 caractères requis.');
                            return;
                          }
                          if (newCtrl.text != confirmCtrl.text) {
                            setModalState(() => errorMsg = 'Les deux mots de passe ne correspondent pas.');
                            return;
                          }
                          setModalState(() {
                            loading = true;
                            errorMsg = null;
                          });
                          final err = await authVm.changePassword(
                            ancienMotDePasse: oldCtrl.text,
                            nouveauMotDePasse: newCtrl.text,
                          );
                          if (!ctx.mounted) return;
                          if (err != null) {
                            setModalState(() {
                              loading = false;
                              errorMsg = err;
                            });
                          } else {
                            Navigator.pop(ctx, true);
                          }
                        },
                  child: loading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Enregistrer le mot de passe'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (changed == true && context.mounted) {
      await showSuccessPopup(
        context,
        title: 'Mot de passe modifié !',
        subtitle: 'Veuillez vous reconnecter avec votre nouveau mot de passe.',
        icon: Icons.verified_user_rounded,
      );
    }
  }

  Future<void> _confirmLogout(BuildContext context, AuthViewModel authVm) async {
    final user = authVm.user;
    final ferme = authVm.activeFerme;
    final rawInit =
        '${(user?.prenom.isNotEmpty ?? false) ? user!.prenom[0] : ''}${(user?.nom.isNotEmpty ?? false) ? user!.nom[0] : ''}'
            .toUpperCase();
    final initials = rawInit.isEmpty ? 'U' : rawInit;
    bool disconnecting = false;
    String? activeMode;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Center(
                  child: Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: AppTheme.dangerRed.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.logout_rounded,
                      color: AppTheme.dangerRed,
                      size: 34,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Se déconnecter ?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Vous pourrez vous reconnecter à tout moment avec votre compte.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.5, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 16),

                // Carte récapitulative du compte connecté
                if (user != null)
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF6F9F6),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.primaryGreen.withValues(alpha: 0.18)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryGreen,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            initials,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.nomComplet,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${user.role.label}${ferme != null ? " • ${ferme.nom}" : ""}',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Colors.grey.shade700,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                // Information rassurante si des relevés locaux attendent une synchronisation
                if (_pendingSyncCount > 0) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8E1),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.accentAmber.withValues(alpha: 0.45)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline_rounded, color: AppTheme.accentAmber, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '$_pendingSyncCount ramassage(s) en attente d\'envoi resteront sauvegardés sur ce téléphone.',
                            style: TextStyle(
                              fontSize: 12.2,
                              fontWeight: FontWeight.w600,
                              color: Colors.brown.shade800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 18),

                // Bouton principal : déconnexion de cet appareil
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.dangerRed,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: disconnecting
                      ? null
                      : () async {
                          setModalState(() {
                            disconnecting = true;
                            activeMode = 'one';
                          });
                          if (ctx.mounted) Navigator.pop(ctx);
                          await authVm.logout(allDevices: false);
                        },
                  icon: (disconnecting && activeMode == 'one')
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                        )
                      : const Icon(Icons.phone_android_rounded, size: 20),
                  label: const Text(
                    'Déconnecter cet appareil',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                ),

                const SizedBox(height: 10),

                // Bouton secondaire : tous les appareils
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.dangerRed,
                    side: BorderSide(color: AppTheme.dangerRed.withValues(alpha: 0.4)),
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: disconnecting
                      ? null
                      : () async {
                          setModalState(() {
                            disconnecting = true;
                            activeMode = 'all';
                          });
                          if (ctx.mounted) Navigator.pop(ctx);
                          await authVm.logout(allDevices: true);
                        },
                  icon: (disconnecting && activeMode == 'all')
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2.2, color: AppTheme.dangerRed),
                        )
                      : const Icon(Icons.devices_other_rounded, size: 19),
                  label: const Text(
                    'Déconnecter tous mes appareils',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ),

                const SizedBox(height: 6),

                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(double.infinity, 44),
                    foregroundColor: Colors.grey.shade700,
                  ),
                  onPressed: disconnecting ? null : () => Navigator.pop(ctx),
                  child: const Text(
                    'Rester connecté',
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NetworkStatusBanner extends StatelessWidget {
  const _NetworkStatusBanner({
    required this.isOnline,
    required this.pendingCount,
    this.isSyncing = false,
    this.onSyncNow,
  });

  final bool isOnline;
  final int pendingCount;
  final bool isSyncing;
  final VoidCallback? onSyncNow;

  @override
  Widget build(BuildContext context) {
    if (isOnline && pendingCount == 0) return const SizedBox.shrink();

    final bgColor = isOnline ? Colors.blue.shade50 : Colors.orange.shade100;
    final fgColor = isOnline ? AppTheme.infoBlue : AppTheme.accentAmber;
    final icon = isOnline ? Icons.sync : Icons.wifi_off;
    final text = !isOnline
        ? 'Pas d\'internet${pendingCount > 0 ? " • $pendingCount ramassage(s) gardé(s) sur le téléphone" : " • vous pouvez continuer"}'
        : '$pendingCount ramassage(s) à envoyer au serveur';

    return Container(
      width: double.infinity,
      color: bgColor,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: fgColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: fgColor, fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
          if (onSyncNow != null)
            TextButton(
              onPressed: isSyncing ? null : onSyncNow,
              style: TextButton.styleFrom(
                foregroundColor: fgColor,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                isSyncing ? 'Envoi...' : 'Envoyer',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
              ),
            ),
        ],
      ),
    );
  }
}

class _SubscriptionReminderBanner extends StatelessWidget {
  const _SubscriptionReminderBanner({required this.ferme});

  final FermeResume ferme;

  @override
  Widget build(BuildContext context) {
    final isGrace = ferme.isGrace;
    final bg = isGrace ? const Color(0xFFFFEBEE) : const Color(0xFFFFF8E1);
    final fg = isGrace ? AppTheme.dangerRed : const Color(0xFFB45309);
    final j = ferme.joursRestantsAbonnement;

    final String message;
    if (isGrace) {
      final restGrace = (3 + j).clamp(0, 3);
      message = restGrace > 0
          ? 'Abonnement expiré ! Il reste $restGrace jour(s) avant coupure — pensez à renouveler.'
          : 'Abonnement expiré ! Dernier jour avant coupure de l\'accès.';
    } else if (j == 0) {
      message = 'Votre abonnement expire aujourd\'hui — pensez à renouveler.';
    } else {
      message = 'Abonnement : expire dans $j jour(s) — pensez à renouveler.';
    }

    return InkWell(
      onTap: () => showSubscriptionPaymentSheet(context, ferme),
      child: Container(
        width: double.infinity,
        color: bg,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        child: Row(
          children: [
            Icon(
              isGrace ? Icons.warning_amber_rounded : Icons.schedule_rounded,
              size: 18,
              color: fg,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: fg,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              'Payer',
              style: TextStyle(
                color: fg,
                fontWeight: FontWeight.w900,
                fontSize: 12.5,
                decoration: TextDecoration.underline,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubscriptionExpiredScreen extends StatefulWidget {
  const _SubscriptionExpiredScreen({
    required this.ferme,
    required this.canSwitchFarm,
    required this.onRefresh,
    required this.onSwitchFarm,
    required this.onLogout,
  });

  final FermeResume ferme;
  final bool canSwitchFarm;
  final Future<void> Function() onRefresh;
  final VoidCallback onSwitchFarm;
  final VoidCallback onLogout;

  @override
  State<_SubscriptionExpiredScreen> createState() => _SubscriptionExpiredScreenState();
}

class _SubscriptionExpiredScreenState extends State<_SubscriptionExpiredScreen> {
  bool _refreshing = false;

  String _formatDate(String? iso) {
    if (iso == null || iso.isEmpty) return '—';
    final parts = iso.split('-');
    if (parts.length != 3) return iso;
    return '${parts[2]}/${parts[1]}/${parts[0]}';
  }

  String _formatFcfa(double amount) {
    final s = amount.round().toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final pos = s.length - i;
      buf.write(s[i]);
      if (pos > 1 && pos % 3 == 1) buf.write(' ');
    }
    return '${buf.toString()} FCFA / mois';
  }

  @override
  Widget build(BuildContext context) {
    final isExpired = widget.ferme.statutAbonnement.toUpperCase() == 'EXPIRE';

    return Scaffold(
      backgroundColor: const Color(0xFFF6F9F6),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          color: AppTheme.dangerRed.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.lock_clock_rounded,
                          color: AppTheme.dangerRed,
                          size: 42,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        isExpired ? 'Abonnement expiré' : 'Accès temporairement suspendu',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isExpired
                            ? 'L\'abonnement mensuel de votre ferme est arrivé à échéance. Vos données sont en sécurité et seront immédiatement accessibles dès le renouvellement.'
                            : 'L\'accès à cette ferme a été temporairement suspendu par l\'administrateur PonteTrack.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.8,
                          color: Colors.grey.shade700,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF6F9F6),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppTheme.primaryGreen.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              widget.ferme.nom,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.primaryGreen,
                              ),
                            ),
                            const SizedBox(height: 6),
                            if (widget.ferme.dateFinAbonnement != null)
                              Text(
                                'Échéance : ${_formatDate(widget.ferme.dateFinAbonnement)}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.grey.shade800,
                                ),
                              ),
                            const SizedBox(height: 4),
                            Text(
                              'Tarif mensuel : ${_formatFcfa(widget.ferme.montantMensuelAbonnement)}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      SubscriptionPaymentChannelsCard(ferme: widget.ferme),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.primaryGreen,
                            minimumSize: const Size(double.infinity, 50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          onPressed: _refreshing
                              ? null
                              : () async {
                                  setState(() => _refreshing = true);
                                  await widget.onRefresh();
                                  if (mounted) setState(() => _refreshing = false);
                                },
                          icon: _refreshing
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.refresh_rounded),
                          label: Text(
                            _refreshing ? 'Vérification...' : 'J\'ai renouvelé — Actualiser',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                      if (widget.canSwitchFarm) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: widget.onSwitchFarm,
                            icon: const Icon(Icons.swap_horiz_rounded),
                            label: const Text('Changer de ferme'),
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: widget.onLogout,
                        icon: const Icon(Icons.logout_rounded, size: 18),
                        label: const Text('Se déconnecter'),
                        style: TextButton.styleFrom(foregroundColor: Colors.grey.shade700),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTab {
  const _NavTab(this.label, this.icon, this.description);
  final String label;
  final IconData icon;
  final String description;
}
