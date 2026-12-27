import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';

/// Page 1 du Commercial : Ventes, Facturation Multi-Formats & Aperçu Facture PDF.
/// Le Commercial applique les tarifs officiels (Unité / Alvéole / Carton) définis par
/// le Propriétaire ou le Chef d'Élevage, peut accorder une remise, encaisser (espèces,
/// Mobile Money, virement) ou vendre à crédit, et générer la facture PDF.
class CommercialVentesTab extends StatefulWidget {
  const CommercialVentesTab({super.key});

  @override
  State<CommercialVentesTab> createState() => _CommercialVentesTabState();
}

class _CommercialVentesTabState extends State<CommercialVentesTab> {
  static const int _prixCarton = 29000;
  static const int _prixAlveole = 2500;
  static const int _prixUnite = 100;

  static const _clients = [
    'Supermarché Étoile (Grossiste)',
    'Dépôt Kaboré (Grossiste)',
    'Boulangerie Le Soleil (Revendeur)',
    'Mme Ouédraogo (Revendeur)',
    'Client Comptoir (Particulier)',
  ];

  static const _modesPaiement = [
    'ESPECES',
    'MOBILE_MONEY',
    'VIREMENT',
    'CREDIT',
  ];

  int _periodIndex = 0; // 0: Aujourd'hui, 1: 7 jours, 2: Ce mois
  String _statusFilter = 'Toutes'; // Toutes | Payées | Partielles | Crédit | Annulées

  final List<_CommercialVente> _ventes = [
    _CommercialVente(
      numeroFacture: 'FAC-2026-0145',
      clientNom: 'Supermarché Étoile',
      clientCategorie: 'Grossiste',
      dateLabel: 'Aujourd\'hui • 14:20',
      isToday: true,
      cartons: 5,
      alveoles: 2,
      unites: 0,
      remiseFcfa: 5000,
      montantTotal: 145000,
      montantPaye: 145000,
      modePaiement: 'MOBILE_MONEY',
      statut: 'PAYEE',
    ),
    _CommercialVente(
      numeroFacture: 'FAC-2026-0144',
      clientNom: 'Boulangerie Le Soleil',
      clientCategorie: 'Revendeur',
      dateLabel: 'Aujourd\'hui • 10:45',
      isToday: true,
      cartons: 2,
      alveoles: 4,
      unites: 0,
      remiseFcfa: 0,
      montantTotal: 68000,
      montantPaye: 40000,
      modePaiement: 'ESPECES',
      statut: 'PARTIELLE',
    ),
    _CommercialVente(
      numeroFacture: 'FAC-2026-0143',
      clientNom: 'Dépôt Kaboré',
      clientCategorie: 'Grossiste',
      dateLabel: 'Hier • 16:30',
      isToday: false,
      cartons: 6,
      alveoles: 0,
      unites: 0,
      remiseFcfa: 4000,
      montantTotal: 170000,
      montantPaye: 0,
      modePaiement: 'CREDIT',
      statut: 'CREDIT',
    ),
    _CommercialVente(
      numeroFacture: 'FAC-2026-0142',
      clientNom: 'Client Comptoir',
      clientCategorie: 'Particulier',
      dateLabel: 'Hier • 11:15',
      isToday: false,
      cartons: 0,
      alveoles: 3,
      unites: 15,
      remiseFcfa: 0,
      montantTotal: 9000,
      montantPaye: 9000,
      modePaiement: 'ESPECES',
      statut: 'PAYEE',
    ),
    _CommercialVente(
      numeroFacture: 'FAC-2026-0141',
      clientNom: 'Mme Ouédraogo',
      clientCategorie: 'Revendeur',
      dateLabel: '24/12 • 09:50',
      isToday: false,
      cartons: 1,
      alveoles: 0,
      unites: 0,
      remiseFcfa: 0,
      montantTotal: 29000,
      montantPaye: 0,
      modePaiement: 'ESPECES',
      statut: 'ANNULEE',
      motifAnnulation: 'Erreur de quantité — remplacée par FAC-2026-0144',
    ),
  ];

  List<_CommercialVente> get _scopedByPeriod {
    if (_periodIndex == 0) {
      return _ventes.where((v) => v.isToday).toList();
    }
    return _ventes;
  }

