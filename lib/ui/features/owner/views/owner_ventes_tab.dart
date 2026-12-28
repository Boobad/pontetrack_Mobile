import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/success_popup.dart';
import '../../../../data/repositories/charge_repository.dart';
import '../../../../data/repositories/vente_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../../domain/models/elevage_models.dart';
import '../../../../domain/models/sante_stocks_models.dart';
import '../../../../domain/models/vente_charge_models.dart';
import '../../auth/view_models/auth_view_model.dart';

/// Page 4 du Propriétaire : Ventes & Factures, Clients & Créances, Charges d'Exploitation.
/// Version UI-First interactive avec données de démonstration réalistes.
class OwnerVentesTab extends StatefulWidget {
  const OwnerVentesTab({super.key});

  @override
  State<OwnerVentesTab> createState() => _OwnerVentesTabState();
}

class _OwnerVentesTabState extends State<OwnerVentesTab> {
  int _subTabIndex = 0; // 0: Ventes, 1: Clients & Crédit, 2: Charges
  String _venteFilter = 'Toutes';
  bool _debiteursSeulement = false;
  bool _isLoading = false;
  bool _hasLoadedOnce = false;
  String? _error;

  final List<_MockClient> _clients = [
    _MockClient(
      nom: 'Éts Kouadio Distribution',
      telephone: '+225 07 01 02 03 04',
      adresse: 'Marché Gouro, Adjamé',
      type: 'GROSSISTE',
      encoursCredit: 270000,
    ),
    _MockClient(
      nom: 'Mme Bamba Alimentation',
      telephone: '+225 05 44 55 66 77',
      adresse: 'Yopougon Siporex',
      type: 'REVENDEUR',
      encoursCredit: 150000,
    ),
    _MockClient(
      nom: 'Superette Plateau Express',
      telephone: '+225 01 22 33 44 55',
      adresse: 'Plateau, Abidjan',
      type: 'REVENDEUR',
      encoursCredit: 0,
    ),
    _MockClient(
      nom: 'M. Yao Kouamé',
      telephone: '+225 07 88 99 00 11',
      adresse: 'Cocody Angré',
      type: 'PARTICULIER',
      encoursCredit: 0,
    ),
  ];

  final List<_MockVente> _ventes = [
    _MockVente(
      id: 1,
      numeroFacture: 'FAC-20261223-A8F1',
      date: '23/12/2026 10:15',
      clientNom: 'Éts Kouadio Distribution',
      resumeLignes: '240 alvéoles • Œufs commercialisables',
      montantNet: 570000,
      montantPaye: 300000,
      statut: 'PARTIELLE',
    ),
    _MockVente(
      id: 2,
      numeroFacture: 'FAC-20261222-B4C2',
      date: '22/12/2026 16:40',
      clientNom: 'Superette Plateau Express',
      resumeLignes: '30 alvéoles • Œufs commercialisables',
      montantNet: 75000,
      montantPaye: 75000,
      statut: 'PAYEE',
    ),
    _MockVente(
      id: 3,
      numeroFacture: 'FAC-20261221-D9E3',
      date: '21/12/2026 09:05',
      clientNom: 'Mme Bamba Alimentation',
      resumeLignes: '60 alvéoles • Œufs commercialisables',
      montantNet: 150000,
      montantPaye: 0,
      statut: 'CREDIT',
    ),
  ];

