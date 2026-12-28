import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/success_popup.dart';
import '../../../../data/repositories/vente_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../../domain/models/sante_stocks_models.dart';
import '../../../../domain/models/vente_charge_models.dart';
import '../../auth/view_models/auth_view_model.dart';

/// Page 2 du Commercial : Portefeuille Clients (Grossistes, Revendeurs & Particuliers).
/// Permet la recherche, le filtrage par catégorie ou statut débiteur, l'ajout,
/// la modification, l'archivage et la consultation de la fiche client.
class CommercialClientsTab extends StatefulWidget {
  const CommercialClientsTab({
    super.key,
    required this.onGoToVentes,
    required this.onGoToCreances,
  });

  final VoidCallback onGoToVentes;
  final VoidCallback onGoToCreances;

  @override
  State<CommercialClientsTab> createState() => _CommercialClientsTabState();
}

class _CommercialClientsTabState extends State<CommercialClientsTab> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String _categoryFilter = 'Tous'; // Tous | Grossistes | Revendeurs | Particuliers | Débiteurs | Archivés
  bool _isLoading = false;
  bool _hasLoadedOnce = false;
  String? _error;

  final List<_ClientModel> _clients = [
    _ClientModel(
      id: 'CLI-01',
      rawId: 1,
      nom: 'Supermarché Étoile',
      categorie: 'GROSSISTE',
      telephone: '+226 70 12 45 89',
      adresse: 'Avenue Kwamé Nkrumah, Ouagadougou',
      plafondCredit: 500000,
      soldeDu: 0,
      totalAchats: 2450000,
      nbCommandes: 18,
      derniereCommande: 'Aujourd\'hui • 14:20',
      actif: true,
    ),
    _ClientModel(
      id: 'CLI-02',
      rawId: 2,
      nom: 'Dépôt Kaboré',
      categorie: 'GROSSISTE',
      telephone: '+226 78 44 10 23',
      adresse: 'Marché Sankaryaré, Secteur 4',
      plafondCredit: 300000,
      soldeDu: 170000,
      totalAchats: 1820000,
      nbCommandes: 14,
      derniereCommande: 'Hier • 16:30',
      actif: true,
    ),
    _ClientModel(
      id: 'CLI-03',
      rawId: 3,
      nom: 'Boulangerie Le Soleil',
      categorie: 'REVENDEUR',
      telephone: '+226 76 31 88 04',
      adresse: 'Patte d\'Oie, Rue 15.22',
      plafondCredit: 150000,
      soldeDu: 28000,
      totalAchats: 940000,
      nbCommandes: 11,
      derniereCommande: 'Aujourd\'hui • 10:45',
      actif: true,
    ),
    _ClientModel(
      id: 'CLI-04',
      rawId: 4,
      nom: 'Mme Ouédraogo',
      categorie: 'REVENDEUR',
      telephone: '+226 71 05 92 60',
      adresse: 'Ouaga 2000, Zone B',
      plafondCredit: 100000,
      soldeDu: 45000,
      totalAchats: 510000,
      nbCommandes: 8,
      derniereCommande: '22/12 • 09:15',
      actif: true,
    ),
    _ClientModel(
      id: 'CLI-05',
      rawId: 5,
      nom: 'Client Comptoir',
      categorie: 'PARTICULIER',
      telephone: 'Vente directe ferme',
      adresse: 'Guichet de la ferme',
      plafondCredit: 0,
      soldeDu: 0,
      totalAchats: 315000,
      nbCommandes: 27,
      derniereCommande: 'Hier • 11:15',
      actif: true,
    ),
    _ClientModel(
      id: 'CLI-06',
      rawId: 6,
      nom: 'Alimentation Savane',
      categorie: 'REVENDEUR',
      telephone: '+226 70 88 00 12',
      adresse: 'Gounghin Nord',
      plafondCredit: 100000,
      soldeDu: 0,
      totalAchats: 190000,
      nbCommandes: 3,
      derniereCommande: '10/10/2026',
      actif: false,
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
      final repo = context.read<VenteRepository>();
      final results = await Future.wait<dynamic>([
        repo.listClients(fermeId, inclureArchives: true),
        repo.listVentes(fermeId).catchError((_) => <VenteModel>[]),
      ]);

      final clients = results[0] as List<ClientModel>;
      final ventes = results[1] as List<VenteModel>;

      final totalByClient = <int, int>{};
      final countByClient = <int, int>{};
      final lastDateByClient = <int, String>{};
      for (final v in ventes) {
        if (v.statut == 'ANNULEE') continue;
        totalByClient[v.clientId] = (totalByClient[v.clientId] ?? 0) + v.montantNet.round();
        countByClient[v.clientId] = (countByClient[v.clientId] ?? 0) + 1;
        lastDateByClient.putIfAbsent(v.clientId, () => formatInstantShortFr(v.dateVente));
      }

      if (!mounted) return;
      setState(() {
        _clients
          ..clear()
          ..addAll(
            clients.map(
              (c) => _ClientModel(
                id: 'CLI-${c.id}',
                rawId: c.id,
                nom: c.nom,
                categorie: c.typeClient,
                telephone: (c.telephone != null && c.telephone!.isNotEmpty)
                    ? c.telephone!
                    : 'Non renseigné',
                adresse: (c.adresse != null && c.adresse!.isNotEmpty)
                    ? c.adresse!
                    : 'Non renseignée',
                plafondCredit: 0,
                soldeDu: c.encoursCredit.round(),
                totalAchats: totalByClient[c.id] ?? 0,
                nbCommandes: countByClient[c.id] ?? 0,
                derniereCommande: lastDateByClient[c.id] ?? 'Aucune commande',
                actif: c.actif,
              ),
            ),
          );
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

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<_ClientModel> get _filteredClients {
    final q = _searchQuery.trim().toLowerCase();
    return _clients.where((c) {
      if (_categoryFilter == 'Archivés') {
        if (c.actif) return false;
      } else {
        if (!c.actif) return false;
        if (_categoryFilter == 'Grossistes' && c.categorie != 'GROSSISTE') return false;
        if (_categoryFilter == 'Revendeurs' && c.categorie != 'REVENDEUR') return false;
        if (_categoryFilter == 'Particuliers' && c.categorie != 'PARTICULIER') return false;
        if (_categoryFilter == 'Débiteurs' && c.soldeDu <= 0) return false;
      }

      if (q.isNotEmpty) {
        final match = c.nom.toLowerCase().contains(q) ||
            c.telephone.toLowerCase().contains(q) ||
            c.adresse.toLowerCase().contains(q);
        if (!match) return false;
      }
      return true;
    }).toList();
  }

  static String _formatFcfa(int amount) {
    final str = amount.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < str.length; i++) {
      final posFromEnd = str.length - i;
      buf.write(str[i]);
      if (posFromEnd > 1 && posFromEnd % 3 == 1) {
        buf.write(' ');
      }
    }
    return '${buf.toString()} FCFA';
  }

  static String _catLabel(String cat) {
    return switch (cat) {
      'GROSSISTE' => 'Grossiste',
      'REVENDEUR' => 'Revendeur',
      'PARTICULIER' => 'Particulier',
      _ => cat,
    };
  }

  static Color _catColor(String cat) {
    return switch (cat) {
      'GROSSISTE' => AppTheme.primaryGreen,
      'REVENDEUR' => AppTheme.infoBlue,
      'PARTICULIER' => AppTheme.accentAmber,
      _ => Colors.grey,
    };
  }

  void _openClientFormModal({_ClientModel? existing}) {
    final isEdit = existing != null;
    final nomCtrl = TextEditingController(text: existing?.nom ?? '');
    final telCtrl = TextEditingController(text: existing?.telephone ?? '');
    final adrCtrl = TextEditingController(text: existing?.adresse ?? '');
    final plafondCtrl = TextEditingController(
      text: '${existing?.plafondCredit ?? 100000}',
    );
    String selectedCat = existing?.categorie ?? 'REVENDEUR';

    showModalBottomSheet<void>(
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
              14,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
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
                  Text(
                    isEdit ? 'Modifier le client' : 'Nouveau client',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: nomCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nom / Raison sociale',
                      hintText: 'Ex : Épicerie Centrale',
                      prefixIcon: Icon(Icons.storefront_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedCat,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Catégorie',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'GROSSISTE',
                        child: Text('Grossiste (Cartons)', overflow: TextOverflow.ellipsis),
                      ),
                      DropdownMenuItem(
                        value: 'REVENDEUR',
                        child: Text('Revendeur / Boulangerie', overflow: TextOverflow.ellipsis),
                      ),
                      DropdownMenuItem(
                        value: 'PARTICULIER',
                        child: Text('Particulier', overflow: TextOverflow.ellipsis),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setModalState(() => selectedCat = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: telCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Téléphone',
                      hintText: '+226 70 00 00 00',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: adrCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Adresse / Quartier',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: plafondCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Crédit maximum autorisé (FCFA)',
                      prefixIcon: Icon(Icons.credit_score_outlined),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () async {
                        final nom = nomCtrl.text.trim();
                        if (nom.isEmpty) return;
                        final tel = telCtrl.text.trim().isEmpty ? 'Non renseigné' : telCtrl.text.trim();
                        final adr = adrCtrl.text.trim().isEmpty ? 'Non renseignée' : adrCtrl.text.trim();
                        final plafond = int.tryParse(plafondCtrl.text.trim()) ?? 0;

                        final authVm = context.read<AuthViewModel>();
                        if (authVm.isPreviewMode) {
                          setState(() {
                            if (isEdit) {
                              final idx = _clients.indexWhere((c) => c.id == existing.id);
                              if (idx != -1) {
                                _clients[idx] = existing.copyWith(
                                  nom: nom,
                                  categorie: selectedCat,
                                  telephone: tel,
                                  adresse: adr,
                                  plafondCredit: plafond,
                                );
                              }
                            } else {
                              _clients.insert(
                                0,
                                _ClientModel(
                                  id: 'CLI-0${_clients.length + 1}',
                                  rawId: _clients.length + 10,
                                  nom: nom,
                                  categorie: selectedCat,
                                  telephone: tel,
                                  adresse: adr,
                                  plafondCredit: plafond,
                                  soldeDu: 0,
                                  totalAchats: 0,
                                  nbCommandes: 0,
                                  derniereCommande: 'Nouveau client',
                                  actif: true,
                                ),
                              );
                            }
                          });
                          Navigator.pop(ctx);
                        } else {
                          final fermeId = authVm.activeFerme?.id;
                          if (fermeId == null) return;
                          try {
                            final repo = context.read<VenteRepository>();
                            if (isEdit) {
                              await repo.updateClient(
                                fermeId,
                                existing.rawId,
                                nom: nom,
                                telephone: telCtrl.text.trim(),
                                adresse: adrCtrl.text.trim(),
                                typeClient: selectedCat,
                              );
                            } else {
                              await repo.createClient(
                                fermeId,
                                nom: nom,
                                telephone: telCtrl.text.trim(),
                                adresse: adrCtrl.text.trim(),
                                typeClient: selectedCat,
                              );
                            }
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
                          title: isEdit ? 'Client modifié !' : 'Nouveau client ajouté !',
                          subtitle: nom,
                          highlight: '${_catLabel(selectedCat)} • $tel',
                          icon: Icons.person_add_alt_1_rounded,
                        );
                      },
                      icon: const Icon(Icons.check_rounded),
                      label: Text(isEdit ? 'Enregistrer' : 'Créer le client'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _toggleArchive(_ClientModel client) async {
    final authVm = context.read<AuthViewModel>();
    if (authVm.isPreviewMode) {
      setState(() {
        final idx = _clients.indexWhere((c) => c.id == client.id);
        if (idx != -1) {
          _clients[idx] = _clients[idx].copyWith(actif: !client.actif);
        }
      });
    } else {
      final fermeId = authVm.activeFerme?.id;
      if (fermeId == null) return;
      try {
        await context.read<VenteRepository>().updateStatutClient(
              fermeId,
              client.rawId,
              actif: !client.actif,
            );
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          client.actif
              ? 'Client "${client.nom}" archivé.'
              : 'Client "${client.nom}" réactivé.',
        ),
        backgroundColor: AppTheme.primaryGreen,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _openClientDetailSheet(_ClientModel client) {
    final catColor = _catColor(client.categorie);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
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
              const SizedBox(height: 16),
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: catColor.withValues(alpha: 0.14),
                    child: Text(
                      client.initiales,
                      style: TextStyle(
                        color: catColor,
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
                          client.nom,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          '${_catLabel(client.categorie)} • ${client.telephone}',
                          style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F8F5),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    _DetailRow(label: 'Adresse', value: client.adresse),
                    const Divider(height: 16),
                    _DetailRow(label: 'Commandes totales', value: '${client.nbCommandes}'),
                    const Divider(height: 16),
                    _DetailRow(
                      label: 'Total acheté',
                      value: _formatFcfa(client.totalAchats),
                      valueColor: AppTheme.primaryGreen,
                    ),
                    const Divider(height: 16),
                    _DetailRow(
                      label: 'Crédit maximum',
                      value: _formatFcfa(client.plafondCredit),
                    ),
                    const Divider(height: 16),
                    _DetailRow(
                      label: 'Reste à payer',
                      value: _formatFcfa(client.soldeDu),
                      valueColor: client.soldeDu > 0 ? AppTheme.dangerRed : AppTheme.primaryGreen,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openClientFormModal(existing: client);
                      },
                      icon: const Icon(Icons.edit_outlined, size: 17),
                      label: const Text('Modifier'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        if (client.soldeDu > 0) {
                          widget.onGoToCreances();
                        } else {
                          widget.onGoToVentes();
                        }
                      },
                      icon: Icon(
                        client.soldeDu > 0 ? Icons.payments_outlined : Icons.add_shopping_cart_rounded,
                        size: 17,
                      ),
                      label: Text(client.soldeDu > 0 ? 'Encaisser' : 'Vendre'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: client.actif ? AppTheme.dangerRed : AppTheme.primaryGreen,
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    _toggleArchive(client);
                  },
                  icon: Icon(
                    client.actif ? Icons.archive_outlined : Icons.unarchive_outlined,
                    size: 18,
                  ),
                  label: Text(client.actif ? 'Archiver ce client' : 'Réactiver ce client'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final activeClients = _clients.where((c) => c.actif).toList();
    final debiteursCount = activeClients.where((c) => c.soldeDu > 0).length;
    final totalCreances = activeClients.fold<int>(0, (acc, c) => acc + c.soldeDu);

    return RefreshIndicator(
      onRefresh: _loadRealData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          if (_error != null) ...[
            Card(
              color: Colors.red.shade50,
              child: ListTile(
                leading: const Icon(Icons.error_outline_rounded, color: AppTheme.dangerRed),
                title: Text(_error!, style: const TextStyle(fontSize: 13)),
                trailing: TextButton(onPressed: _loadRealData, child: const Text('Réessayer')),
              ),
            ),
            const SizedBox(height: 10),
          ],
        // 1. Bandeau Portefeuille Clients
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppTheme.primaryGreen, AppTheme.primaryLight],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryGreen.withValues(alpha: 0.25),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Mes Clients',
                      style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${activeClients.length} client(s) actif(s)',
                      style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$debiteursCount avec impayé • ${_formatFcfa(totalCreances)} à recevoir',
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppTheme.primaryGreen,
                  elevation: 0,
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () => _openClientFormModal(),
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                label: const Text('Ajouter', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // 2. Barre de recherche
        TextField(
          controller: _searchCtrl,
          decoration: InputDecoration(
            hintText: 'Rechercher un client, téléphone ou quartier...',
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
          onChanged: (v) => setState(() => _searchQuery = v),
        ),

        const SizedBox(height: 10),

        // 3. Filtres catégories
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['Tous', 'Grossistes', 'Revendeurs', 'Particuliers', 'Débiteurs', 'Archivés']
                .map((cat) {
              final selected = _categoryFilter == cat;
              final chipColor = cat == 'Débiteurs' ? AppTheme.dangerRed : AppTheme.primaryGreen;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(cat),
                  selected: selected,
                  selectedColor: chipColor,
                  checkmarkColor: Colors.white,
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : Colors.grey.shade800,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                  onSelected: (_) => setState(() => _categoryFilter = cat),
                ),
              );
            }).toList(),
          ),
        ),

        const SizedBox(height: 12),

        // 4. Liste des clients
        if (_filteredClients.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(Icons.people_outline_rounded, size: 38, color: Colors.grey.shade400),
                  const SizedBox(height: 8),
                  const Text(
                    'Aucun client trouvé',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Modifiez votre recherche ou ajoutez un nouveau client.',
                    style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          )
        else
          for (final client in _filteredClients) ...[
            _ClientCard(
              client: client,
              catLabel: _catLabel(client.categorie),
              catColor: _catColor(client.categorie),
              formatFcfa: _formatFcfa,
              onTap: () => _openClientDetailSheet(client),
            ),
            const SizedBox(height: 10),
          ],
      ],
      ),
    );
  }
}

class _ClientCard extends StatelessWidget {
  const _ClientCard({
    required this.client,
    required this.catLabel,
    required this.catColor,
    required this.formatFcfa,
    required this.onTap,
  });

  final _ClientModel client;
  final String catLabel;
  final Color catColor;
  final String Function(int) formatFcfa;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasDette = client.soldeDu > 0;
    final ratioCredit = client.plafondCredit <= 0
        ? 0.0
        : (client.soldeDu / client.plafondCredit).clamp(0.0, 1.0);

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 21,
                    backgroundColor: catColor.withValues(alpha: 0.14),
                    child: Text(
                      client.initiales,
                      style: TextStyle(color: catColor, fontWeight: FontWeight.w900, fontSize: 14),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          client.nom,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          '${client.telephone} • ${client.adresse}',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: catColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      catLabel,
                      style: TextStyle(color: catColor, fontSize: 11, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Achats : ${formatFcfa(client.totalAchats)} (${client.nbCommandes} cmd)',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.2, color: Colors.grey.shade700, fontWeight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    hasDette ? 'Doit : ${formatFcfa(client.soldeDu)}' : 'À jour ✓',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: hasDette ? AppTheme.dangerRed : AppTheme.primaryGreen,
                    ),
                  ),
                ],
              ),
              if (hasDette && client.plafondCredit > 0) ...[
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: ratioCredit,
                    minHeight: 6,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      ratioCredit > 0.75 ? AppTheme.dangerRed : AppTheme.accentAmber,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label, style: TextStyle(fontSize: 13, color: Colors.grey.shade700))),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 13.2,
              fontWeight: FontWeight.w700,
              color: valueColor ?? Colors.black87,
            ),
          ),
        ),
      ],
    );
  }
}

