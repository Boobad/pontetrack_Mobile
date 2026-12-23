import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';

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
      numeroFacture: 'FAC-20261223-A8F1',
      date: '23/12/2026 10:15',
      clientNom: 'Éts Kouadio Distribution',
      resumeLignes: '20 cartons • Œufs commercialisables',
      montantNet: 570000,
      montantPaye: 300000,
      statut: 'PARTIELLE',
    ),
    _MockVente(
      numeroFacture: 'FAC-20261222-B4C2',
      date: '22/12/2026 16:40',
      clientNom: 'Superette Plateau Express',
      resumeLignes: '30 alvéoles • Œufs commercialisables',
      montantNet: 75000,
      montantPaye: 75000,
      statut: 'PAYEE',
    ),
    _MockVente(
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
      categorie: 'ALIMENT',
      libelle: 'Achat 1 000 kg Pondeuse Phase 1',
      lotCode: 'Ferme',
      date: '22/12/2026',
      montant: 360000,
    ),
    _MockCharge(
      categorie: 'ENERGIE',
      libelle: 'Facture électricité poulaillers décembre',
      lotCode: 'Ferme',
      date: '20/12/2026',
      montant: 85000,
    ),
    _MockCharge(
      categorie: 'SOINS_VETERINAIRES',
      libelle: 'Vaccin Newcastle + visite Dr Koné',
      lotCode: 'LOT-2026-01',
      date: '18/12/2026',
      montant: 38000,
    ),
    _MockCharge(
      categorie: 'SALAIRE',
      libelle: 'Avance salaires équipe terrain',
      lotCode: 'Ferme',
      date: '15/12/2026',
      montant: 250000,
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
                  ButtonSegment(value: 0, label: Text('Ventes'), icon: Icon(Icons.receipt_long_rounded, size: 18)),
                  ButtonSegment(value: 1, label: Text('Clients'), icon: Icon(Icons.people_alt_rounded, size: 18)),
                  ButtonSegment(value: 2, label: Text('Charges'), icon: Icon(Icons.account_balance_wallet_rounded, size: 18)),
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
            Expanded(
              child: switch (_subTabIndex) {
                0 => _buildVentesView(),
                1 => _buildClientsView(),
                _ => _buildChargesView(),
              },
            ),
          ],
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton.extended(
            backgroundColor: _subTabIndex == 2 ? AppTheme.accentAmber : AppTheme.purpleCommercial,
            foregroundColor: Colors.white,
            onPressed: () {
              if (_subTabIndex == 0) {
                _openNewVenteSheet();
              } else if (_subTabIndex == 1) {
                _openNewClientSheet();
              } else {
                _openNewChargeSheet();
              }
            },
            icon: const Icon(Icons.add_rounded),
            label: Text(
              switch (_subTabIndex) {
                0 => 'Nouvelle vente',
                1 => 'Nouveau client',
                _ => 'Nouvelle charge',
              },
              style: const TextStyle(fontWeight: FontWeight.w700),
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
              const Text(
                'Chiffre d\'affaires ventes',
                style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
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
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Aperçu Facture PDF ${v.numeroFacture} prêt pour l\'étape API.')),
                    );
                  },
                  icon: const Icon(Icons.picture_as_pdf_rounded, size: 17),
                  label: const Text('PDF', style: TextStyle(fontSize: 12.5)),
                ),
                const SizedBox(width: 8),
                if (reste > 0 && v.statut != 'ANNULEE')
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primaryGreen,
                        minimumSize: const Size(0, 40),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => _openEncaisserSheet(v),
                      icon: const Icon(Icons.payments_rounded, size: 17),
                      label: const Text('Encaisser', style: TextStyle(fontSize: 13)),
                    ),
                  )
                else
                  const Spacer(),
                if (v.statut != 'ANNULEE') ...[
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: 'Annuler la vente',
                    icon: const Icon(Icons.cancel_outlined, color: AppTheme.dangerRed),
                    onPressed: () => _openAnnulerVenteDialog(v),
                  ),
                ],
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
                      'Créances : ${_formatFcfa(totalCreances)}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.accentAmber,
                      ),
                    ),
                    Text(
                      '${debiteurs.length} client(s) avec solde à recouvrer sur ${_clients.length}',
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
          title: const Text('Afficher uniquement les créances en cours', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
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
                          c.encoursCredit > 0 ? 'Dû : ${_formatFcfa(c.encoursCredit)}' : 'À jour',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: c.encoursCredit > 0 ? AppTheme.dangerRed : AppTheme.primaryGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (c.encoursCredit > 0) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          foregroundColor: AppTheme.accentAmber,
                          side: const BorderSide(color: AppTheme.accentAmber),
                        ),
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Relance préparée pour ${c.nom} (${c.telephone}).')),
                          );
                        },
                        icon: const Icon(Icons.notifications_active_outlined, size: 17),
                        label: const Text('Relancer la créance', style: TextStyle(fontSize: 13)),
                      ),
                    ),
                  ],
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
                      'Total charges : ${_formatFcfa(total)}',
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
              subtitle: Text('${ch.categorie} • ${ch.lotCode} • ${ch.date}', style: const TextStyle(fontSize: 12)),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _formatFcfa(ch.montant),
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: AppTheme.dangerRed),
                  ),
                  InkWell(
                    onTap: () {
                      setState(() => _charges.remove(ch));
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
  // MODALES INTERACTIVES
  // ===========================================================================
  void _openNewVenteSheet() {
    _MockClient selectedClient = _clients.first;
    String format = 'ALVEOLE_30';
    int qte = 10;
    String mode = 'MOBILE_MONEY';
    final remiseCtrl = TextEditingController(text: '0');
    final payeCtrl = TextEditingController(text: '25000');

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.viewInsetsOf(ctx).bottom + 20),
        child: StatefulBuilder(
          builder: (ctx, setModalState) {
            final prixUnit = format == 'CARTON' ? 29000 : (format == 'ALVEOLE_30' ? 2500 : 100);
            final brut = prixUnit * qte;
            final remise = (int.tryParse(remiseCtrl.text) ?? 0).clamp(0, brut);
            final net = brut - remise;
            final paye = (int.tryParse(payeCtrl.text) ?? 0).clamp(0, net);
            final reste = net - paye;

            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Nouvelle vente d\'œufs', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<_MockClient>(
                    initialValue: selectedClient,
                    decoration: const InputDecoration(labelText: 'Client'),
                    items: _clients.map((c) => DropdownMenuItem(value: c, child: Text(c.nom))).toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => selectedClient = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: format,
                    decoration: const InputDecoration(labelText: 'Format de vente'),
                    items: const [
                      DropdownMenuItem(value: 'ALVEOLE_30', child: Text('Alvéole (30 œufs) — 2 500 F')),
                      DropdownMenuItem(value: 'CARTON', child: Text('Carton (12 alv.) — 29 000 F')),
                      DropdownMenuItem(value: 'UNITE', child: Text('Unité — 100 F')),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        setModalState(() {
                          format = v;
                          final newUnit = v == 'CARTON' ? 29000 : (v == 'ALVEOLE_30' ? 2500 : 100);
                          payeCtrl.text = '${newUnit * qte}';
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Expanded(child: Text('Quantité', style: TextStyle(fontWeight: FontWeight.w700))),
                      IconButton.filledTonal(
                        onPressed: () => setModalState(() => qte = (qte - 1).clamp(1, 500)),
                        icon: const Icon(Icons.remove_rounded),
                      ),
                      SizedBox(
                        width: 44,
                        child: Text('$qte', textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      ),
                      IconButton.filled(
                        style: IconButton.styleFrom(backgroundColor: AppTheme.purpleCommercial),
                        onPressed: () => setModalState(() => qte++),
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: remiseCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setModalState(() {}),
                          decoration: const InputDecoration(labelText: 'Remise (FCFA)'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: payeCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setModalState(() {}),
                          decoration: const InputDecoration(labelText: 'Payé (FCFA)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: ['ESPECES', 'MOBILE_MONEY', 'VIREMENT', 'CREDIT'].map((m) {
                      final sel = mode == m;
                      return ChoiceChip(
                        label: Text(m.replaceAll('_', ' ')),
                        selected: sel,
                        selectedColor: AppTheme.purpleCommercial,
                        labelStyle: TextStyle(
                          color: sel ? Colors.white : Colors.grey.shade800,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) => setModalState(() {
                          mode = m;
                          if (m == 'CREDIT') payeCtrl.text = '0';
                        }),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3E5F5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Net : ${_formatFcfa(net)} • Reste crédit : ${_formatFcfa(reste)}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.purpleCommercial),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppTheme.purpleCommercial),
                    onPressed: () {
                      final statut = reste == 0 ? 'PAYEE' : (paye > 0 ? 'PARTIELLE' : 'CREDIT');
                      setState(() {
                        _ventes.insert(
                          0,
                          _MockVente(
                            numeroFacture: 'FAC-20261223-N${_ventes.length + 10}',
                            date: '23/12/2026',
                            clientNom: selectedClient.nom,
                            resumeLignes: '$qte × $format • Œufs commercialisables',
                            montantNet: net,
                            montantPaye: paye,
                            statut: statut,
                          ),
                        );
                        selectedClient.encoursCredit += reste;
                      });
                      Navigator.pop(ctx);
                    },
                    child: const Text('Valider la vente & Facture'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void _openEncaisserSheet(_MockVente v) {
    final montantCtrl = TextEditingController(text: '${v.resteAPayer}');
    String mode = 'MOBILE_MONEY';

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
              Text('Encaisser • ${v.numeroFacture}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text('Reste à payer : ${_formatFcfa(v.resteAPayer)}', style: TextStyle(color: Colors.grey.shade700)),
              const SizedBox(height: 14),
              TextField(
                controller: montantCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Montant encaissé (FCFA)'),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: ['ESPECES', 'MOBILE_MONEY', 'VIREMENT'].map((m) {
                  final sel = mode == m;
                  return ChoiceChip(
                    label: Text(m.replaceAll('_', ' ')),
                    selected: sel,
                    selectedColor: AppTheme.primaryGreen,
                    labelStyle: TextStyle(color: sel ? Colors.white : Colors.grey.shade800, fontWeight: FontWeight.w600),
                    onSelected: (_) => setModalState(() => mode = m),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: () {
                  final amt = (int.tryParse(montantCtrl.text) ?? 0).clamp(0, v.resteAPayer);
                  setState(() {
                    v.montantPaye += amt;
                    v.statut = v.resteAPayer == 0 ? 'PAYEE' : 'PARTIELLE';
                    for (final c in _clients) {
                      if (c.nom == v.clientNom) {
                        c.encoursCredit = (c.encoursCredit - amt).clamp(0, 999999999);
                      }
                    }
                  });
                  Navigator.pop(ctx);
                },
                child: const Text('Enregistrer l\'encaissement'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openAnnulerVenteDialog(_MockVente v) {
    final motifCtrl = TextEditingController(text: 'Erreur de saisie quantité');
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Annuler ${v.numeroFacture} ?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Les œufs seront remis en stock et l\'action sera tracée dans l\'audit.'),
            const SizedBox(height: 12),
            TextField(controller: motifCtrl, decoration: const InputDecoration(labelText: 'Motif obligatoire')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Retour')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.dangerRed),
            onPressed: () {
              final oldReste = v.resteAPayer;
              setState(() {
                v.statut = 'ANNULEE';
                for (final c in _clients) {
                  if (c.nom == v.clientNom) {
                    c.encoursCredit = (c.encoursCredit - oldReste).clamp(0, 999999999);
                  }
                }
              });
              Navigator.pop(ctx);
            },
            child: const Text('Annuler la vente'),
          ),
        ],
      ),
    );
  }

  void _openNewClientSheet() {
    final nomCtrl = TextEditingController();
    final telCtrl = TextEditingController();
    final adrCtrl = TextEditingController();
    String type = 'GROSSISTE';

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
              const Text('Nouvelle fiche client', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              TextField(controller: nomCtrl, decoration: const InputDecoration(labelText: 'Nom / Raison sociale')),
              const SizedBox(height: 12),
              TextField(controller: telCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Téléphone')),
              const SizedBox(height: 12),
              TextField(controller: adrCtrl, decoration: const InputDecoration(labelText: 'Adresse / Quartier')),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: type,
                decoration: const InputDecoration(labelText: 'Type de client'),
                items: const [
                  DropdownMenuItem(value: 'GROSSISTE', child: Text('Grossiste')),
                  DropdownMenuItem(value: 'REVENDEUR', child: Text('Revendeur')),
                  DropdownMenuItem(value: 'PARTICULIER', child: Text('Particulier')),
                ],
                onChanged: (v) => setModalState(() => type = v ?? type),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.purpleCommercial),
                onPressed: () {
                  if (nomCtrl.text.trim().isEmpty) return;
                  setState(() {
                    _clients.insert(
                      0,
                      _MockClient(
                        nom: nomCtrl.text.trim(),
                        telephone: telCtrl.text.trim().isEmpty ? 'Non renseigné' : telCtrl.text.trim(),
                        adresse: adrCtrl.text.trim().isEmpty ? 'Abidjan' : adrCtrl.text.trim(),
                        type: type,
                        encoursCredit: 0,
                      ),
                    );
                  });
                  Navigator.pop(ctx);
                },
                child: const Text('Créer le client'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openNewChargeSheet() {
    final libCtrl = TextEditingController();
    final mntCtrl = TextEditingController();
    String cat = 'ENERGIE';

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
              const Text('Enregistrer une charge', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: cat,
                decoration: const InputDecoration(labelText: 'Catégorie'),
                items: const [
                  DropdownMenuItem(value: 'ALIMENT', child: Text('Aliment')),
                  DropdownMenuItem(value: 'ENERGIE', child: Text('Énergie / Eau')),
                  DropdownMenuItem(value: 'SALAIRE', child: Text('Salaires')),
                  DropdownMenuItem(value: 'SOINS_VETERINAIRES', child: Text('Soins vétérinaires')),
                  DropdownMenuItem(value: 'AUTRE', child: Text('Autre dépense')),
                ],
                onChanged: (v) => setModalState(() => cat = v ?? cat),
              ),
              const SizedBox(height: 12),
              TextField(controller: libCtrl, decoration: const InputDecoration(labelText: 'Libellé de la dépense')),
              const SizedBox(height: 12),
              TextField(controller: mntCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Montant (FCFA)')),
              const SizedBox(height: 18),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentAmber),
                onPressed: () {
                  final amt = int.tryParse(mntCtrl.text) ?? 0;
                  if (libCtrl.text.trim().isEmpty || amt <= 0) return;
                  setState(() {
                    _charges.insert(
                      0,
                      _MockCharge(
                        categorie: cat,
                        libelle: libCtrl.text.trim(),
                        lotCode: 'Ferme',
                        date: '23/12/2026',
                        montant: amt,
                      ),
                    );
                  });
                  Navigator.pop(ctx);
                },
                child: const Text('Enregistrer la dépense'),
              ),
            ],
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
    required this.numeroFacture,
    required this.date,
    required this.clientNom,
    required this.resumeLignes,
    required this.montantNet,
    required this.montantPaye,
    required this.statut,
  });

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
    required this.categorie,
    required this.libelle,
    required this.lotCode,
    required this.date,
    required this.montant,
  });

  final String categorie;
  final String libelle;
  final String lotCode;
  final String date;
  final int montant;
}
