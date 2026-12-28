import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/success_popup.dart';
import '../../../../data/repositories/stock_repository.dart';
import '../../../../data/repositories/vente_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../../domain/models/sante_stocks_models.dart';
import '../../../../domain/models/vente_charge_models.dart';
import '../../auth/view_models/auth_view_model.dart';

/// Page 1 du Commercial : Ventes & Reçus PDF (100 % en Alvéoles de 30 œufs).
/// Interface ultra-simple et rapide : choix du client, nombre d'alvéoles avec gros boutons
/// -10 / -1 / +1 / +10, mode de paiement direct et calcul automatique du total.
class CommercialVentesTab extends StatefulWidget {
  const CommercialVentesTab({super.key});

  @override
  State<CommercialVentesTab> createState() => _CommercialVentesTabState();
}

class _CommercialVentesTabState extends State<CommercialVentesTab> {
  int _prixAlveole = 2500;
  bool _isLoading = false;
  bool _hasLoadedOnce = false;
  String? _error;

  List<ClientModel> _realClients = const [];

  static const _previewClients = [
    ClientModel(id: 1, fermeId: 1, nom: 'Supermarché Étoile', typeClient: 'GROSSISTE', encoursCredit: 0, actif: true),
    ClientModel(id: 2, fermeId: 1, nom: 'Dépôt Kaboré', typeClient: 'GROSSISTE', encoursCredit: 170000, actif: true),
    ClientModel(id: 3, fermeId: 1, nom: 'Boulangerie Le Soleil', typeClient: 'REVENDEUR', encoursCredit: 28000, actif: true),
    ClientModel(id: 4, fermeId: 1, nom: 'Mme Ouédraogo', typeClient: 'REVENDEUR', encoursCredit: 45000, actif: true),
    ClientModel(id: 5, fermeId: 1, nom: 'Client Comptoir', typeClient: 'PARTICULIER', encoursCredit: 0, actif: true),
  ];

  static const _modesPaiement = [
    'ESPECES',
    'MOBILE_MONEY',
    'VIREMENT',
    'CREDIT',
  ];

  int _periodIndex = 0; // 0: Aujourd'hui, 1: 7 jours, 2: Ce mois
  String _statusFilter = 'Toutes'; // Toutes | Payées | En partie | Impayées | Annulées