class _ClientModel {
  const _ClientModel({
    required this.id,
    required this.rawId,
    required this.nom,
    required this.categorie,
    required this.telephone,
    required this.adresse,
    required this.plafondCredit,
    required this.soldeDu,
    required this.totalAchats,
    required this.nbCommandes,
    required this.derniereCommande,
    required this.actif,
  });

  final String id;
  final int rawId;
  final String nom;
  final String categorie;
  final String telephone;
  final String adresse;
  final int plafondCredit;
  final int soldeDu;
  final int totalAchats;
  final int nbCommandes;
  final String derniereCommande;
  final bool actif;

  String get initiales {
    final parts = nom.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return nom.isNotEmpty ? nom.substring(0, nom.length >= 2 ? 2 : 1).toUpperCase() : '?';
  }

  _ClientModel copyWith({
    String? nom,
    String? categorie,
    String? telephone,
    String? adresse,
    int? plafondCredit,
    bool? actif,
  }) {
    return _ClientModel(
      id: id,
      rawId: rawId,
      nom: nom ?? this.nom,
      categorie: categorie ?? this.categorie,
      telephone: telephone ?? this.telephone,
      adresse: adresse ?? this.adresse,
      plafondCredit: plafondCredit ?? this.plafondCredit,
      soldeDu: soldeDu,
      totalAchats: totalAchats,
      nbCommandes: nbCommandes,
      derniereCommande: derniereCommande,
      actif: actif ?? this.actif,
    );
  }
}