  List<_CommercialVente> get _filteredVentes {
    final base = _scopedByPeriod;
    return switch (_statusFilter) {
      'Payées' => base.where((v) => v.statut == 'PAYEE').toList(),
      'Partielles' => base.where((v) => v.statut == 'PARTIELLE').toList(),
      'Crédit' => base.where((v) => v.statut == 'CREDIT').toList(),
      'Annulées' => base.where((v) => v.statut == 'ANNULEE').toList(),
      _ => base,
    };
  }

  static String _formatFcfa(int amount) {
    final abs = amount.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < abs.length; i++) {
      final posFromEnd = abs.length - i;
      buf.write(abs[i]);
      if (posFromEnd > 1 && posFromEnd % 3 == 1) {
        buf.write(' ');
      }
    }
    return '${amount < 0 ? "-" : ""}${buf.toString()} FCFA';
  }

  static String _modeLabel(String mode) {
    return switch (mode) {
      'ESPECES' => 'Espèces',
      'MOBILE_MONEY' => 'Mobile Money',
      'VIREMENT' => 'Virement bancaire',
      'CREDIT' => 'À crédit',
      _ => mode,
    };
  }

  static String _statutLabel(String statut) {
    return switch (statut) {
      'PAYEE' => 'Payée',
      'PARTIELLE' => 'Partielle',
      'CREDIT' => 'Crédit',
      'ANNULEE' => 'Annulée',
      _ => statut,
    };
  }

  static Color _statutColor(String statut) {
    return switch (statut) {
      'PAYEE' => AppTheme.primaryGreen,
      'PARTIELLE' => AppTheme.accentAmber,
      'CREDIT' => AppTheme.dangerRed,
      'ANNULEE' => Colors.grey,
      _ => AppTheme.infoBlue,
    };
  }

  void _openNewVenteModal() {
    String selectedClient = _clients.first;
    int cartons = 1;
    int alveoles = 0;
    int unites = 0;
    String modePaiement = 'ESPECES';
    final remiseCtrl = TextEditingController(text: '0');
    final verseCtrl = TextEditingController(text: '$_prixCarton');
    bool verseTouched = false;

    int computeSousTotal() => cartons * _prixCarton + alveoles * _prixAlveole + unites * _prixUnite;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final sousTotal = computeSousTotal();
          final remise = (int.tryParse(remiseCtrl.text.trim()) ?? 0).clamp(0, sousTotal);
          final netAPayer = (sousTotal - remise).clamp(0, 999999999);
          final totalOeufs = cartons * 360 + alveoles * 30 + unites;

          void syncVerseAuto() {
            if (!verseTouched) {
              verseCtrl.text = modePaiement == 'CREDIT' ? '0' : '$netAPayer';
            }
          }

          return SafeArea(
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
                    const Text(
                      'Nouvelle vente d\'œufs',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tarifs officiels : ${_formatFcfa(_prixCarton)}/carton • ${_formatFcfa(_prixAlveole)}/alv. • $_prixUnite F/u',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: selectedClient,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Client',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      items: _clients
                          .map(
                            (c) => DropdownMenuItem(
                              value: c,
                              child: Text(c, overflow: TextOverflow.ellipsis, maxLines: 1),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setModalState(() => selectedClient = v);
                      },
                    ),
                    const SizedBox(height: 12),

                    // Sélecteurs multi-formats
                    _FormatStepperRow(
                      label: 'Cartons (12 alv.)',
                      unitPriceLabel: _formatFcfa(_prixCarton),
                      value: cartons,
                      onChanged: (v) {
                        setModalState(() {
                          cartons = v;
                          syncVerseAuto();
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    _FormatStepperRow(
                      label: 'Alvéoles (30 œufs)',
                      unitPriceLabel: _formatFcfa(_prixAlveole),
                      value: alveoles,
                      onChanged: (v) {
                        setModalState(() {
                          alveoles = v;
                          syncVerseAuto();
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    _FormatStepperRow(
                      label: 'Unités (1 œuf)',
                      unitPriceLabel: _formatFcfa(_prixUnite),
                      value: unites,
                      step: 5,
                      onChanged: (v) {
                        setModalState(() {
                          unites = v;
                          syncVerseAuto();
                        });
                      },
                    ),

                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: remiseCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Remise (FCFA)',
                              prefixIcon: Icon(Icons.discount_outlined),
                            ),
                            onChanged: (_) => setModalState(() => syncVerseAuto()),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: modePaiement,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Paiement',
                              prefixIcon: Icon(Icons.payments_outlined),
                            ),
                            items: _modesPaiement
                                .map(
                                  (m) => DropdownMenuItem(
                                    value: m,
                                    child: Text(_modeLabel(m), overflow: TextOverflow.ellipsis),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v == null) return;
                              setModalState(() {
                                modePaiement = v;
                                verseTouched = false;
                                verseCtrl.text = v == 'CREDIT' ? '0' : '$netAPayer';
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: verseCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Montant encaissé maintenant (FCFA)',
                        prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                      ),
                      onChanged: (_) => setModalState(() => verseTouched = true),
                    ),

                    const SizedBox(height: 14),

                    // Encadré récapitulatif en direct
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceTint,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        children: [
                          _ReceiptRow(label: 'Quantité totale', value: '$totalOeufs œufs'),
                          const SizedBox(height: 4),
                          _ReceiptRow(label: 'Sous-total', value: _formatFcfa(sousTotal)),
                          if (remise > 0) ...[
                            const SizedBox(height: 4),
                            _ReceiptRow(
                              label: 'Remise accordée',
                              value: '- ${_formatFcfa(remise)}',
                              valueColor: AppTheme.accentAmber,
                            ),
                          ],
                          const Divider(height: 14),
                          _ReceiptRow(
                            label: 'Net à payer',
                            value: _formatFcfa(netAPayer),
                            isBold: true,
                            valueColor: AppTheme.primaryGreen,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: totalOeufs == 0
                            ? null
                            : () {
                                final paye = (int.tryParse(verseCtrl.text.trim()) ?? 0)
                                    .clamp(0, netAPayer);
                                final statut = paye >= netAPayer
                                    ? 'PAYEE'
                                    : paye == 0
                                        ? 'CREDIT'
                                        : 'PARTIELLE';

                                final clientParts = selectedClient.split(' (');
                                final nomClient = clientParts.first;
                                final catClient = clientParts.length > 1
                                    ? clientParts[1].replaceAll(')', '')
                                    : 'Client';

                                final now = TimeOfDay.now();
                                final hh = now.hour.toString().padLeft(2, '0');
                                final mm = now.minute.toString().padLeft(2, '0');
                                final facNum = 'FAC-2026-0${146 + _ventes.length}';

                                setState(() {
                                  _ventes.insert(
                                    0,
                                    _CommercialVente(
                                      numeroFacture: facNum,
                                      clientNom: nomClient,
                                      clientCategorie: catClient,
                                      dateLabel: 'Aujourd\'hui • $hh:$mm',
                                      isToday: true,
                                      cartons: cartons,
                                      alveoles: alveoles,
                                      unites: unites,
                                      remiseFcfa: remise,
                                      montantTotal: netAPayer,
                                      montantPaye: paye,
                                      modePaiement: modePaiement,
                                      statut: statut,
                                    ),
                                  );
                                });
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Facture $facNum enregistrée (${_formatFcfa(netAPayer)}).'),
                                    backgroundColor: AppTheme.primaryGreen,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              },
                        icon: const Icon(Icons.receipt_long_rounded),
                        label: const Text('Valider la vente & Facturer'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _openEncaisserModal(_CommercialVente vente) {
    final reste = vente.resteAPayer;
    final montantCtrl = TextEditingController(text: '$reste');
    String selectedMode = 'ESPECES';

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
                  'Encaisser • ${vente.numeroFacture}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  '${vente.clientNom} • Reste à payer : ${_formatFcfa(reste)}',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: montantCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Montant encaissé (FCFA)',
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedMode,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Mode d\'encaissement',
                    prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'ESPECES', child: Text('Espèces')),
                    DropdownMenuItem(value: 'MOBILE_MONEY', child: Text('Mobile Money')),
                    DropdownMenuItem(value: 'VIREMENT', child: Text('Virement bancaire')),
                  ],
                  onChanged: (v) {
                    if (v != null) setModalState(() => selectedMode = v);
                  },
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      final encaisse = int.tryParse(montantCtrl.text.trim()) ?? 0;
                      if (encaisse <= 0) return;

                      setState(() {
                        final idx = _ventes.indexWhere((v) => v.numeroFacture == vente.numeroFacture);
                        if (idx != -1) {
                          final nouveauPaye = (_ventes[idx].montantPaye + encaisse)
                              .clamp(0, _ventes[idx].montantTotal);
                          final nextStatut = nouveauPaye >= _ventes[idx].montantTotal
                              ? 'PAYEE'
                              : 'PARTIELLE';
                          _ventes[idx] = _ventes[idx].copyWith(
                            montantPaye: nouveauPaye,
                            modePaiement: selectedMode,
                            statut: nextStatut,
                          );
                        }
                      });
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Encaissement de ${_formatFcfa(encaisse)} enregistré.'),
                          backgroundColor: AppTheme.primaryGreen,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    icon: const Icon(Icons.check_circle_outline_rounded),
                    label: const Text('Confirmer l\'encaissement'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmCancelVente(_CommercialVente vente) async {
    final motifCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Annuler ${vente.numeroFacture} ?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Le stock de ${vente.totalOeufs} œufs sera automatiquement recrédité.',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: motifCtrl,
              decoration: const InputDecoration(
                labelText: 'Motif d\'annulation (obligatoire)',
                hintText: 'Ex : Commande annulée par le client',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Retour')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.dangerRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Annuler la vente'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() {
        final idx = _ventes.indexWhere((v) => v.numeroFacture == vente.numeroFacture);
        if (idx != -1) {
          _ventes[idx] = _ventes[idx].copyWith(
            statut: 'ANNULEE',
            motifAnnulation: motifCtrl.text.trim().isEmpty
                ? 'Annulée par le Commercial'
                : motifCtrl.text.trim(),
          );
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Facture ${vente.numeroFacture} annulée et stock d\'œufs recrédité.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _openFacturePdfPreview(_CommercialVente vente) {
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
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(Icons.picture_as_pdf_rounded, color: AppTheme.dangerRed, size: 26),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Facture ${vente.numeroFacture}',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          '${vente.clientNom} (${vente.clientCategorie})',
                          style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                        ),
                      ],
                    ),
                  ),
                  _StatusBadge(
                    label: _statutLabel(vente.statut),
                    color: _statutColor(vente.statut),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'PonteTrack • Facture Officielle',
                          style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.primaryGreen),
                        ),
                        Text(vente.dateLabel, style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600)),
                      ],
                    ),
                    const Divider(height: 18),
                    if (vente.cartons > 0)
                      _ReceiptRow(
                        label: '${vente.cartons} Carton(s) × ${_formatFcfa(_prixCarton)}',
                        value: _formatFcfa(vente.cartons * _prixCarton),
                      ),
                    if (vente.alveoles > 0) ...[
                      const SizedBox(height: 5),
                      _ReceiptRow(
                        label: '${vente.alveoles} Alvéole(s) × ${_formatFcfa(_prixAlveole)}',
                        value: _formatFcfa(vente.alveoles * _prixAlveole),
                      ),
                    ],
                    if (vente.unites > 0) ...[
                      const SizedBox(height: 5),
                      _ReceiptRow(
                        label: '${vente.unites} Unité(s) × ${_formatFcfa(_prixUnite)}',
                        value: _formatFcfa(vente.unites * _prixUnite),
                      ),
                    ],
                    if (vente.remiseFcfa > 0) ...[
                      const SizedBox(height: 5),
                      _ReceiptRow(
                        label: 'Remise commerciale',
                        value: '- ${_formatFcfa(vente.remiseFcfa)}',
                        valueColor: AppTheme.accentAmber,
                      ),
                    ],
                    const Divider(height: 18),
                    _ReceiptRow(
                      label: 'TOTAL NET',
                      value: _formatFcfa(vente.montantTotal),
                      isBold: true,
                      valueColor: AppTheme.primaryGreen,
                    ),
                    const SizedBox(height: 5),
                    _ReceiptRow(
                      label: 'Montant réglé (${_modeLabel(vente.modePaiement)})',
                      value: _formatFcfa(vente.montantPaye),
                    ),
                    if (vente.resteAPayer > 0 && vente.statut != 'ANNULEE') ...[
                      const SizedBox(height: 5),
                      _ReceiptRow(
                        label: 'Reste à payer',
                        value: _formatFcfa(vente.resteAPayer),
                        isBold: true,
                        valueColor: AppTheme.dangerRed,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Fermer'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Facture ${vente.numeroFacture}.pdf prête au partage (aperçu UI).'),
                            backgroundColor: AppTheme.primaryGreen,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      icon: const Icon(Icons.download_rounded, size: 18),
                      label: const Text('Ouvrir PDF'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activePeriodVentes = _scopedByPeriod.where((v) => v.statut != 'ANNULEE').toList();
    final totalCa = activePeriodVentes.fold<int>(0, (acc, v) => acc + v.montantTotal);
    final totalEncaisse = activePeriodVentes.fold<int>(0, (acc, v) => acc + v.montantPaye);
    final totalReste = activePeriodVentes.fold<int>(0, (acc, v) => acc + v.resteAPayer);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        // 1. Période rapide
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['Aujourd\'hui', '7 jours', 'Ce mois'].asMap().entries.map((e) {
              final selected = _periodIndex == e.key;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(e.value),
                  selected: selected,
                  selectedColor: AppTheme.primaryGreen,
                  checkmarkColor: Colors.white,
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : Colors.grey.shade800,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => setState(() => _periodIndex = e.key),
                ),
              );
            }).toList(),
          ),
        ),

        const SizedBox(height: 12),

        // 2. Carte Héro Ventes Commercial
        Container(
          padding: const EdgeInsets.all(18),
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Chiffre d\'affaires facturé',
                      style: TextStyle(color: Colors.white70, fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${activePeriodVentes.length} facture(s)',
                      style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                _formatFcfa(totalCa),
                style: const TextStyle(color: Colors.white, fontSize: 27, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _HeroStatBox(label: 'Encaissé', value: _formatFcfa(totalEncaisse)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _HeroStatBox(label: 'Reste crédit', value: _formatFcfa(totalReste)),
                  ),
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
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _openNewVenteModal,
                  icon: const Icon(Icons.add_shopping_cart_rounded),
                  label: const Text(
                    'Nouvelle vente',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // 3. Filtres statut paiement
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['Toutes', 'Payées', 'Partielles', 'Crédit', 'Annulées'].map((s) {
              final selected = _statusFilter == s;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(s),
                  selected: selected,
                  selectedColor: AppTheme.primaryGreen,
                  checkmarkColor: Colors.white,
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : Colors.grey.shade800,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                  onSelected: (_) => setState(() => _statusFilter = s),
                ),
              );
            }).toList(),
          ),
        ),

        const SizedBox(height: 12),

        // 4. Liste des factures
        if (_filteredVentes.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(Icons.receipt_long_outlined, size: 38, color: Colors.grey.shade400),
                  const SizedBox(height: 8),
                  const Text(
                    'Aucune vente dans ce filtre',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          )
        else
          for (final vente in _filteredVentes) ...[
            _VenteCard(
              vente: vente,
              statutLabel: _statutLabel(vente.statut),
              statutColor: _statutColor(vente.statut),
              modeLabel: _modeLabel(vente.modePaiement),
              formatFcfa: _formatFcfa,
              onPdf: () => _openFacturePdfPreview(vente),
              onEncaisser: (vente.statut == 'PARTIELLE' || vente.statut == 'CREDIT')
                  ? () => _openEncaisserModal(vente)
                  : null,
              onAnnuler: vente.statut != 'ANNULEE' ? () => _confirmCancelVente(vente) : null,
            ),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}

class _HeroStatBox extends StatelessWidget {
  const _HeroStatBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
          const SizedBox(height: 2),
          Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _FormatStepperRow extends StatelessWidget {
  const _FormatStepperRow({
    required this.label,
    required this.unitPriceLabel,
    required this.value,
    required this.onChanged,
    this.step = 1,
  });

  final String label;
  final String unitPriceLabel;
  final int value;
  final ValueChanged<int> onChanged;
  final int step;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F8F5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                Text(unitPriceLabel, style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600)),
              ],
            ),
          ),
          IconButton.filledTonal(
            visualDensity: VisualDensity.compact,
            onPressed: value >= step ? () => onChanged(value - step) : null,
            icon: const Icon(Icons.remove_rounded, size: 18),
          ),
          SizedBox(
            width: 38,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
          IconButton.filled(
            visualDensity: VisualDensity.compact,
            onPressed: () => onChanged(value + step),
            icon: const Icon(Icons.add_rounded, size: 18),
          ),
        ],
      ),
    );
  }
}

class _VenteCard extends StatelessWidget {
  const _VenteCard({
    required this.vente,
    required this.statutLabel,
    required this.statutColor,
    required this.modeLabel,
    required this.formatFcfa,
    required this.onPdf,
    this.onEncaisser,
    this.onAnnuler,
  });

  final _CommercialVente vente;
  final String statutLabel;
  final Color statutColor;
  final String modeLabel;
  final String Function(int) formatFcfa;
  final VoidCallback onPdf;
  final VoidCallback? onEncaisser;
  final VoidCallback? onAnnuler;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: statutColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.receipt_long_rounded, color: statutColor, size: 21),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${vente.clientNom} • ${vente.numeroFacture}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${vente.clientCategorie} • ${vente.dateLabel}',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                _StatusBadge(label: statutLabel, color: statutColor),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F8F5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          vente.resumeFormats,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '$modeLabel${vente.remiseFcfa > 0 ? " • Remise ${formatFcfa(vente.remiseFcfa)}" : ""}',
                          style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatFcfa(vente.montantTotal),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: vente.statut == 'ANNULEE' ? Colors.grey : AppTheme.primaryGreen,
                          decoration: vente.statut == 'ANNULEE' ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      if (vente.resteAPayer > 0 && vente.statut != 'ANNULEE')
                        Text(
                          'Reste : ${formatFcfa(vente.resteAPayer)}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.dangerRed,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (vente.motifAnnulation != null) ...[
              const SizedBox(height: 6),
              Text(
                'Motif : ${vente.motifAnnulation}',
                style: TextStyle(fontSize: 11.8, color: Colors.grey.shade700, fontStyle: FontStyle.italic),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onPdf,
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 17),
                    label: const Text('Facture'),
                  ),
                ),
                if (onEncaisser != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onEncaisser,
                      icon: const Icon(Icons.payments_outlined, size: 17),
                      label: const Text('Encaisser'),
                    ),
                  ),
                ],
                if (onAnnuler != null) ...[
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: 'Annuler la vente',
                    style: IconButton.styleFrom(
                      foregroundColor: AppTheme.dangerRed,
                      backgroundColor: AppTheme.dangerRed.withValues(alpha: 0.08),
                    ),
                    icon: const Icon(Icons.cancel_outlined, size: 20),
                    onPressed: onAnnuler,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: isBold ? 14 : 12.8,
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w500,
              color: Colors.black87,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isBold ? 15 : 13,
            fontWeight: isBold ? FontWeight.w900 : FontWeight.w700,
            color: valueColor ?? Colors.black87,
          ),
        ),
      ],
    );
  }
}

