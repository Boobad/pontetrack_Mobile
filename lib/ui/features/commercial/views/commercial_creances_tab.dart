import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/success_popup.dart';
import '../../../../data/repositories/vente_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../../domain/models/sante_stocks_models.dart';
import '../../../../domain/models/vente_charge_models.dart';
import '../../auth/view_models/auth_view_model.dart';

/// Page 3 du Commercial : Suivi des Créances, Relances Clients & Encaissements.
/// Permet de visualiser les factures à crédit ou partiellement réglées, suivre les retards,
/// envoyer une relance pré-remplie au client et encaisser un règlement partiel ou total.
class CommercialCreancesTab extends StatefulWidget {
  const CommercialCreancesTab({super.key});

  @override
  State<CommercialCreancesTab> createState() => _CommercialCreancesTabState();
}

class _CommercialCreancesTabState extends State<CommercialCreancesTab> {
  String _filter = 'Toutes'; // Toutes | En retard | Partielles | Soldées
  bool _isLoading = false;
  bool _hasLoadedOnce = false;
  String? _error;

  final List<_CreanceItem> _creances = [
    _CreanceItem(
      venteId: 3,
      numeroFacture: 'FAC-2026-0143',
      clientNom: 'Dépôt Kaboré',
      clientCategorie: 'Grossiste',
      telephone: '+226 78 44 10 23',
      dateVente: '15/12/2026',
      joursRetard: 12,
      montantTotal: 170000,
      montantPaye: 0,
      derniereRelance: 'Il y a 3 jours (WhatsApp)',
    ),
    _CreanceItem(
      venteId: 2,
      numeroFacture: 'FAC-2026-0144',
      clientNom: 'Boulangerie Le Soleil',
      clientCategorie: 'Revendeur',
      telephone: '+226 76 31 88 04',
      dateVente: 'Aujourd\'hui',
      joursRetard: 0,
      montantTotal: 68000,
      montantPaye: 40000,
      derniereRelance: null,
    ),
    _CreanceItem(
      venteId: 6,
      numeroFacture: 'FAC-2026-0136',
      clientNom: 'Mme Ouédraogo',
      clientCategorie: 'Revendeur',
      telephone: '+226 71 05 92 60',
      dateVente: '18/12/2026',
      joursRetard: 9,
      montantTotal: 75000,
      montantPaye: 30000,
      derniereRelance: 'Hier (Appel)',
    ),
  ];

  final List<_EncaissementLog> _encaissements = [
    const _EncaissementLog(
      clientNom: 'Supermarché Étoile',
      numeroFacture: 'FAC-2026-0145',
      mode: 'Mobile Money',
      dateLabel: 'Aujourd\'hui • 14:20',
      montant: 145000,
    ),
    const _EncaissementLog(
      clientNom: 'Boulangerie Le Soleil',
      numeroFacture: 'FAC-2026-0144',
      mode: 'Espèces',
      dateLabel: 'Aujourd\'hui • 10:45',
      montant: 40000,
    ),
    const _EncaissementLog(
      clientNom: 'Mme Ouédraogo',
      numeroFacture: 'FAC-2026-0136',
      mode: 'Mobile Money',
      dateLabel: '22/12 • 16:10',
      montant: 30000,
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
        repo.listVentes(fermeId),
        repo.listClients(fermeId, inclureArchives: true),
      ]);

      final ventes = results[0] as List<VenteModel>;
      final clients = results[1] as List<ClientModel>;
      final clientById = {for (final c in clients) c.id: c};
      final now = DateTime.now();

      final creanceItems = <_CreanceItem>[];
      final logs = <({String sortKey, _EncaissementLog log})>[];

      for (final v in ventes) {
        if (v.statut == 'ANNULEE') continue;
        final cl = clientById[v.clientId];
        final dt = v.dateVente != null ? DateTime.tryParse(v.dateVente!)?.toLocal() : null;
        final retard = dt != null ? now.difference(dt).inDays.clamp(0, 9999) : 0;

        creanceItems.add(
          _CreanceItem(
            venteId: v.id,
            numeroFacture: v.numeroFacture,
            clientNom: v.clientNom,
            clientCategorie: cl?.typeClient ?? 'Client',
            telephone: cl?.telephone ?? 'Non renseigné',
            dateVente: formatInstantShortFr(v.dateVente),
            joursRetard: retard,
            montantTotal: v.montantNet.round(),
            montantPaye: v.montantPaye.round(),
          ),
        );

        for (final p in v.paiements) {
          final modeText = switch (p.modePaiement) {
            'MOBILE_MONEY' => 'Mobile Money',
            'VIREMENT' => 'Virement',
            _ => 'Espèces',
          };
          logs.add((
            sortKey: p.datePaiement ?? '',
            log: _EncaissementLog(
              clientNom: v.clientNom,
              numeroFacture: v.numeroFacture,
              mode: modeText,
              dateLabel: formatInstantShortFr(p.datePaiement),
              montant: p.montant.round(),
            ),
          ));
        }
      }
      logs.sort((a, b) => b.sortKey.compareTo(a.sortKey));

