import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';

/// Page 5 (dernière page) du Propriétaire : Gestion des Employés & Journal d'Audit.
/// Version UI-First interactive avec données de démonstration réalistes.
class OwnerEquipeTab extends StatefulWidget {
  const OwnerEquipeTab({super.key});

  @override
  State<OwnerEquipeTab> createState() => _OwnerEquipeTabState();
}

class _OwnerEquipeTabState extends State<OwnerEquipeTab> {
  int _subTabIndex = 0; // 0: Employés, 1: Journal d'Audit
  String _empFilter = 'Actifs';
  String _auditFilter = 'Tout';

  final List<_MockEmploye> _employes = [
    _MockEmploye(
      nom: 'Traoré',
      prenom: 'Moussa',
      email: 'moussa.chef@fermesoleil.com',
      telephone: '+225 07 00 11 22 33',
      role: 'CHEF_ELEVAGE',
      actif: true,
      lastLogin: 'Aujourd\'hui à 08:14',
    ),
    _MockEmploye(
      nom: 'Diallo',
      prenom: 'Awa',
      email: 'awa.terrain@fermesoleil.com',
      telephone: '+225 05 12 34 56 78',
      role: 'AGENT_TERRAIN',
      actif: true,
      lastLogin: 'Aujourd\'hui à 07:45',
    ),
    _MockEmploye(
      nom: 'Yao',
      prenom: 'Konan',
      email: 'konan.terrain@fermesoleil.com',
      telephone: '+225 01 98 76 54 32',
      role: 'AGENT_TERRAIN',
      actif: true,
      lastLogin: 'Hier à 17:20',
    ),
    _MockEmploye(
      nom: 'Bamba',
      prenom: 'Fatou',
      email: 'fatou.vente@fermesoleil.com',
      telephone: '+225 07 55 66 77 88',
      role: 'COMMERCIAL',
      actif: true,
      lastLogin: 'Aujourd\'hui à 10:05',
    ),
    _MockEmploye(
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
      action: 'PRIX_OEUFS_MODIFIE',
      categorie: 'Stocks & Prix',
      auteur: 'Jean Kouassi (Propriétaire)',
      date: '23/12/2026 • 11:20',
      ancienneValeur: 'COMMERCIALISABLE : alvéole = 2 400 F',
      nouvelleValeur: 'COMMERCIALISABLE : alvéole = 2 500 F',
      color: AppTheme.primaryGreen,
      icon: Icons.sell_rounded,
    ),
    _MockAuditEntry(
      action: 'STOCK_ALIMENT_AJUSTE',
      categorie: 'Stocks & Prix',
      auteur: 'Moussa Traoré (Chef d\'Élevage)',
      date: '22/12/2026 • 16:05',
      ancienneValeur: 'Pondeuse Phase 1 = 265 kg',
      nouvelleValeur: 'Pondeuse Phase 1 = 240 kg (sacs humidifiés)',
      color: AppTheme.accentAmber,
      icon: Icons.tune_rounded,
    ),
    _MockAuditEntry(
      action: 'VENTE_ANNULEE',
      categorie: 'Ventes',
      auteur: 'Fatou Bamba (Commercial)',
      date: '21/12/2026 • 14:32',
      ancienneValeur: 'FAC-20261221-C012 • Net = 50 000 F',
      nouvelleValeur: 'ANNULEE (erreur quantité client — stock restauré)',
      color: AppTheme.dangerRed,
      icon: Icons.cancel_outlined,
    ),
    _MockAuditEntry(
      action: 'EMPLOYE_DEACTIVATED',
      categorie: 'Équipe & Lots',
      auteur: 'Jean Kouassi (Propriétaire)',
      date: '15/11/2026 • 09:10',
      ancienneValeur: 'ibrahim.ancien@fermesoleil.com (actif=true)',
      nouvelleValeur: 'actif=false (départ — sessions révoquées)',
      color: AppTheme.infoBlue,
      icon: Icons.person_off_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('Employés'), icon: Icon(Icons.groups_rounded, size: 18)),
                  ButtonSegment(value: 1, label: Text('Journal d\'Audit'), icon: Icon(Icons.shield_outlined, size: 18)),
                ],
                selected: {_subTabIndex},
                onSelectionChanged: (s) => setState(() => _subTabIndex = s.first),
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.resolveWith((states) {
                    return states.contains(WidgetState.selected)
                        ? const Color(0xFFE3F2FD)
                        : Colors.white;
                  }),
                  foregroundColor: WidgetStateProperty.resolveWith((states) {
                    return states.contains(WidgetState.selected)
                        ? AppTheme.infoBlue
                        : Colors.grey.shade700;
                  }),
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: _subTabIndex == 0 ? _buildEmployesView() : _buildAuditView(),
            ),
          ],
        ),
        if (_subTabIndex == 0)
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton.extended(
              backgroundColor: AppTheme.infoBlue,
              foregroundColor: Colors.white,
              onPressed: _openCreateEmployeSheet,
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('Nouvel employé', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
      ],
    );
  }

  // ===========================================================================
  // SOUS-ONGLET 1 : EMPLOYES DE LA FERME
  // ===========================================================================
  Widget _buildEmployesView() {
    final actifs = _employes.where((e) => e.actif).toList();
    final filtered = switch (_empFilter) {
      'Actifs' => actifs,
      'Désactivés' => _employes.where((e) => !e.actif).toList(),
      _ => _employes,
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
      children: [
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: const Color(0xFFE3F2FD),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.infoBlue.withValues(alpha: 0.28)),
          ),
          child: Row(
            children: [
              const Icon(Icons.groups_rounded, color: AppTheme.infoBlue, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${actifs.length} employé(s) actif(s)',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.infoBlue,
                      ),
                    ),
                    Text(
                      '${_employes.length - actifs.length} compte(s) désactivé(s) • Accès isolé à cette ferme',
                      style: TextStyle(fontSize: 12.5, color: Colors.grey.shade800),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        Row(
          children: ['Actifs', 'Tous', 'Désactivés'].map((label) {
            final sel = _empFilter == label;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(label),
                selected: sel,
                selectedColor: AppTheme.infoBlue,
                labelStyle: TextStyle(
                  color: sel ? Colors.white : Colors.grey.shade800,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                ),
                onSelected: (_) => setState(() => _empFilter = label),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),

        for (final emp in filtered) _buildEmployeCard(emp),
      ],
    );
  }

  Widget _buildEmployeCard(_MockEmploye emp) {
    final roleColor = _roleColor(emp.role);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: emp.actif ? Colors.white : Colors.grey.shade50,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: roleColor.withValues(alpha: emp.actif ? 0.14 : 0.07),
                  child: Text(
                    '${emp.prenom[0]}${emp.nom[0]}'.toUpperCase(),
                    style: TextStyle(
                      color: emp.actif ? roleColor : Colors.grey,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${emp.prenom} ${emp.nom}',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                          color: emp.actif ? Colors.black87 : Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(emp.email, style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: roleColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _roleLabel(emp.role),
                    style: TextStyle(color: roleColor, fontWeight: FontWeight.w800, fontSize: 11),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(emp.telephone, style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700)),
                Text(
                  'Connexion : ${emp.lastLogin}',
                  style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: () => _openEditEmployeSheet(emp),
                    icon: const Icon(Icons.edit_outlined, size: 17),
                    label: const Text('Modifier', style: TextStyle(fontSize: 13)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      foregroundColor: emp.actif ? AppTheme.dangerRed : AppTheme.primaryGreen,
                      side: BorderSide(
                        color: emp.actif ? AppTheme.dangerRed : AppTheme.primaryGreen,
                        width: 1.3,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: () => _confirmToggleEmploye(emp),
                    icon: Icon(
                      emp.actif ? Icons.person_off_outlined : Icons.person_add_outlined,
                      size: 17,
                    ),
                    label: Text(emp.actif ? 'Désactiver' : 'Réactiver', style: const TextStyle(fontSize: 13)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // SOUS-ONGLET 2 : JOURNAL D'AUDIT
  // ===========================================================================
  Widget _buildAuditView() {
    final shown = _auditFilter == 'Tout'
        ? _audits
        : _audits.where((a) => a.categorie == _auditFilter).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFECEFF1),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const Icon(Icons.verified_user_rounded, color: Color(0xFF37474F), size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Journal immuable des actions sensibles (prix, ajustements de stock, annulations de ventes, gestion d\'équipe).',
                  style: TextStyle(fontSize: 12.5, color: Colors.grey.shade800),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['Tout', 'Stocks & Prix', 'Ventes', 'Équipe & Lots'].map((cat) {
              final sel = _auditFilter == cat;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(cat),
                  selected: sel,
                  selectedColor: const Color(0xFF37474F),
                  labelStyle: TextStyle(
                    color: sel ? Colors.white : Colors.grey.shade800,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                  onSelected: (_) => setState(() => _auditFilter = cat),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 10),

        for (final a in shown)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: a.color.withValues(alpha: 0.14),
                        child: Icon(a.icon, color: a.color, size: 19),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(a.action, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: a.color)),
                            Text('${a.auteur} • ${a.date}', style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (a.ancienneValeur != null)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEBEE),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Avant : ${a.ancienneValeur}',
                        style: const TextStyle(fontSize: 12, color: AppTheme.dangerRed, fontWeight: FontWeight.w600),
                      ),
                    ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceTint,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Après : ${a.nouvelleValeur}',
                      style: const TextStyle(fontSize: 12, color: AppTheme.primaryGreen, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // ===========================================================================
  // MODALES GESTION EMPLOYES
  // ===========================================================================
  void _openCreateEmployeSheet() {
    final nomCtrl = TextEditingController();
    final prenomCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final telCtrl = TextEditingController();
    final mdpCtrl = TextEditingController();
    String role = 'AGENT_TERRAIN';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.viewInsetsOf(ctx).bottom + 20),
        child: StatefulBuilder(
          builder: (ctx, setModalState) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Créer un compte employé', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: TextField(controller: prenomCtrl, decoration: const InputDecoration(labelText: 'Prénom'))),
                    const SizedBox(width: 10),
                    Expanded(child: TextField(controller: nomCtrl, decoration: const InputDecoration(labelText: 'Nom'))),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(controller: emailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email')),
                const SizedBox(height: 12),
                TextField(controller: telCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Téléphone')),
                const SizedBox(height: 12),
                TextField(
                  controller: mdpCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Mot de passe initial',
                    helperText: 'Min. 10 car., 1 majuscule, 1 chiffre, 1 caractère spécial',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: role,
                  decoration: const InputDecoration(labelText: 'Rôle dans la ferme'),
                  items: const [
                    DropdownMenuItem(value: 'CHEF_ELEVAGE', child: Text('Chef d\'Élevage')),
                    DropdownMenuItem(value: 'AGENT_TERRAIN', child: Text('Agent Terrain (Ouvrier)')),
                    DropdownMenuItem(value: 'COMMERCIAL', child: Text('Commercial (Vendeur)')),
                  ],
                  onChanged: (v) => setModalState(() => role = v ?? role),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.infoBlue),
                  onPressed: () {
                    if (nomCtrl.text.trim().isEmpty || emailCtrl.text.trim().isEmpty) return;
                    final newEmp = _MockEmploye(
                      nom: nomCtrl.text.trim(),
                      prenom: prenomCtrl.text.trim().isEmpty ? 'Employé' : prenomCtrl.text.trim(),
                      email: emailCtrl.text.trim().toLowerCase(),
                      telephone: telCtrl.text.trim().isEmpty ? 'Non renseigné' : telCtrl.text.trim(),
                      role: role,
                      actif: true,
                      lastLogin: 'Jamais connecté',
                    );
                    setState(() {
                      _employes.insert(0, newEmp);
                      _audits.insert(
                        0,
                        _MockAuditEntry(
                          action: 'EMPLOYE_CREATED',
                          categorie: 'Équipe & Lots',
                          auteur: 'Jean Kouassi (Propriétaire)',
                          date: 'À l\'instant',
                          ancienneValeur: null,
                          nouvelleValeur: '${newEmp.email} (${_roleLabel(newEmp.role)})',
                          color: AppTheme.primaryGreen,
                          icon: Icons.person_add_alt_1_rounded,
                        ),
                      );
                    });
                    Navigator.pop(ctx);
                  },
                  child: const Text('Créer le compte employé'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openEditEmployeSheet(_MockEmploye emp) {
    final nomCtrl = TextEditingController(text: emp.nom);
    final prenomCtrl = TextEditingController(text: emp.prenom);
    final telCtrl = TextEditingController(text: emp.telephone);
    String role = emp.role;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.viewInsetsOf(ctx).bottom + 20),
        child: StatefulBuilder(
          builder: (ctx, setModalState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Modifier • ${emp.prenom} ${emp.nom}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: TextField(controller: prenomCtrl, decoration: const InputDecoration(labelText: 'Prénom'))),
                  const SizedBox(width: 10),
                  Expanded(child: TextField(controller: nomCtrl, decoration: const InputDecoration(labelText: 'Nom'))),
                ],
              ),
              const SizedBox(height: 12),
              TextField(controller: telCtrl, decoration: const InputDecoration(labelText: 'Téléphone')),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: role,
                decoration: const InputDecoration(labelText: 'Rôle'),
                items: const [
                  DropdownMenuItem(value: 'CHEF_ELEVAGE', child: Text('Chef d\'Élevage')),
                  DropdownMenuItem(value: 'AGENT_TERRAIN', child: Text('Agent Terrain')),
                  DropdownMenuItem(value: 'COMMERCIAL', child: Text('Commercial')),
                ],
                onChanged: (v) => setModalState(() => role = v ?? role),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    emp.prenom = prenomCtrl.text.trim();
                    emp.nom = nomCtrl.text.trim();
                    emp.telephone = telCtrl.text.trim();
                    emp.role = role;
                  });
                  Navigator.pop(ctx);
                },
                child: const Text('Enregistrer les modifications'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmToggleEmploye(_MockEmploye emp) {
    final willDisable = emp.actif;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(willDisable ? 'Désactiver ${emp.prenom} ?' : 'Réactiver ${emp.prenom} ?'),
        content: Text(
          willDisable
              ? 'Ses sessions actives (JWT & Refresh Token) seront immédiatement révoquées et l\'action sera inscrite dans le journal d\'audit.'
              : 'L\'employé pourra à nouveau se connecter sur cette ferme.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: willDisable ? AppTheme.dangerRed : AppTheme.primaryGreen,
            ),
            onPressed: () {
              setState(() {
                emp.actif = !willDisable;
                _audits.insert(
                  0,
                  _MockAuditEntry(
                    action: willDisable ? 'EMPLOYE_DEACTIVATED' : 'EMPLOYE_ACTIVATED',
                    categorie: 'Équipe & Lots',
                    auteur: 'Jean Kouassi (Propriétaire)',
                    date: 'À l\'instant',
                    ancienneValeur: '${emp.email} (actif=$willDisable)',
                    nouvelleValeur: 'actif=${emp.actif}',
                    color: willDisable ? AppTheme.dangerRed : AppTheme.primaryGreen,
                    icon: willDisable ? Icons.person_off_rounded : Icons.person_add_rounded,
                  ),
                );
              });
              Navigator.pop(ctx);
            },
            child: Text(willDisable ? 'Désactiver' : 'Réactiver'),
          ),
        ],
      ),
    );
  }

  Color _roleColor(String role) {
    return switch (role) {
      'CHEF_ELEVAGE' => AppTheme.infoBlue,
      'AGENT_TERRAIN' => AppTheme.accentAmber,
      'COMMERCIAL' => AppTheme.purpleCommercial,
      _ => AppTheme.primaryGreen,
    };
  }

  String _roleLabel(String role) {
    return switch (role) {
      'CHEF_ELEVAGE' => 'Chef d\'Élevage',
      'AGENT_TERRAIN' => 'Agent Terrain',
      'COMMERCIAL' => 'Commercial',
      _ => role,
    };
  }
}

class _MockEmploye {
  _MockEmploye({
    required this.nom,
    required this.prenom,
    required this.email,
    required this.telephone,
    required this.role,
    required this.actif,
    required this.lastLogin,
  });

  String nom;
  String prenom;
  final String email;
  String telephone;
  String role;
  bool actif;
  final String lastLogin;
}

class _MockAuditEntry {
  _MockAuditEntry({
    required this.action,
    required this.categorie,
    required this.auteur,
    required this.date,
    required this.ancienneValeur,
    required this.nouvelleValeur,
    required this.color,
    required this.icon,
  });

  final String action;
  final String categorie;
  final String auteur;
  final String date;
  final String? ancienneValeur;
  final String nouvelleValeur;
  final Color color;
  final IconData icon;
}
