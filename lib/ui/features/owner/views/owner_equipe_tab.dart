import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/success_popup.dart';
import '../../../../data/repositories/employe_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../../domain/models/dashboard_equipe_models.dart';
import '../../../../domain/models/sante_stocks_models.dart';
import '../../auth/view_models/auth_view_model.dart';

/// Page 5 du Propriétaire : Mon Équipe & Historique de la ferme.
/// Design moderne, chaleureux et aéré : bandeau héro dégradé avec répartition par rôle,
/// recherche rapide, cartes employés avec avatar + indicateur de statut + actions douces,
/// et timeline claire d'historique sans jargon technique.
class OwnerEquipeTab extends StatefulWidget {
  const OwnerEquipeTab({super.key});

  @override
  State<OwnerEquipeTab> createState() => _OwnerEquipeTabState();
}

class _OwnerEquipeTabState extends State<OwnerEquipeTab> {
  int _subTabIndex = 0; // 0: Mon Équipe, 1: Historique
  String _empFilter = 'Actifs'; // Actifs | Tous | Désactivés
  String _auditFilter = 'Tout';
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  bool _isLoading = false;
  bool _hasLoadedOnce = false;
  String? _error;

  final List<_MockEmploye> _employes = [
    _MockEmploye(
      id: 1,
      nom: 'Traoré',
      prenom: 'Moussa',
      email: 'moussa.chef@fermesoleil.com',
      telephone: '+225 07 00 11 22 33',
      role: 'CHEF_ELEVAGE',
      actif: true,
      lastLogin: 'Aujourd\'hui à 08:14',
    ),
    _MockEmploye(
      id: 2,
      nom: 'Diallo',
      prenom: 'Awa',
      email: 'awa.terrain@fermesoleil.com',
      telephone: '+225 05 12 34 56 78',
      role: 'AGENT_TERRAIN',
      actif: true,
      lastLogin: 'Aujourd\'hui à 07:45',
    ),
    _MockEmploye(
      id: 3,
      nom: 'Yao',
      prenom: 'Konan',
      email: 'konan.terrain@fermesoleil.com',
      telephone: '+225 01 98 76 54 32',
      role: 'AGENT_TERRAIN',
      actif: true,
      lastLogin: 'Hier à 17:20',
    ),
    _MockEmploye(
      id: 4,
      nom: 'Bamba',
      prenom: 'Fatou',
      email: 'fatou.vente@fermesoleil.com',
      telephone: '+225 07 55 66 77 88',
      role: 'COMMERCIAL',
      actif: true,
      lastLogin: 'Aujourd\'hui à 10:05',
    ),
    _MockEmploye(
      id: 5,
      nom: 'Coulibaly',
      prenom: 'Ibrahim',
      email: 'ibrahim.ancien@fermesoleil.com',
      telephone: '+225 05 00 99 88 77',
      role: 'AGENT_TERRAIN',
      actif: false,
      lastLogin: '12/11/2026',
    ),
  ];

  final List<_MockAuditEntry> _audits = [
    _MockAuditEntry(
      titre: 'Prix de l\'alvéole modifié',
      categorie: 'Stocks & Prix',
      auteur: 'Jean Kouassi (Propriétaire)',
      date: '23/12/2026 • 11:20',
      ancienneValeur: '2 400 FCFA / alvéole',
      nouvelleValeur: '2 500 FCFA / alvéole',
      color: AppTheme.primaryGreen,
      icon: Icons.sell_rounded,
    ),
    _MockAuditEntry(
      titre: 'Correction du stock d\'aliment',
      categorie: 'Stocks & Prix',
      auteur: 'Moussa Traoré (Chef d\'Élevage)',
      date: '22/12/2026 • 16:05',
      ancienneValeur: 'Pondeuse Phase 1 : 265 kg',
      nouvelleValeur: 'Pondeuse Phase 1 : 240 kg (sac humidifié)',
      color: AppTheme.accentAmber,
      icon: Icons.tune_rounded,
    ),
    _MockAuditEntry(
      titre: 'Vente annulée',
      categorie: 'Ventes',
      auteur: 'Fatou Bamba (Commercial)',
      date: '21/12/2026 • 14:32',
      ancienneValeur: 'FAC-20261221-C012 • 50 000 FCFA',
      nouvelleValeur: 'Annulée (alvéoles remises en stock)',
      color: AppTheme.dangerRed,
      icon: Icons.cancel_outlined,
    ),
    _MockAuditEntry(
      titre: 'Compte employé désactivé',
      categorie: 'Équipe',
      auteur: 'Jean Kouassi (Propriétaire)',
      date: '15/11/2026 • 09:10',
      ancienneValeur: 'Ibrahim Coulibaly • Actif',
      nouvelleValeur: 'Accès coupé (départ de la ferme)',
      color: AppTheme.infoBlue,
      icon: Icons.person_off_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadRealData);
  }

