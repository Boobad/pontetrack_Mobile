import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../data/services/connectivity_service.dart';
import '../../../../data/services/local_db_service.dart';
import '../../../../domain/models/auth_models.dart';
import '../../agent/views/agent_lots_tab.dart';
import '../../agent/views/agent_releve_tab.dart';
import '../../agent/views/agent_sync_tab.dart';
import '../../auth/view_models/auth_view_model.dart';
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

  @override
  void initState() {
    super.initState();
    _refreshPendingCount();
  }

  Future<void> _refreshPendingCount() async {
    final fermeId = context.read<AuthViewModel>().activeFerme?.id;
    if (fermeId == null) return;
    final count = await context.read<LocalDbService>().countPendingReleves(fermeId);
    if (mounted) {
      setState(() => _pendingSyncCount = count);
    }
  }

  List<_NavTab> _tabsForRole(UserRole role) {
    return switch (role) {
      UserRole.proprietaire => const [
          _NavTab('Tableau', Icons.dashboard_rounded, 'KPIs, courbes de ponte & marges (Push 4)'),
          _NavTab('Élevage', Icons.egg_outlined, 'Bâtiments, lots & relevés quotidiens (Push 2)'),
          _NavTab('Stocks', Icons.inventory_2_outlined, 'Aliments, œufs, tarifs & prophylaxie (Push 3)'),
          _NavTab('Ventes', Icons.point_of_sale_outlined, 'Clients, factures PDF, créances & charges (Push 4)'),
          _NavTab('Équipe', Icons.groups_outlined, 'Gestion employés & journal d\'audit (Push 4)'),
        ],
      UserRole.chefElevage => const [
          _NavTab('Tableau', Icons.dashboard_rounded, 'KPIs techniques & alertes sanitaires'),
          _NavTab('Lots', Icons.egg_outlined, 'Bâtiments, lots & phases du cycle (Push 2)'),
          _NavTab('Relevés', Icons.edit_note_rounded, 'Relevés quotidiens & sync offline (Push 2)'),
          _NavTab('Santé', Icons.vaccines_outlined, 'Calendrier vaccinal & rappels J-2/J (Push 3)'),
          _NavTab('Stocks', Icons.inventory_2_outlined, 'Stocks aliments, œufs & tarifs (Push 3)'),
        ],
      UserRole.agentTerrain => const [
          _NavTab('Relevé', Icons.add_circle_outline, 'Saisie rapide terrain < 30s hors-ligne (Push 2)'),
          _NavTab('Mes Lots', Icons.egg_outlined, 'Poulaillers & lots assignés (Push 2)'),
          _NavTab('Sync', Icons.sync_rounded, 'File de synchronisation hors-ligne (Push 2)'),
        ],
      UserRole.commercial => const [
          _NavTab('Ventes', Icons.point_of_sale_outlined, 'Nouvelle vente & factures PDF (Push 4)'),
          _NavTab('Clients', Icons.people_outline, 'Grossistes, revendeurs & particuliers (Push 4)'),
          _NavTab('Créances', Icons.account_balance_wallet_outlined, 'Encaissements & relances crédit (Push 4)'),
          _NavTab('Stock Œufs', Icons.egg_alt_outlined, 'Disponibilités alvéoles & cartons (Push 3)'),
        ],
      UserRole.superAdmin => const [],
    };
  }

  @override
  Widget build(BuildContext context) {
    final authVm = context.watch<AuthViewModel>();
    final isOnline = context.watch<ConnectivityService>().isOnline;
    final user = authVm.user!;
    final ferme = authVm.activeFerme!;
    final tabs = _tabsForRole(user.role);
    final safeIndex = _selectedIndex >= tabs.length ? 0 : _selectedIndex;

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
          IconButton(
            tooltip: 'Déconnexion',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => _confirmLogout(context, authVm),
          ),
        ],
      ),
      body: Column(
        children: [
          _NetworkStatusBanner(isOnline: isOnline, pendingCount: _pendingSyncCount),
          Expanded(
            child: _buildTabBody(user.role, ferme, tabs, safeIndex, isOnline),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIndex,
        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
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
  ) {
    if (role == UserRole.proprietaire && safeIndex == 0) {
      return OwnerDashboardTab(
        fermeNom: ferme.nom,
        onNavigateTab: (index) => setState(() => _selectedIndex = index),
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
        onReleveSavedLocally: () => setState(() => _pendingSyncCount++),
      );
    }
    if (role == UserRole.agentTerrain && safeIndex == 1) {
      return AgentLotsTab(
        onGoToReleve: () => setState(() => _selectedIndex = 0),
      );
    }
    if (role == UserRole.agentTerrain && safeIndex == 2) {
      return AgentSyncTab(
        isOnline: isOnline,
        onSyncCompleted: () => setState(() => _pendingSyncCount = 0),
        onGoToReleve: () => setState(() => _selectedIndex = 0),
      );
    }
    if (role == UserRole.chefElevage && safeIndex == 0) {
      return ChefDashboardTab(
        fermeNom: ferme.nom,
        onNavigateTab: (index) => setState(() => _selectedIndex = index),
      );
    }
    if (role == UserRole.chefElevage && safeIndex == 1) {
      return ChefLotsTab(
        onNavigateTab: (index) => setState(() => _selectedIndex = index),
      );
    }
    if (role == UserRole.chefElevage && safeIndex == 2) {
      return ChefRelevesTab(
        onReleveSavedLocally: () => setState(() => _pendingSyncCount++),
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
        onGoToVentes: () => setState(() => _selectedIndex = 0),
        onGoToCreances: () => setState(() => _selectedIndex = 2),
      );
    }
    if (role == UserRole.commercial && safeIndex == 2) {
      return const CommercialCreancesTab();
    }
    if (role == UserRole.commercial && safeIndex == 3) {
      return CommercialStockOeufsTab(
        onGoToVentes: () => setState(() => _selectedIndex = 0),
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
            for (final f in authVm.user!.fermes)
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

  Future<void> _confirmLogout(BuildContext context, AuthViewModel authVm) async {
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Voulez-vous vous déconnecter de cet appareil ou de tous vos appareils ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'all'),
            child: const Text('Tous les appareils', style: TextStyle(color: AppTheme.dangerRed)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, 'one'),
            child: const Text('Cet appareil'),
          ),
        ],
      ),
    );
    if (choice == 'one') {
      await authVm.logout(allDevices: false);
    } else if (choice == 'all') {
      await authVm.logout(allDevices: true);
    }
  }
}

class _NetworkStatusBanner extends StatelessWidget {
  const _NetworkStatusBanner({required this.isOnline, required this.pendingCount});

  final bool isOnline;
  final int pendingCount;

  @override
  Widget build(BuildContext context) {
    if (isOnline && pendingCount == 0) return const SizedBox.shrink();

    final bgColor = isOnline ? Colors.blue.shade50 : Colors.orange.shade100;
    final fgColor = isOnline ? AppTheme.infoBlue : AppTheme.accentAmber;
    final icon = isOnline ? Icons.sync : Icons.wifi_off;
    final text = !isOnline
        ? 'Mode Hors-Ligne actif${pendingCount > 0 ? " • $pendingCount relevé(s) en attente" : ""}'
        : '$pendingCount relevé(s) en attente de synchronisation';

    return Container(
      width: double.infinity,
      color: bgColor,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
        ],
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