      if (!mounted) return;
      setState(() {
        _creances
          ..clear()
          ..addAll(creanceItems);
        _encaissements
          ..clear()
          ..addAll(logs.take(15).map((e) => e.log));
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

  List<_CreanceItem> get _filteredCreances {
    return switch (_filter) {
      'En retard' => _creances.where((c) => !c.isSoldee && c.joursRetard > 7).toList(),
      'Partielles' =>
        _creances.where((c) => !c.isSoldee && c.montantPaye > 0).toList(),
      'Soldées' => _creances.where((c) => c.isSoldee).toList(),
      _ => _creances.where((c) => !c.isSoldee).toList(),
    };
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

  void _openEncaisserModal(_CreanceItem item) {
    final reste = item.resteAPayer;
    final montantCtrl = TextEditingController(text: '$reste');
    final refCtrl = TextEditingController();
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
                    'Encaisser • ${item.clientNom}',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${item.numeroFacture} • Reste dû : ${_formatFcfa(reste)}',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 12),
                  // Boutons raccourcis montant
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 42),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          onPressed: () {
                            final half = (reste / 2).round();
                            setModalState(() => montantCtrl.text = '$half');
                          },
                          child: const Text('La moitié', style: TextStyle(fontSize: 13.5)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.tonal(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.surfaceTint,
                            foregroundColor: AppTheme.primaryGreen,
                            minimumSize: const Size(0, 42),
                          ),
                          onPressed: () {
                            setModalState(() => montantCtrl.text = '$reste');
                          },
                          child: const Text('Tout payer', style: TextStyle(fontSize: 13.5)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: montantCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Montant encaissé (FCFA)',
                      prefixIcon: Icon(Icons.payments_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Comment paie le client ?',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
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
                  const SizedBox(height: 12),
                  TextField(
                    controller: refCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Référence reçu / transaction (optionnel)',
                      hintText: 'Ex : OM-2026-9941',
                      prefixIcon: Icon(Icons.tag_rounded),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () async {
                        final verse = int.tryParse(montantCtrl.text.trim()) ?? 0;
                        if (verse <= 0) return;

                        final authVm = context.read<AuthViewModel>();
                        if (authVm.isPreviewMode) {
                          final modeText = switch (selectedMode) {
                            'MOBILE_MONEY' => 'Mobile Money',
                            'VIREMENT' => 'Virement',
                            _ => 'Espèces',
                          };
                          final now = TimeOfDay.now();
                          final hh = now.hour.toString().padLeft(2, '0');
                          final mm = now.minute.toString().padLeft(2, '0');

                          setState(() {
                            final idx = _creances.indexWhere(
                              (c) => c.numeroFacture == item.numeroFacture,
                            );
                            if (idx != -1) {
                              final nextPaye = (_creances[idx].montantPaye + verse)
                                  .clamp(0, _creances[idx].montantTotal);
                              _creances[idx] = _creances[idx].copyWith(montantPaye: nextPaye);
                            }
                            _encaissements.insert(
                              0,
                              _EncaissementLog(
                                clientNom: item.clientNom,
                                numeroFacture: item.numeroFacture,
                                mode: modeText,
                                dateLabel: 'Aujourd\'hui • $hh:$mm',
                                montant: verse.clamp(0, reste),
                              ),
                            );
                          });
                          Navigator.pop(ctx);
                        } else {
                          final fermeId = authVm.activeFerme?.id;
                          if (fermeId == null) return;
                          try {
                            await context.read<VenteRepository>().enregistrerPaiement(
                                  fermeId,
                                  item.venteId,
                                  montant: verse.toDouble(),
                                  modePaiement: selectedMode,
                                  referenceTransaction: refCtrl.text.trim(),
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
                          title: 'Paiement encaissé !',
                          subtitle: '${item.clientNom} • ${item.numeroFacture}',
                          highlight: '+ ${_formatFcfa(verse.clamp(0, reste))}',
                          details: verse >= reste
                              ? 'Impayé totalement soldé ✓'
                              : 'Reste à payer : ${_formatFcfa(reste - verse)}',
                          icon: Icons.payments_rounded,
                        );
                      },
                      icon: const Icon(Icons.check_circle_outline_rounded),
                      label: const Text('Enregistrer l\'encaissement'),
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

  void _openRelanceModal(_CreanceItem item) {
    final msg =
        'Bonjour ${item.clientNom}, sauf erreur de notre part, la facture ${item.numeroFacture} '
        'présente un solde restant de ${_formatFcfa(item.resteAPayer)}. '
        'Merci de bien vouloir procéder au règlement. — Ferme Avicole PonteTrack.';

    void recordRelance(String canal) {
      setState(() {
        final idx = _creances.indexWhere((c) => c.numeroFacture == item.numeroFacture);
        if (idx != -1) {
          _creances[idx] = _creances[idx].copyWith(
            derniereRelance: 'À l\'instant ($canal)',
          );
        }
      });
      Navigator.pop(context);
      showSuccessPopup(
        context,
        title: 'Rappel envoyé !',
        subtitle: '${item.clientNom} (${item.telephone})',
        highlight: 'Relance par $canal',
        details: 'Solde rappelé : ${_formatFcfa(item.resteAPayer)}',
        icon: Icons.send_rounded,
        color: AppTheme.infoBlue,
      );
    }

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
              Text(
                'Envoyer un rappel à ${item.clientNom}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              Text(
                '${item.telephone} • Reste dû : ${_formatFcfa(item.resteAPayer)}',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F8F5),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Text(
                  msg,
                  style: const TextStyle(fontSize: 13, height: 1.4),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                      onPressed: () => recordRelance('SMS'),
                      icon: const Icon(Icons.sms_outlined, size: 18),
                      label: const Text('SMS'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                      onPressed: () => recordRelance('WhatsApp'),
                      icon: const Icon(Icons.chat_outlined, size: 18),
                      label: const Text('WhatsApp'),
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

    final openCreances = _creances.where((c) => !c.isSoldee).toList();
    final totalARecouvrer = openCreances.fold<int>(0, (acc, c) => acc + c.resteAPayer);
    final totalEnRetard = openCreances
        .where((c) => c.joursRetard > 7)
        .fold<int>(0, (acc, c) => acc + c.resteAPayer);
    final totalEncaisseRecents = _encaissements.fold<int>(0, (acc, e) => acc + e.montant);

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
        // 1. Carte Héro Créances
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: totalARecouvrer > 0
                  ? [const Color(0xFF9A3412), const Color(0xFFD97706)]
                  : [AppTheme.primaryGreen, AppTheme.primaryLight],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: (totalARecouvrer > 0 ? const Color(0xFFD97706) : AppTheme.primaryGreen)
                    .withValues(alpha: 0.28),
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
                      'Argent à récupérer (Impayés)',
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
                      '${openCreances.length} impayé(s)',
                      style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                _formatFcfa(totalARecouvrer),
                style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _HeroMiniStat(
                      label: 'En retard (> 7 j)',
                      value: _formatFcfa(totalEnRetard),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _HeroMiniStat(
                      label: 'Déjà reçu',
                      value: _formatFcfa(totalEncaisseRecents),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // 2. Filtres créances
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['Toutes', 'En retard', 'Partielles', 'Soldées'].map((f) {
              final selected = _filter == f;
              final chipColor = f == 'En retard' ? AppTheme.dangerRed : AppTheme.primaryGreen;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(f),
                  selected: selected,
                  selectedColor: chipColor,
                  checkmarkColor: Colors.white,
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : Colors.grey.shade800,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                  onSelected: (_) => setState(() => _filter = f),
                ),
              );
            }).toList(),
          ),
        ),

        const SizedBox(height: 12),

        // 3. Liste des créances
        if (_filteredCreances.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const CircleAvatar(
                    radius: 26,
                    backgroundColor: AppTheme.surfaceTint,
                    child: Icon(Icons.verified_rounded, color: AppTheme.primaryGreen, size: 28),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Aucune créance dans cette vue',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tous les règlements correspondants sont à jour.',
                    style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          )
        else
          for (final item in _filteredCreances) ...[
            _CreanceCard(
              item: item,
              formatFcfa: _formatFcfa,
              onRelancer: item.isSoldee ? null : () => _openRelanceModal(item),
              onEncaisser: item.isSoldee ? null : () => _openEncaisserModal(item),
            ),
            const SizedBox(height: 12),
          ],

        const SizedBox(height: 8),

        // 4. Historique des derniers encaissements
        const Text(
          'Derniers paiements reçus',
          style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),

        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < _encaissements.length; i++) ...[
                ListTile(
                  dense: true,
                  leading: CircleAvatar(
                    radius: 18,
                    backgroundColor: AppTheme.primaryGreen.withValues(alpha: 0.12),
                    child: const Icon(Icons.south_west_rounded, size: 18, color: AppTheme.primaryGreen),
                  ),
                  title: Text(
                    _encaissements[i].clientNom,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  subtitle: Text(
                    '${_encaissements[i].numeroFacture} • ${_encaissements[i].mode} • ${_encaissements[i].dateLabel}',
                    style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                  ),
                  trailing: Text(
                    '+${_formatFcfa(_encaissements[i].montant)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                ),
                if (i < _encaissements.length - 1) const Divider(height: 1, indent: 16, endIndent: 16),
              ],
            ],
          ),
        ),
      ],
      ),
    );
  }
}

class _HeroMiniStat extends StatelessWidget {
  const _HeroMiniStat({required this.label, required this.value});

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

class _CreanceCard extends StatelessWidget {
  const _CreanceCard({
    required this.item,
    required this.formatFcfa,
    this.onRelancer,
    this.onEncaisser,
  });

  final _CreanceItem item;
  final String Function(int) formatFcfa;
  final VoidCallback? onRelancer;
  final VoidCallback? onEncaisser;

  @override
  Widget build(BuildContext context) {
    final isLate = !item.isSoldee && item.joursRetard > 7;
    final badgeColor = item.isSoldee
        ? AppTheme.primaryGreen
        : isLate
            ? AppTheme.dangerRed
            : AppTheme.accentAmber;
    final badgeText = item.isSoldee
        ? 'Soldée'
        : isLate
            ? 'Retard ${item.joursRetard} j'
            : 'En cours';

    final ratio = item.montantTotal <= 0
        ? 1.0
        : (item.montantPaye / item.montantTotal).clamp(0.0, 1.0);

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
                    color: badgeColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.account_balance_wallet_outlined, color: badgeColor, size: 21),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.clientNom,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        '${item.numeroFacture} • ${item.dateVente} • ${item.clientCategorie}',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    badgeText,
                    style: TextStyle(color: badgeColor, fontSize: 11, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Payé : ${formatFcfa(item.montantPaye)} / ${formatFcfa(item.montantTotal)}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700, fontWeight: FontWeight.w600),
                ),
                Text(
                  item.isSoldee ? '0 FCFA' : 'Reste : ${formatFcfa(item.resteAPayer)}',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: item.isSoldee ? AppTheme.primaryGreen : AppTheme.dangerRed,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 7,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation<Color>(
                  item.isSoldee ? AppTheme.primaryGreen : AppTheme.accentAmber,
                ),
              ),
            ),
            if (item.derniereRelance != null) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(Icons.history_rounded, size: 14, color: Colors.grey.shade600),
                  const SizedBox(width: 4),
                  Text(
                    'Dernière relance : ${item.derniereRelance}',
                    style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ],
            if (onRelancer != null && onEncaisser != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)),
                      onPressed: onRelancer,
                      icon: const Icon(Icons.notifications_active_outlined, size: 17),
                      label: const Text('Relancer'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 42)),
                      onPressed: onEncaisser,
                      icon: const Icon(Icons.payments_outlined, size: 17),
                      label: const Text('Encaisser'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CreanceItem {
  const _CreanceItem({
    required this.venteId,
    required this.numeroFacture,
    required this.clientNom,
    required this.clientCategorie,
    required this.telephone,
    required this.dateVente,
    required this.joursRetard,
    required this.montantTotal,
    required this.montantPaye,
    this.derniereRelance,
  });

  final int venteId;
  final String numeroFacture;
  final String clientNom;
  final String clientCategorie;
  final String telephone;
  final String dateVente;
  final int joursRetard;
  final int montantTotal;
  final int montantPaye;
  final String? derniereRelance;

  int get resteAPayer => (montantTotal - montantPaye).clamp(0, montantTotal);
  bool get isSoldee => resteAPayer == 0;

  _CreanceItem copyWith({int? montantPaye, String? derniereRelance}) {
    return _CreanceItem(
      venteId: venteId,
      numeroFacture: numeroFacture,
      clientNom: clientNom,
      clientCategorie: clientCategorie,
      telephone: telephone,
      dateVente: dateVente,
      joursRetard: joursRetard,
      montantTotal: montantTotal,
      montantPaye: montantPaye ?? this.montantPaye,
      derniereRelance: derniereRelance ?? this.derniereRelance,
    );
  }
}

class _EncaissementLog {
  const _EncaissementLog({
    required this.clientNom,
    required this.numeroFacture,
    required this.mode,
    required this.dateLabel,
    required this.montant,
  });

  final String clientNom;
  final String numeroFacture;
  final String mode;
  final String dateLabel;
  final int montant;
}