  Future<void> _loadRealData() async {
    final authVm = context.read<AuthViewModel>();
    if (authVm.isPreviewMode) return;
    final fermeId = authVm.activeFerme?.id;
    if (fermeId == null) return;

    setState(() {
      if (!_hasLoadedOnce) _isLoading = true;
      _error = null;
    });

    try {
      final repo = context.read<EmployeRepository>();
      final results = await Future.wait<dynamic>([
        repo.listEmployes(fermeId),
        repo.getAuditFerme(fermeId, size: 40).catchError((_) => <JournalAuditModel>[]),
      ]);

      final employes = results[0] as List<EmployeModel>;
      final audits = results[1] as List<JournalAuditModel>;

      if (!mounted) return;
      setState(() {
        _employes
          ..clear()
          ..addAll(
            employes.map(
              (e) => _MockEmploye(
                id: e.id,
                nom: e.nom,
                prenom: e.prenom,
                email: e.email,
                telephone: (e.telephone != null && e.telephone!.isNotEmpty)
                    ? e.telephone!
                    : 'Non renseigné',
                role: e.role,
                actif: e.actif && e.affectationActive,
                lastLogin: e.lastLoginAt != null
                    ? formatInstantShortFr(e.lastLoginAt)
                    : 'Jamais connecté',
              ),
            ),
          );

        _audits
          ..clear()
          ..addAll(audits.map(_mapAuditEntry));
        _hasLoadedOnce = true;
        _isLoading = false;
      });
    } on ApiFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = e.message;
      });
    }
  }

  _MockAuditEntry _mapAuditEntry(JournalAuditModel a) {
    final action = a.action.toUpperCase();
    if (action.contains('PRIX') || action.contains('STOCK') || action.contains('MELANGE')) {
      return _MockAuditEntry(
        titre: switch (action) {
          'PRIX_OEUF_MODIFIE' => 'Prix de l\'alvéole modifié',
          'MELANGE_ALIMENT_FABRIQUE' => 'Mélange maison fabriqué',
          'STOCK_ALIMENT_AJUSTE' => 'Correction stock aliment',
          'STOCK_OEUF_AJUSTE' => 'Ajustement stock œufs',
          _ => a.action.replaceAll('_', ' '),
        },
        categorie: 'Stocks & Prix',
        auteur: a.utilisateurEmail ?? 'Système',
        date: formatInstantShortFr(a.dateAction),
        ancienneValeur: a.ancienneValeur ?? '—',
        nouvelleValeur: a.nouvelleValeur ?? '—',
        color: AppTheme.primaryGreen,
        icon: action.contains('MELANGE') ? Icons.blender_rounded : Icons.sell_rounded,
      );
    }
    if (action.contains('VENTE') || action.contains('CHARGE')) {
      return _MockAuditEntry(
        titre: action.contains('ANNULE')
            ? 'Vente annulée'
            : (action.contains('CHARGE') ? 'Dépense supprimée' : a.action.replaceAll('_', ' ')),
        categorie: 'Ventes',
        auteur: a.utilisateurEmail ?? 'Système',
        date: formatInstantShortFr(a.dateAction),
        ancienneValeur: a.ancienneValeur ?? '—',
        nouvelleValeur: a.nouvelleValeur ?? '—',
        color: AppTheme.dangerRed,
        icon: Icons.receipt_long_outlined,
      );
    }
    if (action.contains('EMPLOYE')) {
      return _MockAuditEntry(
        titre: switch (action) {
          'EMPLOYE_CREATED' => 'Nouvel employé ajouté',
          'EMPLOYE_UPDATED' => 'Fiche employé modifiée',
          'EMPLOYE_STATUS_CHANGED' => 'Statut employé modifié',
          _ => a.action.replaceAll('_', ' '),
        },
        categorie: 'Équipe',
        auteur: a.utilisateurEmail ?? 'Propriétaire',
        date: formatInstantShortFr(a.dateAction),
        ancienneValeur: a.ancienneValeur ?? '—',
        nouvelleValeur: a.nouvelleValeur ?? '—',
        color: AppTheme.infoBlue,
        icon: Icons.groups_rounded,
      );
    }
    return _MockAuditEntry(
      titre: switch (action) {
        'LOT_CREATED' => 'Nouvelle bande créée',
        'LOT_PHASE_CHANGED' => 'Phase de ponte modifiée',
        'LOT_TRANSFERT' => 'Transfert entre poulaillers',
        'LOT_CLOTURE' => 'Lot clôturé',
        _ => a.action.replaceAll('_', ' '),
      },
      categorie: 'Équipe',
      auteur: a.utilisateurEmail ?? 'Équipe',
      date: formatInstantShortFr(a.dateAction),
      ancienneValeur: a.ancienneValeur ?? '—',
      nouvelleValeur: a.nouvelleValeur ?? '—',
      color: AppTheme.accentAmber,
      icon: Icons.egg_outlined,
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final actifsCount = _employes.where((e) => e.actif).length;

    return Column(
      children: [
        // Sélecteur de sous-onglets en pilules douces
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: _TopPillTab(
                  label: 'Mon Équipe ($actifsCount)',
                  icon: Icons.groups_rounded,
                  selected: _subTabIndex == 0,
                  onTap: () => setState(() => _subTabIndex = 0),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _TopPillTab(
                  label: 'Historique',
                  icon: Icons.history_rounded,
                  selected: _subTabIndex == 1,
                  onTap: () => setState(() => _subTabIndex = 1),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        if (_error != null)
          Container(
            width: double.infinity,
            color: Colors.red.shade50,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.error_outline_rounded, color: AppTheme.dangerRed, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(_error!, style: const TextStyle(fontSize: 12.5))),
                TextButton(onPressed: _loadRealData, child: const Text('Réessayer')),
              ],
            ),
          ),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _loadRealData,
                  child: _subTabIndex == 0 ? _buildEmployesView() : _buildAuditView(),
                ),
        ),
      ],
    );
  }

  // ===========================================================================
  // SOUS-ONGLET 1 : MON ÉQUIPE
  // ===========================================================================
  Widget _buildEmployesView() {
    final actifs = _employes.where((e) => e.actif).toList();
    final chefs = actifs.where((e) => e.role == 'CHEF_ELEVAGE').length;
    final agents = actifs.where((e) => e.role == 'AGENT_TERRAIN').length;
    final commerciaux = actifs.where((e) => e.role == 'COMMERCIAL').length;

    final q = _searchQuery.trim().toLowerCase();
    final filtered = _employes.where((e) {
      if (_empFilter == 'Actifs' && !e.actif) return false;
      if (_empFilter == 'Désactivés' && e.actif) return false;
      if (q.isNotEmpty) {
        final full = '${e.prenom} ${e.nom} ${e.telephone} ${_roleLabel(e.role)}'.toLowerCase();
        if (!full.contains(q)) return false;
      }
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        // Carte Héro Équipe (sans Clip.antiAlias + BoxShadow combinés pour 0 lag GPU)
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF14532D), AppTheme.primaryGreen, Color(0xFF2E7D32)],
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryGreen.withValues(alpha: 0.22),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.groups_rounded, color: Colors.white, size: 26),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Équipe de la ferme',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${actifs.length} membre(s) actif(s)',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _HeroRoleCount(label: 'Chef', count: '$chefs')),
                  const SizedBox(width: 8),
                  Expanded(child: _HeroRoleCount(label: 'Agents', count: '$agents')),
                  const SizedBox(width: 8),
                  Expanded(child: _HeroRoleCount(label: 'Vente', count: '$commerciaux')),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppTheme.primaryGreen,
                    elevation: 0,
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _openCreateEmployeSheet,
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 20),
                  label: const Text(
                    'Ajouter un employé',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Barre de recherche élégante
        TextField(
          controller: _searchCtrl,
          onChanged: (v) => setState(() => _searchQuery = v),
          decoration: InputDecoration(
            hintText: 'Rechercher un employé, rôle ou numéro...',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() => _searchQuery = '');
                    },
                  )
                : null,
          ),
        ),

        const SizedBox(height: 10),

        // Filtres Actifs / Tous / Désactivés
        Row(
          children: ['Actifs', 'Tous', 'Désactivés'].map((label) {
            final sel = _empFilter == label;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(label),
                selected: sel,
                selectedColor: AppTheme.primaryGreen,
                checkmarkColor: Colors.white,
                backgroundColor: Colors.white,
                labelStyle: TextStyle(
                  color: sel ? Colors.white : Colors.grey.shade800,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
                onSelected: (_) => setState(() => _empFilter = label),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: 12),

        if (filtered.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(Icons.person_search_rounded, size: 40, color: Colors.grey.shade400),
                  const SizedBox(height: 8),
                  const Text('Aucun employé trouvé', style: TextStyle(fontWeight: FontWeight.w800)),
                ],
              ),
            ),
          )
        else
          for (final emp in filtered) _buildEmployeCard(emp),
      ],
    );
  }

  Widget _buildEmployeCard(_MockEmploye emp) {
    final roleColor = _roleColor(emp.role);
    final roleIcon = _roleIcon(emp.role);
    final rawInitials =
        '${emp.prenom.isNotEmpty ? emp.prenom[0] : ''}${emp.nom.isNotEmpty ? emp.nom[0] : ''}'
            .toUpperCase();
    final initials = rawInitials.isEmpty ? '?' : rawInitials;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: emp.actif ? Colors.white : const Color(0xFFF8F9F8),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: emp.actif ? roleColor.withValues(alpha: 0.24) : Colors.grey.shade300,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Avatar dégradé + pastille en ligne / inactif
              Stack(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: emp.actif
                            ? [roleColor.withValues(alpha: 0.85), roleColor]
                            : [Colors.grey.shade400, Colors.grey.shade500],
                      ),
                      borderRadius: BorderRadius.circular(16),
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
                  Positioned(
                    right: -1,
                    bottom: -1,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: emp.actif ? const Color(0xFF22C55E) : Colors.grey,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2.2),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${emp.prenom} ${emp.nom}',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: emp.actif ? Colors.black87 : Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: (emp.actif ? roleColor : Colors.grey).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(roleIcon, size: 13, color: emp.actif ? roleColor : Colors.grey),
                          const SizedBox(width: 4),
                          Text(
                            _roleLabel(emp.role),
                            style: TextStyle(
                              color: emp.actif ? roleColor : Colors.grey.shade700,
                              fontWeight: FontWeight.w800,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Encadré infos de contact & activité
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F9F6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(Icons.phone_outlined, size: 15, color: Colors.grey.shade700),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        emp.telephone,
                        style: const TextStyle(fontSize: 12.8, fontWeight: FontWeight.w600),
                      ),
                    ),
                    Icon(Icons.access_time_rounded, size: 14, color: Colors.grey.shade600),
                    const SizedBox(width: 4),
                    Text(
                      emp.lastLogin,
                      style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.mail_outline_rounded, size: 15, color: Colors.grey.shade600),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        emp.email,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Actions douces en pilules
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    backgroundColor: AppTheme.surfaceTint,
                    foregroundColor: AppTheme.primaryGreen,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => _openEditEmployeSheet(emp),
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  label: const Text('Modifier', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    backgroundColor: (emp.actif ? AppTheme.dangerRed : AppTheme.primaryGreen)
                        .withValues(alpha: 0.12),
                    foregroundColor: emp.actif ? AppTheme.dangerRed : AppTheme.primaryGreen,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => _confirmToggleEmploye(emp),
                  icon: Icon(
                    emp.actif ? Icons.person_off_outlined : Icons.person_add_outlined,
                    size: 17,
                  ),
                  label: Text(
                    emp.actif ? 'Désactiver' : 'Réactiver',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // SOUS-ONGLET 2 : HISTORIQUE DES ACTIONS IMPORTANTES
  // ===========================================================================
  Widget _buildAuditView() {
    final shown = _auditFilter == 'Tout'
        ? _audits
        : _audits.where((a) => a.categorie == _auditFilter).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1E3A5F), Color(0xFF2B547E)],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            children: [
              Icon(Icons.verified_user_rounded, color: Colors.white, size: 28),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Historique sécurisé',
                      style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Toutes les modifications sensibles (prix, stock, annulations, équipe) sont gardées ici.',
                      style: TextStyle(color: Colors.white70, fontSize: 12.2),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['Tout', 'Stocks & Prix', 'Ventes', 'Équipe'].map((cat) {
              final sel = _auditFilter == cat;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(cat),
                  selected: sel,
                  selectedColor: AppTheme.primaryGreen,
                  checkmarkColor: Colors.white,
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                    color: sel ? Colors.white : Colors.grey.shade800,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                  onSelected: (_) => setState(() => _auditFilter = cat),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),

        for (final a in shown)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE4ECE4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: a.color.withValues(alpha: 0.13),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(a.icon, color: a.color, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a.titre,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                          ),
                          Text(
                            '${a.auteur} • ${a.date}',
                            style: TextStyle(fontSize: 11.8, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6F9F6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Avant : ${a.ancienneValeur}',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Après : ${a.nouvelleValeur}',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: a.color),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // ===========================================================================
  // MODALES CRÉATION / MODIFICATION / DÉSACTIVATION EMPLOYÉ
  // ===========================================================================
  void _openCreateEmployeSheet() {
    final prenomCtrl = TextEditingController();
    final nomCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final telCtrl = TextEditingController();
    final passCtrl = TextEditingController(text: 'Ferme@2026!');
    String role = 'AGENT_TERRAIN';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.viewInsetsOf(ctx).bottom + 22),
        child: StatefulBuilder(
          builder: (ctx, setModalState) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text('Ajouter un employé', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: prenomCtrl,
                        decoration: const InputDecoration(labelText: 'Prénom'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: nomCtrl,
                        decoration: const InputDecoration(labelText: 'Nom'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: role,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Poste dans la ferme',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'CHEF_ELEVAGE', child: Text('Chef d\'Élevage')),
                    DropdownMenuItem(value: 'AGENT_TERRAIN', child: Text('Agent de Terrain')),
                    DropdownMenuItem(value: 'COMMERCIAL', child: Text('Commercial')),
                  ],
                  onChanged: (v) => setModalState(() => role = v ?? role),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: telCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Téléphone',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Adresse email de connexion',
                    prefixIcon: Icon(Icons.mail_outline_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Mot de passe provisoire',
                    helperText: 'Min. 10 car. : majuscule, minuscule, chiffre et caractère spécial',
                    prefixIcon: Icon(Icons.lock_outline_rounded),
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: () async {
                    final prenom = prenomCtrl.text.trim();
                    final nom = nomCtrl.text.trim();
                    if (prenom.isEmpty || nom.isEmpty) return;
                    final email = emailCtrl.text.trim().isEmpty
                        ? '${prenom.toLowerCase()}@fermesoleil.com'
                        : emailCtrl.text.trim();

                    final authVm = context.read<AuthViewModel>();
                    if (authVm.isPreviewMode) {
                      setState(() {
                        _employes.insert(
                          0,
                          _MockEmploye(
                            id: _employes.length + 10,
                            nom: nom,
                            prenom: prenom,
                            email: email,
                            telephone: telCtrl.text.trim().isEmpty ? 'Non renseigné' : telCtrl.text.trim(),
                            role: role,
                            actif: true,
                            lastLogin: 'Jamais connecté',
                          ),
                        );
                        _audits.insert(
                          0,
                          _MockAuditEntry(
                            titre: 'Nouvel employé ajouté',
                            categorie: 'Équipe',
                            auteur: 'Vous (Propriétaire)',
                            date: 'À l\'instant',
                            ancienneValeur: '—',
                            nouvelleValeur: '$prenom $nom (${_roleLabel(role)})',
                            color: AppTheme.primaryGreen,
                            icon: Icons.person_add_alt_1_rounded,
                          ),
                        );
                      });
                      Navigator.pop(ctx);
                    } else {
                      final fermeId = authVm.activeFerme?.id;
                      if (fermeId == null) return;
                      try {
                        await context.read<EmployeRepository>().createEmploye(
                              fermeId,
                              nom: nom,
                              prenom: prenom,
                              email: email,
                              telephone: telCtrl.text.trim(),
                              motDePasse: passCtrl.text,
                              role: role,
                            );
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        _loadRealData();
                      } on ApiFailure catch (e) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(e.message),
                            backgroundColor: AppTheme.dangerRed,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                        return;
                      }
                    }
                    if (!mounted) return;
                    showSuccessPopup(
                      context,
                      title: 'Employé ajouté !',
                      subtitle: '$prenom $nom',
                      highlight: _roleLabel(role),
                      details: 'Compte créé avec accès isolé à cette ferme.',
                      icon: Icons.person_add_alt_1_rounded,
                    );
                  },
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Créer le compte'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openEditEmployeSheet(_MockEmploye emp) {
    final prenomCtrl = TextEditingController(text: emp.prenom);
    final nomCtrl = TextEditingController(text: emp.nom);
    final telCtrl = TextEditingController(text: emp.telephone);
    String role = emp.role;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.viewInsetsOf(ctx).bottom + 22),
        child: StatefulBuilder(
          builder: (ctx, setModalState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text('Modifier • ${emp.prenom} ${emp.nom}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: TextField(controller: prenomCtrl, decoration: const InputDecoration(labelText: 'Prénom'))),
                  const SizedBox(width: 10),
                  Expanded(child: TextField(controller: nomCtrl, decoration: const InputDecoration(labelText: 'Nom'))),
                ],
              ),
              const SizedBox(height: 12),
              TextField(controller: telCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Téléphone')),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: role,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Poste'),
                items: const [
                  DropdownMenuItem(value: 'CHEF_ELEVAGE', child: Text('Chef d\'Élevage')),
                  DropdownMenuItem(value: 'AGENT_TERRAIN', child: Text('Agent de Terrain')),
                  DropdownMenuItem(value: 'COMMERCIAL', child: Text('Commercial')),
                ],
                onChanged: (v) => setModalState(() => role = v ?? role),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () async {
                  final prenom = prenomCtrl.text.trim();
                  final nom = nomCtrl.text.trim();
                  if (prenom.isEmpty || nom.isEmpty) return;

                  final authVm = context.read<AuthViewModel>();
                  if (authVm.isPreviewMode) {
                    final oldRole = _roleLabel(emp.role);
                    setState(() {
                      emp.prenom = prenom;
                      emp.nom = nom;
                      emp.telephone = telCtrl.text.trim();
                      emp.role = role;
                      _audits.insert(
                        0,
                        _MockAuditEntry(
                          titre: 'Fiche employé modifiée',
                          categorie: 'Équipe',
                          auteur: 'Vous (Propriétaire)',
                          date: 'À l\'instant',
                          ancienneValeur: '$prenom $nom ($oldRole)',
                          nouvelleValeur: '$prenom $nom (${_roleLabel(role)})',
                          color: AppTheme.infoBlue,
                          icon: Icons.edit_rounded,
                        ),
                      );
                    });
                    Navigator.pop(ctx);
                  } else {
                    final fermeId = authVm.activeFerme?.id;
                    if (fermeId == null) return;
                    try {
                      await context.read<EmployeRepository>().updateEmploye(
                            fermeId,
                            emp.id,
                            nom: nom,
                            prenom: prenom,
                            telephone: telCtrl.text.trim(),
                            role: role,
                          );
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      _loadRealData();
                    } on ApiFailure catch (e) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(e.message), backgroundColor: AppTheme.dangerRed),
                      );
                      return;
                    }
                  }
                  if (!mounted) return;
                  showSuccessPopup(
                    context,
                    title: 'Fiche mise à jour !',
                    subtitle: '$prenom $nom',
                    highlight: _roleLabel(role),
                    icon: Icons.edit_rounded,
                    color: AppTheme.infoBlue,
                  );
                },
                child: const Text('Enregistrer'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmToggleEmploye(_MockEmploye emp) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(emp.actif ? 'Désactiver ${emp.prenom} ?' : 'Réactiver ${emp.prenom} ?'),
        content: Text(
          emp.actif
              ? '${emp.prenom} ${emp.nom} ne pourra plus se connecter à l\'application de la ferme.'
              : '${emp.prenom} ${emp.nom} retrouvera son accès à l\'application.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: emp.actif ? AppTheme.dangerRed : AppTheme.primaryGreen,
            ),
            onPressed: () async {
              final nextActif = !emp.actif;
              final authVm = context.read<AuthViewModel>();
              Navigator.pop(ctx);

              if (authVm.isPreviewMode) {
                setState(() {
                  emp.actif = nextActif;
                  _audits.insert(
                    0,
                    _MockAuditEntry(
                      titre: nextActif ? 'Compte employé réactivé' : 'Compte employé désactivé',
                      categorie: 'Équipe',
                      auteur: 'Vous (Propriétaire)',
                      date: 'À l\'instant',
                      ancienneValeur: nextActif ? 'Désactivé' : 'Actif',
                      nouvelleValeur: '${emp.prenom} ${emp.nom} • ${nextActif ? "Actif" : "Accès coupé"}',
                      color: nextActif ? AppTheme.primaryGreen : AppTheme.dangerRed,
                      icon: nextActif ? Icons.person_add_rounded : Icons.person_off_rounded,
                    ),
                  );
                });
              } else {
                final fermeId = authVm.activeFerme?.id;
                if (fermeId == null) return;
                try {
                  await context.read<EmployeRepository>().updateStatutEmploye(
                        fermeId,
                        emp.id,
                        actif: nextActif,
                      );
                  _loadRealData();
                } on ApiFailure catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.message), backgroundColor: AppTheme.dangerRed),
                  );
                  return;
                }
              }
              if (!mounted) return;
              showSuccessPopup(
                context,
                title: nextActif ? 'Compte réactivé !' : 'Compte désactivé',
                subtitle: '${emp.prenom} ${emp.nom}',
                highlight: nextActif ? 'Accès rétabli ✓' : 'Accès coupé immédiatement',
                icon: nextActif ? Icons.person_add_rounded : Icons.person_off_rounded,
                color: nextActif ? AppTheme.primaryGreen : AppTheme.dangerRed,
              );
            },
            child: Text(emp.actif ? 'Désactiver' : 'Réactiver'),
          ),
        ],
      ),
    );
  }

  String _roleLabel(String role) {
    return switch (role) {
      'CHEF_ELEVAGE' => 'Chef d\'Élevage',
      'AGENT_TERRAIN' => 'Agent Terrain',
      'COMMERCIAL' => 'Commercial',
      _ => role,
    };
  }

  Color _roleColor(String role) {
    return switch (role) {
      'CHEF_ELEVAGE' => AppTheme.primaryGreen,
      'AGENT_TERRAIN' => AppTheme.infoBlue,
      'COMMERCIAL' => AppTheme.purpleCommercial,
      _ => Colors.grey,
    };
  }

  IconData _roleIcon(String role) {
    return switch (role) {
      'CHEF_ELEVAGE' => Icons.verified_rounded,
      'AGENT_TERRAIN' => Icons.egg_outlined,
      'COMMERCIAL' => Icons.point_of_sale_rounded,
      _ => Icons.person_outline_rounded,
    };
  }
}

class _TopPillTab extends StatelessWidget {
  const _TopPillTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primaryGreen : AppTheme.surfaceTint,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: selected ? Colors.white : AppTheme.primaryGreen),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: selected ? Colors.white : AppTheme.primaryGreen,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroRoleCount extends StatelessWidget {
  const _HeroRoleCount({required this.label, required this.count});

  final String label;
  final String count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            count,
            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
          ),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
        ],
      ),
    );
  }
}

class _MockEmploye {
  _MockEmploye({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.email,
    required this.telephone,
    required this.role,
    required this.actif,
    required this.lastLogin,
  });

  final int id;
  String nom;
  String prenom;
  final String email;
  String telephone;
  String role;
  bool actif;
  final String lastLogin;
}

class _MockAuditEntry {
  const _MockAuditEntry({
    required this.titre,
    required this.categorie,
    required this.auteur,
    required this.date,
    required this.ancienneValeur,
    required this.nouvelleValeur,
    required this.color,
    required this.icon,
  });

  final String titre;
  final String categorie;
  final String auteur;
  final String date;
  final String ancienneValeur;
  final String nouvelleValeur;
  final Color color;
  final IconData icon;
}