class _CommercialVente {
  const _CommercialVente({
    required this.numeroFacture,
    required this.clientNom,
    required this.clientCategorie,
    required this.dateLabel,
    required this.isToday,
    required this.cartons,
    required this.alveoles,
    required this.unites,
    required this.remiseFcfa,
    required this.montantTotal,
    required this.montantPaye,
    required this.modePaiement,
    required this.statut,
    this.motifAnnulation,
  });

  final String numeroFacture;
  final String clientNom;
  final String clientCategorie;
  final String dateLabel;
  final bool isToday;
  final int cartons;
  final int alveoles;
  final int unites;
  final int remiseFcfa;
  final int montantTotal;
  final int montantPaye;
  final String modePaiement;
  final String statut;
  final String? motifAnnulation;

  int get resteAPayer => (montantTotal - montantPaye).clamp(0, montantTotal);
  int get totalOeufs => cartons * 360 + alveoles * 30 + unites;

  String get resumeFormats {
    final parts = <String>[];
    if (cartons > 0) parts.add('$cartons carton(s)');
    if (alveoles > 0) parts.add('$alveoles alv.');
    if (unites > 0) parts.add('$unites u');
    return parts.isEmpty ? '0 œuf' : parts.join(' + ');
  }

  _CommercialVente copyWith({
    int? montantPaye,
    String? modePaiement,
    String? statut,
    String? motifAnnulation,
  }) {
    return _CommercialVente(
      numeroFacture: numeroFacture,
      clientNom: clientNom,
      clientCategorie: clientCategorie,
      dateLabel: dateLabel,
      isToday: isToday,
      cartons: cartons,
      alveoles: alveoles,
      unites: unites,
      remiseFcfa: remiseFcfa,
      montantTotal: montantTotal,
      montantPaye: montantPaye ?? this.montantPaye,
      modePaiement: modePaiement ?? this.modePaiement,
      statut: statut ?? this.statut,
      motifAnnulation: motifAnnulation ?? this.motifAnnulation,
    );
  }
}