  final List<_MockCharge> _charges = [
    _MockCharge(
      id: 1,
      categorie: 'ALIMENT',
      libelle: 'Achat 1 000 kg Pondeuse Phase 1',
      lotCode: 'Ferme',
      date: '22/12/2026',
      montant: 360000,
    ),
    _MockCharge(
      id: 2,
      categorie: 'ENERGIE',
      libelle: 'Facture électricité poulaillers décembre',
      lotCode: 'Ferme',
      date: '20/12/2026',
      montant: 85000,
    ),
    _MockCharge(
      id: 3,
      categorie: 'SOINS_VETERINAIRES',
      libelle: 'Vaccin Newcastle + visite Dr Koné',
      lotCode: 'LOT-2026-01',
      date: '18/12/2026',
      montant: 38000,
    ),
    _MockCharge(
      id: 4,
      categorie: 'SALAIRE',
      libelle: 'Avance salaires équipe terrain',
      lotCode: 'Ferme',
      date: '15/12/2026',
      montant: 250000,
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
      final venteRepo = context.read<VenteRepository>();
      final chargeRepo = context.read<ChargeRepository>();
      final results = await Future.wait<dynamic>([
        venteRepo.listVentes(fermeId),
        venteRepo.listClients(fermeId, inclureArchives: false),
        chargeRepo.listCharges(fermeId),
      ]);

      final ventes = results[0] as List<VenteModel>;
      final clients = results[1] as List<ClientModel>;
      final charges = results[2] as List<ChargeModel>;

      if (!mounted) return;
      setState(() {
        _ventes
          ..clear()
          ..addAll(
            ventes.map(
              (v) => _MockVente(
                id: v.id,
                numeroFacture: v.numeroFacture,
                date: formatInstantShortFr(v.dateVente),
                clientNom: v.clientNom,
                resumeLignes: v.resumeLignes,
                montantNet: v.montantNet.round(),
                montantPaye: v.montantPaye.round(),
                statut: v.statut,
              ),
            ),
          );
        _clients
          ..clear()
          ..addAll(
            clients.map(
              (c) => _MockClient(
                nom: c.nom,
                telephone: c.telephone ?? 'Non renseigné',
                adresse: c.adresse ?? 'Non renseignée',
                type: c.typeClient,
                encoursCredit: c.encoursCredit.round(),
              ),
            ),
          );
        _charges
          ..clear()
          ..addAll(
            charges.map(
              (ch) => _MockCharge(
                id: ch.id,
                categorie: ch.categorie,
                categorieLabel: ch.displayCategorie,
                libelle: ch.libelle,
                lotCode: ch.codeLot ?? 'Ferme',
                date: formatIsoDateFr(ch.dateDepense),
                montant: ch.montant.round(),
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
                  ButtonSegment(value: 0, label: Text('Ventes'), icon: Icon(Icons.receipt_long_rounded, size: 18)),
                  ButtonSegment(value: 1, label: Text('Clients'), icon: Icon(Icons.people_alt_rounded, size: 18)),
                  ButtonSegment(value: 2, label: Text('Dépenses'), icon: Icon(Icons.account_balance_wallet_rounded, size: 18)),
                ],
                selected: {_subTabIndex},
                onSelectionChanged: (s) => setState(() => _subTabIndex = s.first),
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.resolveWith((states) {
                    return states.contains(WidgetState.selected)
                        ? const Color(0xFFF3E5F5)
                        : Colors.white;
                  }),
                  foregroundColor: WidgetStateProperty.resolveWith((states) {
                    return states.contains(WidgetState.selected)
                        ? AppTheme.purpleCommercial
                        : Colors.grey.shade700;
                  }),
                ),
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
                      child: switch (_subTabIndex) {
                        0 => _buildVentesView(),
                        1 => _buildClientsView(),
                        _ => _buildChargesView(),
                      },
                    ),
            ),
          ],
        ),
        if (_subTabIndex == 2)
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton.extended(
              backgroundColor: AppTheme.accentAmber,
              foregroundColor: Colors.white,
              onPressed: _openNewChargeSheet,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Nouvelle dépense',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
      ],
    );
  }

  // ===========================================================================
  // SOUS-ONGLET 1 : VENTES & FACTURES
  // ===========================================================================
  Widget _buildVentesView() {
    final valides = _ventes.where((v) => v.statut != 'ANNULEE').toList();
    final ca = valides.fold<int>(0, (acc, v) => acc + v.montantNet);
    final encaisse = valides.fold<int>(0, (acc, v) => acc + v.montantPaye);
    final reste = ca - encaisse;

    final filtered = switch (_venteFilter) {
      'Payées' => _ventes.where((v) => v.statut == 'PAYEE').toList(),
      'Partielles' => _ventes.where((v) => v.statut == 'PARTIELLE').toList(),
      'Crédit' => _ventes.where((v) => v.statut == 'CREDIT').toList(),
      _ => _ventes,
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
      children: [
        // Carte héro ventes
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppTheme.purpleCommercial, Color(0xFF8E24AA)],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppTheme.purpleCommercial.withValues(alpha: 0.25),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Expanded(
                    child: Text(
                      'Suivi des ventes',
                      style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                  Icon(Icons.visibility_outlined, color: Colors.white70, size: 17),
                  SizedBox(width: 4),
                  Text(
                    'Lecture seule',
                    style: TextStyle(color: Colors.white70, fontSize: 11.5, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                _formatFcfa(ca),
                style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Encaissé : ${_formatFcfa(encaisse)}',
                      style: const TextStyle(color: Color(0xFFB9F6CA), fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    'Reste : ${_formatFcfa(reste)}',
                    style: const TextStyle(color: Color(0xFFFFE082), fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Filtres statut
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['Toutes', 'Payées', 'Partielles', 'Crédit'].map((label) {
              final sel = _venteFilter == label;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(label),
                  selected: sel,
                  selectedColor: AppTheme.purpleCommercial,
                  labelStyle: TextStyle(
                    color: sel ? Colors.white : Colors.grey.shade800,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                  onSelected: (_) => setState(() => _venteFilter = label),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 10),

        for (final v in filtered) _buildVenteCard(v),
      ],
    );
  }

  Widget _buildVenteCard(_MockVente v) {
    final reste = v.resteAPayer;
    final color = switch (v.statut) {
      'PAYEE' => AppTheme.primaryGreen,
      'PARTIELLE' => AppTheme.accentAmber,
      'CREDIT' => AppTheme.dangerRed,
      _ => Colors.grey,
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(v.numeroFacture, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                      const SizedBox(height: 2),
                      Text('${v.clientNom} • ${v.date}', style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    v.statut,
                    style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 11),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(v.resumeLignes, style: TextStyle(fontSize: 13, color: Colors.grey.shade800)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _MiniAmt(label: 'Net', value: _formatFcfa(v.montantNet), color: Colors.black87),
                  _MiniAmt(label: 'Payé', value: _formatFcfa(v.montantPaye), color: AppTheme.primaryGreen),
                  _MiniAmt(label: 'Reste', value: _formatFcfa(reste), color: reste > 0 ? AppTheme.dangerRed : Colors.grey),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  onPressed: () async {
                    final authVm = context.read<AuthViewModel>();
                    if (authVm.isPreviewMode) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Aperçu Reçu PDF ${v.numeroFacture} (mode démo).')),
                      );
                      return;
                    }
                    final fermeId = authVm.activeFerme?.id;
                    if (fermeId == null) return;
                    try {
                      await context.read<VenteRepository>().openFacturePdf(
                            fermeId,
                            v.id,
                            numeroFacture: v.numeroFacture,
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
                    }
                  },
                  icon: const Icon(Icons.picture_as_pdf_rounded, size: 17),
                  label: const Text('Voir le reçu PDF', style: TextStyle(fontSize: 12.5)),
                ),
                const Spacer(),
                Text(
                  'Géré par le Commercial',
                  style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600, fontStyle: FontStyle.italic),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // SOUS-ONGLET 2 : CLIENTS & CREANCES
  // ===========================================================================
  Widget _buildClientsView() {
    final debiteurs = _clients.where((c) => c.encoursCredit > 0).toList();
    final totalCreances = debiteurs.fold<int>(0, (acc, c) => acc + c.encoursCredit);
    final shown = _debiteursSeulement ? debiteurs : _clients;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
      children: [
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF3E0),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.accentAmber.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              const Icon(Icons.account_balance_wallet_rounded, color: AppTheme.accentAmber, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Impayés : ${_formatFcfa(totalCreances)}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.accentAmber,
                      ),
                    ),
                    Text(
                      '${debiteurs.length} client(s) avec crédit en cours sur ${_clients.length} (lecture seule)',
                      style: TextStyle(fontSize: 12.5, color: Colors.grey.shade800),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Afficher uniquement les clients avec impayé', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
          value: _debiteursSeulement,
          activeTrackColor: AppTheme.accentAmber.withValues(alpha: 0.4),
          activeThumbColor: AppTheme.accentAmber,
          onChanged: (v) => setState(() => _debiteursSeulement = v),
        ),
        for (final c in shown)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 21,
                        backgroundColor: AppTheme.purpleCommercial.withValues(alpha: 0.12),
                        child: Text(
                          c.nom.substring(0, 1).toUpperCase(),
                          style: const TextStyle(
                            color: AppTheme.purpleCommercial,
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c.nom, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                            Text('${c.type} • ${c.telephone}', style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(c.adresse, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: (c.encoursCredit > 0 ? AppTheme.dangerRed : AppTheme.primaryGreen)
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          c.encoursCredit > 0 ? 'Doit : ${_formatFcfa(c.encoursCredit)}' : 'À jour ✓',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: c.encoursCredit > 0 ? AppTheme.dangerRed : AppTheme.primaryGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // ===========================================================================
  // SOUS-ONGLET 3 : CHARGES D'EXPLOITATION
  // ===========================================================================
  Widget _buildChargesView() {
    final total = _charges.fold<int>(0, (acc, c) => acc + c.montant);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFFFEBEE),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.dangerRed.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              const Icon(Icons.trending_down_rounded, color: AppTheme.dangerRed, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total dépenses : ${_formatFcfa(total)}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.dangerRed,
                      ),
                    ),
                    Text(
                      '${_charges.length} dépense(s) enregistrée(s) sur la période',
                      style: TextStyle(fontSize: 12.5, color: Colors.grey.shade800),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        for (final ch in _charges)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              leading: CircleAvatar(
                backgroundColor: _chargeColor(ch.categorie).withValues(alpha: 0.14),
                child: Icon(_chargeIcon(ch.categorie), color: _chargeColor(ch.categorie), size: 20),
              ),
              title: Text(ch.libelle, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              subtitle: Text('${ch.displayLabel} • ${ch.lotCode} • ${ch.date}', style: const TextStyle(fontSize: 12)),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _formatFcfa(ch.montant),
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: AppTheme.dangerRed),
                  ),
                  InkWell(
                    onTap: () async {
                      final authVm = context.read<AuthViewModel>();
                      if (authVm.isPreviewMode) {
                        setState(() => _charges.remove(ch));
                      } else {
                        final fermeId = authVm.activeFerme?.id;
                        if (fermeId == null) return;
                        try {
                          await context.read<ChargeRepository>().deleteCharge(fermeId, ch.id);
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
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Charge supprimée (tracé dans le journal d\'audit).')),
                      );
                    },
                    child: Text('Supprimer', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // ===========================================================================
  // MODALE DÉPENSE (Ventes & Clients sont en consultation seule pour le Propriétaire)
  // ===========================================================================
  static const _baseChargeCategories = <String, String>{
    'ALIMENT': 'Aliment',
    'ENERGIE': 'Énergie / Eau',
    'SALAIRE': 'Salaires',
    'SOINS_VETERINAIRES': 'Soins vétérinaires',
    'AUTRE': 'Autre dépense',
  };

  final List<String> _customCategories = [];

  void _openNewChargeSheet() {
    final libCtrl = TextEditingController();
    final mntCtrl = TextEditingController();
    final customCatCtrl = TextEditingController();

    // Catégories personnalisées déjà utilisées dans les dépenses existantes + session
    final existingCustom = <String>{
      ..._customCategories,
      for (final c in _charges)
        if (c.categorieLabel != null &&
            c.categorieLabel!.isNotEmpty &&
            !_baseChargeCategories.containsKey(c.categorieLabel) &&
            !_baseChargeCategories.containsValue(c.categorieLabel))
          c.categorieLabel!,
    }.toList();

    String selectedCatKey = 'ENERGIE';
    bool addingCustomCat = false;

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
                const Text('Nouvelle dépense', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: addingCustomCat ? '__NEW__' : selectedCatKey,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Catégorie'),
                        items: [
                          for (final entry in _baseChargeCategories.entries)
                            DropdownMenuItem(value: entry.key, child: Text(entry.value)),
                          for (final custom in existingCustom)
                            DropdownMenuItem(
                              value: 'CUSTOM:$custom',
                              child: Text(custom, overflow: TextOverflow.ellipsis),
                            ),
                          const DropdownMenuItem(
                            value: '__NEW__',
                            child: Text(
                              '+ Ajouter une nouvelle catégorie...',
                              style: TextStyle(
                                color: AppTheme.primaryGreen,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (v) {
                          if (v == null) return;
                          setModalState(() {
                            if (v == '__NEW__') {
                              addingCustomCat = true;
                            } else {
                              addingCustomCat = false;
                              selectedCatKey = v;
                            }
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      tooltip: 'Nouvelle catégorie',
                      style: IconButton.styleFrom(
                        backgroundColor: addingCustomCat
                            ? AppTheme.primaryGreen
                            : AppTheme.surfaceTint,
                        foregroundColor: addingCustomCat
                            ? Colors.white
                            : AppTheme.primaryGreen,
                      ),
                      onPressed: () => setModalState(() => addingCustomCat = !addingCustomCat),
                      icon: Icon(addingCustomCat ? Icons.close_rounded : Icons.add_rounded),
                    ),
                  ],
                ),
                if (addingCustomCat) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: customCatCtrl,
                    autofocus: true,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Nom de la nouvelle catégorie',
                      hintText: 'Ex : Transport, Litière, Alvéoles vides, Gardiennage...',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: libCtrl,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Libellé de la dépense'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: mntCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Montant (FCFA)'),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentAmber),
                  onPressed: () async {
                    final amt = int.tryParse(mntCtrl.text.trim()) ?? 0;
                    final lib = libCtrl.text.trim();
                    if (lib.isEmpty || amt <= 0) return;

                    String apiCat = 'AUTRE';
                    String? customCatName;
                    String displayCat;

                    if (addingCustomCat) {
                      final typed = customCatCtrl.text.trim();
                      if (typed.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Saisissez le nom de la nouvelle catégorie.'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                        return;
                      }
                      apiCat = 'AUTRE';
                      customCatName = typed;
                      displayCat = typed;
                      if (!_customCategories.contains(typed)) {
                        _customCategories.add(typed);
                      }
                    } else if (selectedCatKey.startsWith('CUSTOM:')) {
                      apiCat = 'AUTRE';
                      customCatName = selectedCatKey.substring('CUSTOM:'.length);
                      displayCat = customCatName;
                    } else {
                      apiCat = selectedCatKey;
                      displayCat = _baseChargeCategories[selectedCatKey] ?? selectedCatKey;
                    }

                    final authVm = context.read<AuthViewModel>();
                    if (authVm.isPreviewMode) {
                      setState(() {
                        _charges.insert(
                          0,
                          _MockCharge(
                            id: _charges.length + 10,
                            categorie: apiCat,
                            categorieLabel: displayCat,
                            libelle: lib,
                            lotCode: 'Ferme',
                            date: formatIsoDateFr(todayIsoDate()),
                            montant: amt,
                          ),
                        );
                      });
                      Navigator.pop(ctx);
                    } else {
                      final fermeId = authVm.activeFerme?.id;
                      if (fermeId == null) return;
                      try {
                        await context.read<ChargeRepository>().createCharge(
                              fermeId,
                              categorie: apiCat,
                              categoriePersonnalisee: customCatName,
                              libelle: lib,
                              montant: amt.toDouble(),
                              dateDepenseIso: todayIsoDate(),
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
                      title: 'Dépense enregistrée !',
                      subtitle: lib,
                      highlight: _formatFcfa(amt),
                      details: 'Catégorie : $displayCat',
                      icon: Icons.account_balance_wallet_rounded,
                      color: AppTheme.accentAmber,
                    );
                  },
                  child: const Text('Enregistrer la dépense'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _chargeColor(String cat) {
    return switch (cat) {
      'ALIMENT' => AppTheme.accentAmber,
      'ENERGIE' => AppTheme.infoBlue,
      'SALAIRE' => AppTheme.purpleCommercial,
      'SOINS_VETERINAIRES' => const Color(0xFF00695C),
      _ => Colors.grey.shade700,
    };
  }

  IconData _chargeIcon(String cat) {
    return switch (cat) {
      'ALIMENT' => Icons.grain_rounded,
      'ENERGIE' => Icons.bolt_rounded,
      'SALAIRE' => Icons.badge_rounded,
      'SOINS_VETERINAIRES' => Icons.vaccines_rounded,
      _ => Icons.receipt_rounded,
    };
  }

  String _formatFcfa(int amount) {
    final str = amount.toString();
    final buf = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buf.write(' ');
      buf.write(str[i]);
    }
    return '${buf.toString()} FCFA';
  }
}

class _MiniAmt extends StatelessWidget {
  const _MiniAmt({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: color)),
      ],
    );
  }
}

class _MockClient {
  _MockClient({
    required this.nom,
    required this.telephone,
    required this.adresse,
    required this.type,
    required this.encoursCredit,
  });

  final String nom;
  final String telephone;
  final String adresse;
  final String type;
  int encoursCredit;
}

class _MockVente {
  _MockVente({
    required this.id,
    required this.numeroFacture,
    required this.date,
    required this.clientNom,
    required this.resumeLignes,
    required this.montantNet,
    required this.montantPaye,
    required this.statut,
  });

  final int id;
  final String numeroFacture;
  final String date;
  final String clientNom;
  final String resumeLignes;
  final int montantNet;
  int montantPaye;
  String statut;

  int get resteAPayer => statut == 'ANNULEE' ? 0 : (montantNet - montantPaye).clamp(0, montantNet);
}

class _MockCharge {
  _MockCharge({
    required this.id,
    required this.categorie,
    this.categorieLabel,
    required this.libelle,
    required this.lotCode,
    required this.date,
    required this.montant,
  });

  final int id;
  final String categorie;
  final String? categorieLabel;
  final String libelle;
  final String lotCode;
  final String date;
  final int montant;

  String get displayLabel {
    if (categorieLabel != null && categorieLabel!.isNotEmpty) return categorieLabel!;
    return _OwnerVentesTabState._baseChargeCategories[categorie] ?? categorie;
  }
}