  final List<_CommercialVente> _ventes = [
    _CommercialVente(
      rawId: 1,
      numeroFacture: 'FAC-2026-0145',
      clientNom: 'Supermarché Étoile',
      clientCategorie: 'Grossiste',
      dateLabel: 'Aujourd\'hui • 14:20',
      isToday: true,
      alveoles: 60,
      remiseFcfa: 5000,
      montantTotal: 145000,
      montantPaye: 145000,
      modePaiement: 'MOBILE_MONEY',
      statut: 'PAYEE',
    ),
    _CommercialVente(
      rawId: 2,
      numeroFacture: 'FAC-2026-0144',
      clientNom: 'Boulangerie Le Soleil',
      clientCategorie: 'Revendeur',
      dateLabel: 'Aujourd\'hui • 10:45',
      isToday: true,
      alveoles: 28,
      remiseFcfa: 2000,
      montantTotal: 68000,
      montantPaye: 40000,
      modePaiement: 'ESPECES',
      statut: 'PARTIELLE',
    ),
    _CommercialVente(
      rawId: 3,
      numeroFacture: 'FAC-2026-0143',
      clientNom: 'Dépôt Kaboré',
      clientCategorie: 'Grossiste',
      dateLabel: 'Hier • 16:30',
      isToday: false,
      alveoles: 70,
      remiseFcfa: 5000,
      montantTotal: 170000,
      montantPaye: 0,
      modePaiement: 'CREDIT',
      statut: 'CREDIT',
    ),
    _CommercialVente(
      rawId: 4,
      numeroFacture: 'FAC-2026-0142',
      clientNom: 'Client Comptoir',
      clientCategorie: 'Particulier',
      dateLabel: 'Hier • 11:15',
      isToday: false,
      alveoles: 4,
      remiseFcfa: 0,
      montantTotal: 10000,
      montantPaye: 10000,
      modePaiement: 'ESPECES',
      statut: 'PAYEE',
    ),
    _CommercialVente(
      rawId: 5,
      numeroFacture: 'FAC-2026-0141',
      clientNom: 'Mme Ouédraogo',
      clientCategorie: 'Revendeur',
      dateLabel: '24/12 • 09:50',
      isToday: false,
      alveoles: 12,
      remiseFcfa: 0,
      montantTotal: 30000,
      montantPaye: 0,
      modePaiement: 'ESPECES',
      statut: 'ANNULEE',
      motifAnnulation: 'Erreur de quantité — remplacée par FAC-2026-0144',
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
      final stockRepo = context.read<StockRepository>();
      final results = await Future.wait<dynamic>([
        venteRepo.listVentes(fermeId),
        venteRepo.listClients(fermeId, inclureArchives: false),
        stockRepo.listStocksOeufs(fermeId).catchError((_) => <StockOeufModel>[]),
      ]);

      final ventes = results[0] as List<VenteModel>;
      final clients = results[1] as List<ClientModel>;
      final stocks = results[2] as List<StockOeufModel>;

      final clientById = {for (final c in clients) c.id: c};
      final comm = stocks.where((s) => s.categorie == 'COMMERCIALISABLE').firstOrNull;
      final now = DateTime.now();

      String catLabel(String type) => switch (type) {
            'GROSSISTE' => 'Grossiste',
            'REVENDEUR' => 'Revendeur',
            _ => 'Particulier',
          };

      final mapped = ventes.map((v) {
        final dt = v.dateVente != null ? DateTime.tryParse(v.dateVente!)?.toLocal() : null;
        final isToday = dt != null &&
            dt.year == now.year &&
            dt.month == now.month &&
            dt.day == now.day;
        final cl = clientById[v.clientId];
        return _CommercialVente(
          rawId: v.id,
          numeroFacture: v.numeroFacture,
          clientNom: v.clientNom,
          clientCategorie: cl != null ? catLabel(cl.typeClient) : 'Client',
          dateLabel: formatInstantShortFr(v.dateVente),
          isToday: isToday,
          alveoles: v.totalAlveoles,
          remiseFcfa: v.remise.round(),
          montantTotal: v.montantNet.round(),
          montantPaye: v.montantPaye.round(),
          modePaiement: v.lastModePaiement,
          statut: v.statut,
        );
      }).toList();

      if (!mounted) return;
      setState(() {
        _realClients = clients;
        if (comm != null && comm.prixAlveole30 > 0) {
          _prixAlveole = comm.prixAlveole30.round();
        }
        _ventes
          ..clear()
          ..addAll(mapped);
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
      'En partie' => base.where((v) => v.statut == 'PARTIELLE').toList(),
      'Impayées' => base.where((v) => v.statut == 'CREDIT').toList(),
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
      'VIREMENT' => 'Virement',
      'CREDIT' => 'À crédit',
      _ => mode,
    };
  }

  static String _statutLabel(String statut) {
    return switch (statut) {
      'PAYEE' => 'Payée ✓',
      'PARTIELLE' => 'En partie',
      'CREDIT' => 'Impayée',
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
    final authVm = context.read<AuthViewModel>();
    final availableClients = authVm.isPreviewMode ? _previewClients : _realClients;
    if (availableClients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ajoutez d\'abord au moins un client dans l\'onglet Clients.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    ClientModel selectedClient = availableClients.first;
    int alveoles = 10;
    String modePaiement = 'ESPECES';
    final remiseCtrl = TextEditingController(text: '0');
    final verseCtrl = TextEditingController(text: '${10 * _prixAlveole}');
    bool verseTouched = false;
    bool saving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final sousTotal = alveoles * _prixAlveole;
          final remise = (int.tryParse(remiseCtrl.text.trim()) ?? 0).clamp(0, sousTotal);
          final netAPayer = (sousTotal - remise).clamp(0, 999999999);

          void syncVerseAuto() {
            if (!verseTouched) {
              verseCtrl.text = modePaiement == 'CREDIT' ? '0' : '$netAPayer';
            }
          }

          void updateAlveoles(int nextVal) {
            setModalState(() {
              alveoles = nextVal.clamp(0, 5000);
              final nextSousTotal = alveoles * _prixAlveole;
              final nextRemise = (int.tryParse(remiseCtrl.text.trim()) ?? 0).clamp(0, nextSousTotal);
              final nextNet = (nextSousTotal - nextRemise).clamp(0, 999999999);
              if (!verseTouched) {
                verseCtrl.text = modePaiement == 'CREDIT' ? '0' : '$nextNet';
              }
            });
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
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Prix officiel : ${_formatFcfa(_prixAlveole)} par alvéole (30 œufs)',
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<int>(
                      initialValue: selectedClient.id,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Qui achète ? (Client)',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      items: availableClients
                          .map(
                            (c) => DropdownMenuItem(
                              value: c.id,
                              child: Text(
                                '${c.nom} (${c.typeClient})',
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setModalState(
                            () => selectedClient = availableClients.firstWhere((c) => c.id == v),
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 16),

                    // Gros bloc unique Nombre d'alvéoles
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF6F8F5),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFE0EAE0)),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'Nombre d\'alvéoles',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$alveoles',
                            style: const TextStyle(
                              fontSize: 44,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.primaryGreen,
                              height: 1.05,
                            ),
                          ),
                          Text(
                            'alvéole(s)  •  ${alveoles * 30} œufs',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade700,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _AlvStepBtn(
                                  label: '-10',
                                  isAdd: false,
                                  onTap: () => updateAlveoles(alveoles - 10),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _AlvStepBtn(
                                  label: '-1',
                                  isAdd: false,
                                  onTap: () => updateAlveoles(alveoles - 1),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _AlvStepBtn(
                                  label: '+1',
                                  isAdd: true,
                                  onTap: () => updateAlveoles(alveoles + 1),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _AlvStepBtn(
                                  label: '+10',
                                  isAdd: true,
                                  onTap: () => updateAlveoles(alveoles + 10),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),
                    const Text(
                      'Comment paie le client ?',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _modesPaiement.map((m) {
                        final selected = modePaiement == m;
                        final chipColor = m == 'CREDIT' ? AppTheme.dangerRed : AppTheme.primaryGreen;
                        return ChoiceChip(
                          label: Text(_modeLabel(m)),
                          selected: selected,
                          selectedColor: chipColor,
                          checkmarkColor: Colors.white,
                          backgroundColor: Colors.white,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : Colors.black87,
                            fontWeight: FontWeight.w700,
                          ),
                          onSelected: (_) {
                            setModalState(() {
                              modePaiement = m;
                              verseTouched = false;
                              verseCtrl.text = m == 'CREDIT' ? '0' : '$netAPayer';
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: verseCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Argent reçu (FCFA)',
                              prefixIcon: Icon(Icons.payments_outlined),
                            ),
                            onChanged: (_) => setModalState(() => verseTouched = true),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: remiseCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Réduction (FCFA)',
                              prefixIcon: Icon(Icons.discount_outlined),
                            ),
                            onChanged: (_) => setModalState(() => syncVerseAuto()),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Encadré récapitulatif en direct
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceTint,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          _ReceiptRow(
                            label: '$alveoles alvéole(s) × ${_formatFcfa(_prixAlveole)}',
                            value: _formatFcfa(sousTotal),
                          ),
                          if (remise > 0) ...[
                            const SizedBox(height: 4),
                            _ReceiptRow(
                              label: 'Réduction',
                              value: '- ${_formatFcfa(remise)}',
                              valueColor: AppTheme.accentAmber,
                            ),
                          ],
                          const Divider(height: 14),
                          _ReceiptRow(
                            label: 'Total à payer',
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
                        onPressed: (alveoles == 0 || saving)
                            ? null
                            : () async {
                                final paye = (int.tryParse(verseCtrl.text.trim()) ?? 0)
                                    .clamp(0, netAPayer);
                                String facNum;

                                if (authVm.isPreviewMode) {
                                  final statut = paye >= netAPayer
                                      ? 'PAYEE'
                                      : paye == 0
                                          ? 'CREDIT'
                                          : 'PARTIELLE';
                                  final now = TimeOfDay.now();
                                  final hh = now.hour.toString().padLeft(2, '0');
                                  final mm = now.minute.toString().padLeft(2, '0');
                                  facNum = 'FAC-2026-0${146 + _ventes.length}';

                                  setState(() {
                                    _ventes.insert(
                                      0,
                                      _CommercialVente(
                                        rawId: _ventes.length + 10,
                                        numeroFacture: facNum,
                                        clientNom: selectedClient.nom,
                                        clientCategorie: selectedClient.typeClient,
                                        dateLabel: 'Aujourd\'hui • $hh:$mm',
                                        isToday: true,
                                        alveoles: alveoles,
                                        remiseFcfa: remise,
                                        montantTotal: netAPayer,
                                        montantPaye: paye,
                                        modePaiement: modePaiement,
                                        statut: statut,
                                      ),
                                    );
                                  });
                                  Navigator.pop(ctx);
                                } else {
                                  final fermeId = authVm.activeFerme?.id;
                                  if (fermeId == null) return;
                                  setModalState(() => saving = true);
                                  try {
                                    final created =
                                        await context.read<VenteRepository>().createVenteAlveoles(
                                              fermeId,
                                              clientId: selectedClient.id,
                                              nbAlveoles: alveoles,
                                              prixAlveole: _prixAlveole.toDouble(),
                                              remise: remise.toDouble(),
                                              montantPayeInitial: paye.toDouble(),
                                              modePaiement: modePaiement,
                                            );
                                    facNum = created.numeroFacture;
                                    if (!ctx.mounted) return;
                                    Navigator.pop(ctx);
                                    _loadRealData();
                                  } on ApiFailure catch (e) {
                                    if (!ctx.mounted) return;
                                    setModalState(() => saving = false);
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
                                  title: 'Vente enregistrée !',
                                  subtitle: '${selectedClient.nom} • $facNum',
                                  highlight: '$alveoles alvéole(s) • ${_formatFcfa(netAPayer)}',
                                  details: paye >= netAPayer
                                      ? 'Réglé en totalité (${_modeLabel(modePaiement)})'
                                      : 'Reçu : ${_formatFcfa(paye)} • Reste : ${_formatFcfa(netAPayer - paye)}',
                                  icon: Icons.receipt_long_rounded,
                                );
                              },
                        icon: const Icon(Icons.check_circle_rounded),
                        label: Text(saving ? 'Enregistrement...' : 'Valider la vente'),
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
                  'Encaisser • ${vente.clientNom}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  '${vente.numeroFacture} • Reste à payer : ${_formatFcfa(reste)}',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: montantCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Argent reçu (FCFA)',
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: const [
                    ('ESPECES', 'Espèces'),
                    ('MOBILE_MONEY', 'Mobile Money'),
                    ('VIREMENT', 'Virement'),
                  ].map((entry) {
                    final active = selectedMode == entry.$1;
                    return ChoiceChip(
                      label: Text(entry.$2),
                      selected: active,
                      selectedColor: AppTheme.primaryGreen,
                      checkmarkColor: Colors.white,
                      backgroundColor: Colors.white,
                      labelStyle: TextStyle(
                        color: active ? Colors.white : Colors.black87,
                        fontWeight: FontWeight.w700,
                      ),
                      onSelected: (_) => setModalState(() => selectedMode = entry.$1),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () async {
                      final encaisse = int.tryParse(montantCtrl.text.trim()) ?? 0;
                      if (encaisse <= 0) return;

                      final authVm = context.read<AuthViewModel>();
                      if (authVm.isPreviewMode) {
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
                      } else {
                        final fermeId = authVm.activeFerme?.id;
                        if (fermeId == null) return;
                        try {
                          await context.read<VenteRepository>().enregistrerPaiement(
                                fermeId,
                                vente.rawId,
                                montant: encaisse.toDouble(),
                                modePaiement: selectedMode,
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
                        title: 'Encaissement reçu !',
                        subtitle: '${vente.clientNom} • ${vente.numeroFacture}',
                        highlight: '+ ${_formatFcfa(encaisse)}',
                        details: 'Mode : ${_modeLabel(selectedMode)}',
                        icon: Icons.payments_rounded,
                      );
                    },
                    icon: const Icon(Icons.check_circle_outline_rounded),
                    label: const Text('Confirmer le paiement'),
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
              'Les ${vente.alveoles} alvéole(s) seront remises dans le stock.',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: motifCtrl,
              decoration: const InputDecoration(
                labelText: 'Pourquoi annuler ?',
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
      final motif = motifCtrl.text.trim().isEmpty
          ? 'Annulée par le Commercial'
          : motifCtrl.text.trim();
      final authVm = context.read<AuthViewModel>();
      if (authVm.isPreviewMode) {
        setState(() {
          final idx = _ventes.indexWhere((v) => v.numeroFacture == vente.numeroFacture);
          if (idx != -1) {
            _ventes[idx] = _ventes[idx].copyWith(
              statut: 'ANNULEE',
              motifAnnulation: motif,
            );
          }
        });
      } else {
        final fermeId = authVm.activeFerme?.id;
        if (fermeId == null) return;
        try {
          await context.read<VenteRepository>().annulerVente(fermeId, vente.rawId, motif: motif);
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
        title: 'Vente annulée',
        subtitle: '${vente.clientNom} • ${vente.numeroFacture}',
        highlight: '+${vente.alveoles} alvéole(s) remises en stock',
        icon: Icons.cancel_rounded,
        color: AppTheme.dangerRed,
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
                          'Reçu ${vente.numeroFacture}',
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
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'PonteTrack • Reçu de vente',
                          style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.primaryGreen),
                        ),
                        Text(vente.dateLabel, style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600)),
                      ],
                    ),
                    const Divider(height: 18),
                    _ReceiptRow(
                      label: '${vente.alveoles} Alvéole(s) × ${_formatFcfa(_prixAlveole)}',
                      value: _formatFcfa(vente.alveoles * _prixAlveole),
                    ),
                    if (vente.remiseFcfa > 0) ...[
                      const SizedBox(height: 5),
                      _ReceiptRow(
                        label: 'Réduction',
                        value: '- ${_formatFcfa(vente.remiseFcfa)}',
                        valueColor: AppTheme.accentAmber,
                      ),
                    ],
                    const Divider(height: 18),
                    _ReceiptRow(
                      label: 'TOTAL À PAYER',
                      value: _formatFcfa(vente.montantTotal),
                      isBold: true,
                      valueColor: AppTheme.primaryGreen,
                    ),
                    const SizedBox(height: 5),
                    _ReceiptRow(
                      label: 'Payé (${_modeLabel(vente.modePaiement)})',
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
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 46)),
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Fermer'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 46)),
                      onPressed: () async {
                        final authVm = context.read<AuthViewModel>();
                        Navigator.pop(ctx);
                        if (authVm.isPreviewMode) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Reçu ${vente.numeroFacture}.pdf prêt à partager (aperçu UI).'),
                              backgroundColor: AppTheme.primaryGreen,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                          return;
                        }
                        final fermeId = authVm.activeFerme?.id;
                        if (fermeId == null) return;
                        try {
                          await context.read<VenteRepository>().openFacturePdf(
                                fermeId,
                                vente.rawId,
                                numeroFacture: vente.numeroFacture,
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
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final activePeriodVentes = _scopedByPeriod.where((v) => v.statut != 'ANNULEE').toList();
    final totalCa = activePeriodVentes.fold<int>(0, (acc, v) => acc + v.montantTotal);
    final totalEncaisse = activePeriodVentes.fold<int>(0, (acc, v) => acc + v.montantPaye);
    final totalReste = activePeriodVentes.fold<int>(0, (acc, v) => acc + v.resteAPayer);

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
            borderRadius: BorderRadius.circular(22),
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
                      'Total vendu',
                      style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${activePeriodVentes.length} vente(s)',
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
                    child: _HeroStatBox(label: 'Argent reçu', value: _formatFcfa(totalEncaisse)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _HeroStatBox(label: 'Reste à payer', value: _formatFcfa(totalReste)),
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
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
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
            children: ['Toutes', 'Payées', 'En partie', 'Impayées', 'Annulées'].map((s) {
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

        // 4. Liste des ventes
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
      ),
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

class _AlvStepBtn extends StatelessWidget {
  const _AlvStepBtn({
    required this.label,
    required this.isAdd,
    required this.onTap,
  });

  final String label;
  final bool isAdd;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isAdd ? AppTheme.primaryGreen : AppTheme.surfaceTint,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: isAdd ? Colors.white : AppTheme.primaryGreen,
          ),
        ),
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
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F8F5),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${vente.alveoles} alvéole(s)',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          '$modeLabel${vente.remiseFcfa > 0 ? " • Réduction ${formatFcfa(vente.remiseFcfa)}" : ""}',
                          style: TextStyle(fontSize: 11.8, color: Colors.grey.shade600),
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
                          fontSize: 15.5,
                          fontWeight: FontWeight.w900,
                          color: vente.statut == 'ANNULEE' ? Colors.grey : AppTheme.primaryGreen,
                          decoration: vente.statut == 'ANNULEE' ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      if (vente.resteAPayer > 0 && vente.statut != 'ANNULEE')
                        Text(
                          'Reste : ${formatFcfa(vente.resteAPayer)}',
                          style: const TextStyle(
                            fontSize: 11.8,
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
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)),
                    onPressed: onPdf,
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 17),
                    label: const Text('Reçu PDF'),
                  ),
                ),
                if (onEncaisser != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 42)),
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
    required this.rawId,
    required this.numeroFacture,
    required this.clientNom,
    required this.clientCategorie,
    required this.dateLabel,
    required this.isToday,
    required this.alveoles,
    required this.remiseFcfa,
    required this.montantTotal,
    required this.montantPaye,
    required this.modePaiement,
    required this.statut,
    this.motifAnnulation,
  });

  final int rawId;
  final String numeroFacture;
  final String clientNom;
  final String clientCategorie;
  final String dateLabel;
  final bool isToday;
  final int alveoles;
  final int remiseFcfa;
  final int montantTotal;
  final int montantPaye;
  final String modePaiement;
  final String statut;
  final String? motifAnnulation;

  int get resteAPayer => (montantTotal - montantPaye).clamp(0, montantTotal);

  _CommercialVente copyWith({
    int? montantPaye,
    String? modePaiement,
    String? statut,
    String? motifAnnulation,
  }) {
    return _CommercialVente(
      rawId: rawId,
      numeroFacture: numeroFacture,
      clientNom: clientNom,
      clientCategorie: clientCategorie,
      dateLabel: dateLabel,
      isToday: isToday,
      alveoles: alveoles,
      remiseFcfa: remiseFcfa,
      montantTotal: montantTotal,
      montantPaye: montantPaye ?? this.montantPaye,
      modePaiement: modePaiement ?? this.modePaiement,
      statut: statut ?? this.statut,
      motifAnnulation: motifAnnulation ?? this.motifAnnulation,
    );
  }
}
