import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/success_popup.dart';
import '../../../../data/repositories/elevage_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../../domain/models/elevage_models.dart';
import '../../auth/view_models/auth_view_model.dart';
import '../../common/lot_transfer_sheet.dart';

/// Page 2 du Propriétaire : Élevage (Lots, Bâtiments & Relevés Quotidiens).
/// Version UI-First interactive avec données de démonstration réalistes.
class OwnerElevageTab extends StatefulWidget {
  const OwnerElevageTab({super.key});

  @override
  State<OwnerElevageTab> createState() => _OwnerElevageTabState();
}

class _OwnerElevageTabState extends State<OwnerElevageTab> {
  int _subTabIndex = 0; // 0: Lots, 1: Bâtiments, 2: Relevés
  String _lotFilter = 'Actifs';
  bool _isLoading = false;
  bool _hasLoadedOnce = false;
  String? _error;

  List<SoucheModel> _souches = const [
    SoucheModel(id: 1, nom: 'ISA Brown'),
    SoucheModel(id: 2, nom: 'Lohmann Brown'),
  ];

  final List<_MockBatiment> _batiments = [
    _MockBatiment(
      id: 1,
      code: 'BAT-A',
      nom: 'Poulailler Nord A',
      capaciteMax: 2000,
      occupants: 1480,
      statut: 'OCCUPE',
      lotCode: 'LOT-2026-01',
    ),
    _MockBatiment(
      id: 2,
      code: 'BAT-B',
      nom: 'Poulailler Est B',
      capaciteMax: 2000,
      occupants: 1462,
      statut: 'OCCUPE',
      lotCode: 'LOT-2026-02',
    ),
    _MockBatiment(
      id: 3,
      code: 'BAT-C',
      nom: 'Poussinière C',
      capaciteMax: 1200,
      occupants: 900,
      statut: 'OCCUPE',
      lotCode: 'LOT-2026-03',
    ),
    _MockBatiment(
      id: 4,
      code: 'BAT-D',
      nom: 'Poulailler Sud D',
      capaciteMax: 1500,
      occupants: 0,
      statut: 'LIBRE',
      lotCode: null,
    ),
  ];

  final List<_MockLot> _lots = [
    _MockLot(
      id: 1,
      batimentId: 1,
      codeLot: 'LOT-2026-01',
      batimentCode: 'BAT-A',
      batimentNom: 'Poulailler Nord A',
      souche: 'ISA Brown',
      dateArrivee: '01/06/2026',
      effectifInitial: 1500,
      effectifPresent: 1480,
      ageSemaines: 30,
      tauxPontePct: 93.4,
      consoG: 115.2,
      coutAchat: '3 750 000 FCFA',
      phase: 'PIC_PONTE',
    ),
    _MockLot(
      id: 2,
      batimentId: 2,
      codeLot: 'LOT-2026-02',
      batimentCode: 'BAT-B',
      batimentNom: 'Poulailler Est B',
      souche: 'Lohmann Brown',
      dateArrivee: '15/07/2026',
      effectifInitial: 1500,
      effectifPresent: 1462,
      ageSemaines: 24,
      tauxPontePct: 89.2,
      consoG: 113.8,
      coutAchat: '3 600 000 FCFA',
      phase: 'ENTREE_PONTE',
    ),
    _MockLot(
      id: 3,
      batimentId: 3,
      codeLot: 'LOT-2026-03',
      batimentCode: 'BAT-C',
      batimentNom: 'Poussinière C',
      souche: 'ISA Brown',
      dateArrivee: '10/11/2026',
      effectifInitial: 920,
      effectifPresent: 900,
      ageSemaines: 12,
      tauxPontePct: 0.0,
      consoG: 72.5,
      coutAchat: '1 840 000 FCFA',
      phase: 'DEMARRAGE',
    ),
    _MockLot(
      id: 4,
      batimentId: 4,
      codeLot: 'LOT-2025-04',
      batimentCode: 'BAT-D',
      batimentNom: 'Poulailler Sud D',
      souche: 'ISA Brown',
      dateArrivee: '05/03/2025',
      effectifInitial: 1200,
      effectifPresent: 1118,
      ageSemaines: 74,
      tauxPontePct: 75.1,
      consoG: 114.0,
      coutAchat: '2 880 000 FCFA',
      phase: 'CLOTURE',
    ),
  ];

  final List<_MockReleve> _releves = [
    _MockReleve(
      date: '23/12/2026',
      codeLot: 'LOT-2026-01',
      auteur: 'Moussa Traoré',
      alveolesComm: 46,
      resteUnitesComm: 4,
      casses: 6,
      sales: 3,
      nbMorts: 2,
      motifMortalite: 'CHALEUR',
      alimentKg: 170.5,
      tauxPontePct: 93.5,
      consoG: 115.2,
      synchronise: true,
    ),
    _MockReleve(
      date: '23/12/2026',
      codeLot: 'LOT-2026-02',
      auteur: 'Awa Diallo',
      alveolesComm: 43,
      resteUnitesComm: 15,
      casses: 4,
      sales: 2,
      nbMorts: 1,
      motifMortalite: 'PICAGE',
      alimentKg: 166.0,
      tauxPontePct: 89.3,
      consoG: 113.5,
      synchronise: false,
    ),
    _MockReleve(
      date: '22/12/2026',
      codeLot: 'LOT-2026-01',
      auteur: 'Moussa Traoré',
      alveolesComm: 45,
      resteUnitesComm: 22,
      casses: 5,
      sales: 4,
      nbMorts: 0,
      motifMortalite: null,
      alimentKg: 171.0,
      tauxPontePct: 92.7,
      consoG: 115.4,
      synchronise: true,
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
      final repo = context.read<ElevageRepository>();
      final results = await Future.wait<dynamic>([
        repo.listBatiments(fermeId),
        repo.listLots(fermeId, actifsSeulement: false),
        repo.listSouches(),
        repo.listReleves(fermeId).catchError((_) => <ReleveModel>[]),
      ]);

      final batiments = results[0] as List<BatimentModel>;
      final lots = results[1] as List<LotModel>;
      final souches = results[2] as List<SoucheModel>;
      final releves = results[3] as List<ReleveModel>;

      final latestReleveByLot = <int, ReleveModel>{};
      for (final r in releves) {
        latestReleveByLot.putIfAbsent(r.lotId, () => r);
      }

      final occByBat = <int, int>{};
      final activeLotByBat = <int, LotModel>{};
      for (final l in lots) {
        if (l.isActif) {
          occByBat[l.batimentId] = (occByBat[l.batimentId] ?? 0) + l.effectifPresent;
          activeLotByBat.putIfAbsent(l.batimentId, () => l);
        }
      }

      if (!mounted) return;
      setState(() {
        if (souches.isNotEmpty) _souches = souches;
        _batiments
          ..clear()
          ..addAll(
            batiments.map((b) {
              final activeLot = activeLotByBat[b.id];
              return _MockBatiment(
                id: b.id,
                code: b.code,
                nom: b.nom,
                capaciteMax: b.capaciteMax,
                occupants: occByBat[b.id] ?? 0,
                statut: b.statut,
                lotCode: activeLot?.codeLot,
              );
            }),
          );
        _lots
          ..clear()
          ..addAll(
            lots.map((l) {
              final rel = latestReleveByLot[l.id];
              return _MockLot(
                id: l.id,
                batimentId: l.batimentId,
                codeLot: l.codeLot,
                batimentCode: l.batimentCode,
                batimentNom: l.batimentNom,
                souche: l.soucheNom,
                dateArrivee: formatIsoDateFr(l.dateArrivee),
                effectifInitial: l.effectifInitial,
                effectifPresent: l.effectifPresent,
                ageJours: l.ageActuelJours,
                tauxPontePct: rel?.tauxPontePct ?? 0.0,
                consoG: rel?.consoParSujetG ?? 0.0,
                coutAchat: l.coutAchat != null ? '${l.coutAchat!.toStringAsFixed(0)} FCFA' : '—',
                phase: l.phase,
                alerteCapacite: l.alerteCapacite,
                messageCapacite: l.messageCapacite,
              );
            }),
          );
        _releves
          ..clear()
          ..addAll(
            releves.map(
              (r) => _MockReleve(
                date: formatIsoDateFr(r.dateReleve),
                codeLot: r.codeLot,
                auteur: r.auteurNom.isNotEmpty ? r.auteurNom : 'Terrain',
                alveolesComm: r.alveolesComm,
                resteUnitesComm: r.resteUnitesComm,
                casses: r.oeufsFelesCasses,
                sales: r.oeufsSales,
                nbMorts: r.nbMorts,
                motifMortalite: r.motifMortalite,
                alimentKg: r.quantiteAlimentKg,
                tauxPontePct: r.tauxPontePct,
                consoG: r.consoParSujetG,
                synchronise: r.syncStatut == 'SYNCHRONISE',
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
            // Sélecteur segmenté propre en haut
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('Bandes'), icon: Icon(Icons.egg_rounded, size: 18)),
                  ButtonSegment(value: 1, label: Text('Poulaillers'), icon: Icon(Icons.warehouse_rounded, size: 18)),
                  ButtonSegment(value: 2, label: Text('Ramassages'), icon: Icon(Icons.edit_note_rounded, size: 18)),
                ],
                selected: {_subTabIndex},
                onSelectionChanged: (set) => setState(() => _subTabIndex = set.first),
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.resolveWith((states) {
                    return states.contains(WidgetState.selected)
                        ? AppTheme.surfaceTint
                        : Colors.white;
                  }),
                  foregroundColor: WidgetStateProperty.resolveWith((states) {
                    return states.contains(WidgetState.selected)
                        ? AppTheme.primaryGreen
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
                        0 => _buildLotsView(),
                        1 => _buildBatimentsView(),
                        _ => _buildRelevesView(),
                      },
                    ),
            ),
          ],
        ),

        // Bouton d'action flottant contextuel
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton.extended(
            backgroundColor: AppTheme.primaryGreen,
            foregroundColor: Colors.white,
            onPressed: () {
              if (_subTabIndex == 0) {
                _openCreateLotSheet();
              } else if (_subTabIndex == 1) {
                _openCreateBatimentSheet();
              } else {
                _openQuickReleveSheet();
              }
            },
            icon: const Icon(Icons.add_rounded),
            label: Text(
              switch (_subTabIndex) {
                0 => 'Nouveau lot',
                1 => 'Bâtiment',
                _ => 'Relevé rapide',
              },
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // SOUS-ONGLET 1 : LOTS
  // ===========================================================================
  Widget _buildLotsView() {
    final actifs = _lots.where((l) => l.phase != 'CLOTURE').toList();
    final totalEffectif = actifs.fold<int>(0, (acc, l) => acc + l.effectifPresent);

    final filtered = switch (_lotFilter) {
      'Actifs' => actifs,
      'Clôturés' => _lots.where((l) => l.phase == 'CLOTURE').toList(),
      _ => _lots,
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
      children: [
        // Bandeau résumé élevage
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppTheme.surfaceTint,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.primaryGreen.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              const Icon(Icons.pets_rounded, color: AppTheme.primaryGreen, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$totalEffectif sujets présents',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                    Text(
                      '${actifs.length} lot(s) actif(s) • ${_lots.length - actifs.length} clôturé(s)',
                      style: TextStyle(fontSize: 12.5, color: Colors.grey.shade800),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Filtres rapides
        Row(
          children: ['Actifs', 'Tous', 'Clôturés'].map((label) {
            final selected = _lotFilter == label;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(label),
                selected: selected,
                selectedColor: AppTheme.primaryGreen,
                labelStyle: TextStyle(
                  color: selected ? Colors.white : Colors.grey.shade800,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                ),
                onSelected: (_) => setState(() => _lotFilter = label),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),

        for (final lot in filtered) _buildLotCard(lot),
      ],
    );
  }

  Widget _buildLotCard(_MockLot lot) {
    final isCloture = lot.phase == 'CLOTURE';
    final phaseColor = _phaseColor(lot.phase);
    final survieRatio = lot.effectifInitial > 0
        ? (lot.effectifPresent / lot.effectifInitial).clamp(0.0, 1.0)
        : 0.0;
    final surviePct = (survieRatio * 100).toStringAsFixed(1);

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lot.codeLot,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${lot.souche} • ${lot.batimentCode} (${formatAgeLotCourt(lot.ageJours)})',
                        style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: phaseColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _phaseLabel(lot.phase),
                    style: TextStyle(
                      color: phaseColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Barre de survie / effectif
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Effectif : ${lot.effectifPresent} / ${lot.effectifInitial}',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                Text(
                  'Survie $surviePct %',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                    color: survieRatio >= 0.95 ? AppTheme.primaryGreen : AppTheme.accentAmber,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: survieRatio,
                minHeight: 7,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation<Color>(
                  isCloture ? Colors.grey : AppTheme.primaryGreen,
                ),
              ),
            ),
            const SizedBox(height: 14),

            // 3 mini KPIs du lot
            Row(
              children: [
                _MiniStatPill(
                  label: 'Ponte',
                  value: lot.tauxPontePct > 0 ? '${lot.tauxPontePct.toStringAsFixed(1)} %' : 'Démarrage',
                  color: AppTheme.primaryGreen,
                ),
                const SizedBox(width: 8),
                _MiniStatPill(
                  label: 'Conso',
                  value: '${lot.consoG.toStringAsFixed(1)} g/j',
                  color: AppTheme.infoBlue,
                ),
                const SizedBox(width: 8),
                _MiniStatPill(
                  label: 'Arrivée',
                  value: lot.dateArrivee,
                  color: Colors.grey.shade700,
                ),
              ],
            ),

            if (!isCloture && lot.alerteCapacite && lot.messageCapacite != null)
              LotSeparationAlertBanner(
                message: lot.messageCapacite!,
                isUrgent: lot.messageCapacite!.contains('trop plein'),
                onTransferTap: () => _openTransferSheet(lot),
              ),

            if (!isCloture) ...[
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                      ),
                      onPressed: () => _openChangePhaseSheet(lot),
                      icon: const Icon(Icons.timeline_rounded, size: 16),
                      label: const Text('Phase', style: TextStyle(fontSize: 12.5)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        backgroundColor: Colors.blue.shade50,
                        foregroundColor: AppTheme.infoBlue,
                      ),
                      onPressed: () => _openTransferSheet(lot),
                      icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                      label: const Text('Transférer', style: TextStyle(fontSize: 12.5)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        foregroundColor: AppTheme.dangerRed,
                        side: const BorderSide(color: AppTheme.dangerRed, width: 1.2),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                      ),
                      onPressed: () => _confirmCloturerLot(lot),
                      icon: const Icon(Icons.lock_outline_rounded, size: 16),
                      label: const Text('Clôturer', style: TextStyle(fontSize: 12.5)),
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

  // ===========================================================================
  // SOUS-ONGLET 2 : BATIMENTS
  // ===========================================================================
  Widget _buildBatimentsView() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
      children: [
        for (final bat in _batiments) _buildBatimentCard(bat),
      ],
    );
  }

  Widget _buildBatimentCard(_MockBatiment bat) {
    final ratio = bat.capaciteMax > 0 ? (bat.occupants / bat.capaciteMax).clamp(0.0, 1.0) : 0.0;
    final color = switch (bat.statut) {
      'OCCUPE' => AppTheme.primaryGreen,
      'MAINTENANCE' => AppTheme.accentAmber,
      _ => AppTheme.infoBlue,
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: color.withValues(alpha: 0.14),
                  child: Text(
                    bat.code.replaceAll('BAT-', ''),
                    style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${bat.code} • ${bat.nom}',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        bat.lotCode != null
                            ? 'Héberge actuellement : ${bat.lotCode}'
                            : 'Disponible pour un nouveau lot',
                        style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    bat.statut,
                    style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 11),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Occupation : ${bat.occupants} / ${bat.capaciteMax} places',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
                Text(
                  '${(ratio * 100).toStringAsFixed(0)} %',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: color),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 7,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // SOUS-ONGLET 3 : RELEVES QUOTIDIENS
  // ===========================================================================
  Widget _buildRelevesView() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
      children: [
        for (final r in _releves)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${r.codeLot} • ${r.date}',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: r.synchronise ? AppTheme.surfaceTint : Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              r.synchronise ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                              size: 14,
                              color: r.synchronise ? AppTheme.primaryGreen : AppTheme.accentAmber,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              r.synchronise ? 'Sync' : 'Hors-ligne',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: r.synchronise ? AppTheme.primaryGreen : AppTheme.accentAmber,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Saisi par ${r.auteur}',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _MiniStatPill(
                        label: 'Œufs comm.',
                        value: '${r.alveolesComm} alv. + ${r.resteUnitesComm}',
                        color: AppTheme.primaryGreen,
                      ),
                      const SizedBox(width: 8),
                      _MiniStatPill(
                        label: 'TP',
                        value: '${r.tauxPontePct.toStringAsFixed(1)} %',
                        color: AppTheme.infoBlue,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _MiniStatPill(
                        label: 'Aliment',
                        value: '${r.alimentKg} kg (${r.consoG} g/j)',
                        color: AppTheme.accentAmber,
                      ),
                      const SizedBox(width: 8),
                      _MiniStatPill(
                        label: 'Morts',
                        value: r.nbMorts > 0 ? '${r.nbMorts} (${r.motifMortalite ?? "-"})' : '0',
                        color: r.nbMorts > 0 ? AppTheme.dangerRed : const Color(0xFF00695C),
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
  // MODALES INTERACTIVES (DEMO UI)
  // ===========================================================================
  void _openChangePhaseSheet(_MockLot lot) {
    const phases = ['DEMARRAGE', 'ENTREE_PONTE', 'PIC_PONTE', 'REFORME'];
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Changer la phase • ${lot.codeLot}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              for (final p in phases)
                ListTile(
                  leading: Icon(Icons.circle, color: _phaseColor(p), size: 16),
                  title: Text(_phaseLabel(p), style: const TextStyle(fontWeight: FontWeight.w600)),
                  trailing: lot.phase == p
                      ? const Icon(Icons.check_circle_rounded, color: AppTheme.primaryGreen)
                      : null,
                  onTap: () async {
                    final authVm = context.read<AuthViewModel>();
                    if (authVm.isPreviewMode) {
                      setState(() => lot.phase = p);
                      Navigator.pop(ctx);
                      return;
                    }
                    final fermeId = authVm.activeFerme?.id;
                    if (fermeId == null) return;
                    Navigator.pop(ctx);
                    try {
                      await context.read<ElevageRepository>().updatePhaseLot(fermeId, lot.id, p);
                      _loadRealData();
                      if (!mounted) return;
                      showSuccessPopup(
                        context,
                        title: 'Phase mise à jour !',
                        subtitle: lot.codeLot,
                        highlight: _phaseLabel(p),
                        icon: Icons.timeline_rounded,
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
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmCloturerLot(_MockLot lot) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Clôturer ${lot.codeLot} ?'),
        content: Text(
          'Cette action clôture définitivement le cycle du lot (${lot.effectifPresent} sujets restants) et libère le bâtiment ${lot.batimentCode}.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.dangerRed),
            onPressed: () async {
              final authVm = context.read<AuthViewModel>();
              Navigator.pop(ctx);
              if (authVm.isPreviewMode) {
                setState(() {
                  lot.phase = 'CLOTURE';
                  for (final b in _batiments) {
                    if (b.code == lot.batimentCode) {
                      b.statut = 'LIBRE';
                      b.occupants = 0;
                      b.lotCode = null;
                    }
                  }
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Lot ${lot.codeLot} clôturé et ${lot.batimentCode} libéré.')),
                );
                return;
              }
              final fermeId = authVm.activeFerme?.id;
              if (fermeId == null) return;
              try {
                await context.read<ElevageRepository>().cloturerLot(fermeId, lot.id);
                _loadRealData();
                if (!mounted) return;
                showSuccessPopup(
                  context,
                  title: 'Lot clôturé !',
                  subtitle: '${lot.codeLot} • ${lot.batimentCode} libéré',
                  icon: Icons.lock_rounded,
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
            child: const Text('Confirmer la clôture'),
          ),
        ],
      ),
    );
  }

  void _openCreateLotSheet() {
    if (_batiments.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Créez d\'abord un poulailler dans l\'onglet Poulaillers.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final freeBats = _batiments.where((b) => b.statut == 'LIBRE').toList();
    final codeCtrl = TextEditingController(text: 'LOT-${DateTime.now().year}-${(_lots.length + 1).toString().padLeft(2, '0')}');
    final effCtrl = TextEditingController(text: '1000');
    final ageCtrl = TextEditingController(text: '1');
    bool ageEnJours = true;
    final coutCtrl = TextEditingController();
    SoucheModel selectedSouche = _souches.first;
    _MockBatiment selectedBat = freeBats.isNotEmpty ? freeBats.first : _batiments.first;
    bool saving = false;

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
                const Text('Créer un nouveau lot', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                TextField(
                  controller: codeCtrl,
                  decoration: const InputDecoration(labelText: 'Code du lot'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: selectedBat.id,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Bâtiment (poulailler)'),
                  items: _batiments
                      .map(
                        (b) => DropdownMenuItem(
                          value: b.id,
                          child: Text(
                            '${b.code} • ${b.nom} (${b.statut})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setModalState(() => selectedBat = _batiments.firstWhere((b) => b.id == v));
                    }
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: selectedSouche.id,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Souche'),
                  items: _souches
                      .map(
                        (s) => DropdownMenuItem(
                          value: s.id,
                          child: Text(s.nom, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setModalState(() => selectedSouche = _souches.firstWhere((s) => s.id == v));
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: effCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Effectif initial'),
                  onChanged: (_) => setModalState(() {}),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 5,
                      child: TextField(
                        controller: ageCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: ageEnJours ? 'Âge (jours)' : 'Âge (sem.)',
                          hintText: ageEnJours ? 'Ex : 1, 2, 3, 6' : 'Ex : 18',
                        ),
                        onChanged: (_) => setModalState(() {}),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 6,
                      child: LotAgeUnitToggle(
                        isJours: ageEnJours,
                        onChanged: (enJours) {
                          if (enJours == ageEnJours) return;
                          setModalState(() {
                            ageEnJours = enJours;
                            final cur = int.tryParse(ageCtrl.text.trim()) ?? 0;
                            if (enJours) {
                              ageCtrl.text = cur <= 0 ? '1' : '${cur * 7}';
                            } else {
                              ageCtrl.text = cur < 7 ? '1' : '${cur ~/ 7}';
                            }
                          });
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Builder(
                  builder: (_) {
                    final effVal = int.tryParse(effCtrl.text.trim()) ?? 0;
                    final rawAge = int.tryParse(ageCtrl.text.trim()) ?? 0;
                    final ageJoursVal = ageEnJours ? rawAge : rawAge * 7;
                    final ageSemVal = ageJoursVal ~/ 7;
                    return LotCapacityHintBanner(
                      batimentCode: selectedBat.code,
                      capaciteAdulte: selectedBat.capaciteMax,
                      occupantsActuels: selectedBat.occupants,
                      effectifDemande: effVal,
                      ageSemaines: ageSemVal,
                    );
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: coutCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Coût d\'achat (FCFA, optionnel)',
                    suffixText: 'FCFA',
                  ),
                ),
                const SizedBox(height: 20),
                Builder(
                  builder: (_) {
                    final effVal = int.tryParse(effCtrl.text.trim()) ?? 0;
                    final rawAge = int.tryParse(ageCtrl.text.trim()) ?? 0;
                    final ageJoursVal = ageEnJours ? rawAge : rawAge * 7;
                    final ageSemVal = ageJoursVal ~/ 7;
                    final maxCap = capaciteAutoriseeParAge(selectedBat.capaciteMax, ageSemVal);
                    final placesRest = (maxCap - selectedBat.occupants).clamp(0, 999999);
                    final overCap = effVal <= 0 || effVal > placesRest;
                    return ElevatedButton(
                      onPressed: (saving || overCap)
                          ? null
                          : () async {
                              final code = codeCtrl.text.trim().isEmpty ? 'LOT-NEW' : codeCtrl.text.trim();
                              final eff = int.tryParse(effCtrl.text) ?? 1000;
                              final raw = int.tryParse(ageCtrl.text) ?? 0;
                              final ageJours = ageEnJours ? raw : raw * 7;
                              final cout = double.tryParse(coutCtrl.text.trim().replaceAll(' ', ''));
                              final authVm = context.read<AuthViewModel>();

                              if (authVm.isPreviewMode) {
                                setState(() {
                                  _lots.insert(
                                    0,
                                    _MockLot(
                                      id: _lots.length + 10,
                                      batimentId: selectedBat.id,
                                      codeLot: code,
                                      batimentCode: selectedBat.code,
                                      batimentNom: selectedBat.nom,
                                      souche: selectedSouche.nom,
                                      dateArrivee: formatIsoDateFr(todayIsoDate()),
                                      effectifInitial: eff,
                                      effectifPresent: eff,
                                      ageJours: ageJours,
                                      tauxPontePct: 0,
                                      consoG: 90,
                                      coutAchat: cout != null ? '${cout.toStringAsFixed(0)} FCFA' : '—',
                                      phase: 'DEMARRAGE',
                                    ),
                                  );
                                  selectedBat.occupants += eff;
                                  selectedBat.statut = 'OCCUPE';
                                  selectedBat.lotCode = code;
                                });
                                Navigator.pop(ctx);
                              } else {
                                final fermeId = authVm.activeFerme?.id;
                                if (fermeId == null) return;
                                setModalState(() => saving = true);
                                try {
                                  await context.read<ElevageRepository>().createLot(
                                        fermeId,
                                        batimentId: selectedBat.id,
                                        soucheId: selectedSouche.id,
                                        codeLot: code,
                                        dateArrivee: todayIsoDate(),
                                        effectifInitial: eff,
                                        ageInitialSemaines: ageEnJours ? 0 : raw,
                                        ageInitialJours: ageEnJours ? raw : 0,
                                        coutAchat: cout,
                                      );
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
                                title: 'Nouvelle bande créée !',
                                subtitle: '$code • ${selectedBat.nom}',
                                highlight: '$eff poules (${selectedSouche.nom})',
                                icon: Icons.egg_rounded,
                              );
                            },
                      child: Text(saving ? 'Enregistrement...' : 'Enregistrer le lot'),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openTransferSheet(_MockLot lot) async {
    final options = _batiments
        .map(
          (b) => TransferBatimentOption(
            id: b.id,
            code: b.code,
            nom: b.nom,
            capaciteAdulte: b.capaciteMax,
            occupantsActuels: b.occupants,
            statut: b.statut,
          ),
        )
        .toList();

    await showLotTransferSheet(
      context: context,
      lotCode: lot.codeLot,
      sourceBatimentId: lot.batimentId,
      sourceBatimentCode: lot.batimentCode,
      effectifPresent: lot.effectifPresent,
      ageSemaines: lot.ageSemaines,
      ageJours: lot.ageJours,
      batiments: options,
      onSubmit: (submission) async {
        final authVm = context.read<AuthViewModel>();
        if (authVm.isPreviewMode) {
          final dest = submission.batimentDestination;
          final isFull = submission.quantite >= lot.effectifPresent;
          setState(() {
            final srcBat = _batiments.firstWhere((b) => b.id == lot.batimentId);
            final dstBat = _batiments.firstWhere((b) => b.id == dest.id);
            srcBat.occupants = (srcBat.occupants - submission.quantite).clamp(0, 999999);
            dstBat.occupants += submission.quantite;
            dstBat.statut = 'OCCUPE';
            if (isFull) {
              lot.batimentId = dest.id;
              lot.batimentCode = dest.code;
              lot.batimentNom = dest.nom;
              if (srcBat.occupants == 0) {
                srcBat.statut = 'LIBRE';
                srcBat.lotCode = null;
              }
              dstBat.lotCode = lot.codeLot;
            } else {
              lot.effectifPresent -= submission.quantite;
              final newCode = (submission.nouveauCodeLot?.isNotEmpty ?? false)
                  ? submission.nouveauCodeLot!
                  : '${lot.codeLot}-T1';
              _lots.insert(
                0,
                _MockLot(
                  id: _lots.length + 20,
                  batimentId: dest.id,
                  codeLot: newCode,
                  batimentCode: dest.code,
                  batimentNom: dest.nom,
                  souche: lot.souche,
                  dateArrivee: lot.dateArrivee,
                  effectifInitial: submission.quantite,
                  effectifPresent: submission.quantite,
                  ageJours: lot.ageJours,
                  tauxPontePct: lot.tauxPontePct,
                  consoG: lot.consoG,
                  coutAchat: '—',
                  phase: lot.phase,
                ),
              );
              dstBat.lotCode = newCode;
            }
          });
        } else {
          final fermeId = authVm.activeFerme?.id;
          if (fermeId == null) return 'Aucune ferme active.';
          try {
            await context.read<ElevageRepository>().transfererLot(
                  fermeId,
                  lot.id,
                  batimentDestinationId: submission.batimentDestination.id,
                  quantite: submission.quantite,
                  nouveauCodeLot: submission.nouveauCodeLot,
                );
            _loadRealData();
          } on ApiFailure catch (e) {
            return e.message;
          }
        }
        if (mounted) {
          showSuccessPopup(
            context,
            title: 'Transfert effectué !',
            subtitle: '${lot.batimentCode} → ${submission.batimentDestination.code}',
            highlight: '${submission.quantite} sujet(s) transféré(s)',
            icon: Icons.swap_horiz_rounded,
          );
        }
        return null;
      },
    );
  }

  void _openCreateBatimentSheet() {
    final codeCtrl = TextEditingController(text: 'BAT-${String.fromCharCode(65 + (_batiments.length % 26))}');
    final nomCtrl = TextEditingController(text: 'Poulailler Ouest');
    final capCtrl = TextEditingController(text: '2000');
    bool saving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.viewInsetsOf(ctx).bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Nouveau bâtiment (poulailler)', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              TextField(controller: codeCtrl, decoration: const InputDecoration(labelText: 'Code (ex: BAT-E)')),
              const SizedBox(height: 12),
              TextField(controller: nomCtrl, decoration: const InputDecoration(labelText: 'Nom du bâtiment')),
              const SizedBox(height: 12),
              TextField(
                controller: capCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Capacité maximale (sujets)'),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: saving
                    ? null
                    : () async {
                        final code = codeCtrl.text.trim().toUpperCase();
                        final nom = nomCtrl.text.trim();
                        final cap = int.tryParse(capCtrl.text) ?? 1500;
                        if (code.isEmpty || nom.isEmpty) return;

                        final authVm = context.read<AuthViewModel>();
                        if (authVm.isPreviewMode) {
                          setState(() {
                            _batiments.add(
                              _MockBatiment(
                                id: _batiments.length + 10,
                                code: code,
                                nom: nom,
                                capaciteMax: cap,
                                occupants: 0,
                                statut: 'LIBRE',
                                lotCode: null,
                              ),
                            );
                          });
                          Navigator.pop(ctx);
                        } else {
                          final fermeId = authVm.activeFerme?.id;
                          if (fermeId == null) return;
                          setModalState(() => saving = true);
                          try {
                            await context.read<ElevageRepository>().createBatiment(
                                  fermeId,
                                  code: code,
                                  nom: nom,
                                  capaciteMax: cap,
                                );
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
                          title: 'Poulailler ajouté !',
                          subtitle: 'Prêt à accueillir une nouvelle bande.',
                          icon: Icons.home_work_rounded,
                        );
                      },
                child: Text(saving ? 'Création...' : 'Créer le bâtiment'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openQuickReleveSheet() {
    final actifs = _lots.where((l) => l.phase != 'CLOTURE').toList();
    if (actifs.isEmpty) return;

    _MockLot selectedLot = actifs.first;
    int alveoles = 42;
    int nbMorts = 0;
    String motif = 'CHALEUR';
    final alimCtrl = TextEditingController(text: '165');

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
            final oeufs = alveoles * 30;
            final eff = (selectedLot.effectifPresent - nbMorts).clamp(1, 999999);
            final tpPreview = (oeufs * 100 / eff).toStringAsFixed(1);

            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Saisie rapide relevé (< 30s)',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<_MockLot>(
                    initialValue: selectedLot,
                    decoration: const InputDecoration(labelText: 'Lot concerné'),
                    items: actifs
                        .map((l) => DropdownMenuItem(value: l, child: Text('${l.codeLot} (${l.batimentCode})')))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => selectedLot = v);
                    },
                  ),
                  const SizedBox(height: 14),
                  _BigCounterRow(
                    label: 'Alvéoles récoltées (×30 œufs)',
                    value: alveoles,
                    onDecrement: () => setModalState(() => alveoles = (alveoles - 1).clamp(0, 999)),
                    onIncrement: () => setModalState(() => alveoles++),
                  ),
                  const SizedBox(height: 12),
                  _BigCounterRow(
                    label: 'Mortalité du jour',
                    value: nbMorts,
                    accentColor: AppTheme.dangerRed,
                    onDecrement: () => setModalState(() => nbMorts = (nbMorts - 1).clamp(0, 999)),
                    onIncrement: () => setModalState(() => nbMorts++),
                  ),
                  if (nbMorts > 0) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: ['CHALEUR', 'MALADIE', 'PICAGE', 'AUTRE'].map((m) {
                        final sel = motif == m;
                        return ChoiceChip(
                          label: Text(m),
                          selected: sel,
                          selectedColor: AppTheme.dangerRed,
                          labelStyle: TextStyle(
                            color: sel ? Colors.white : Colors.grey.shade800,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                          onSelected: (_) => setModalState(() => motif = m),
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: alimCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Aliment distribué (kg)',
                      suffixText: 'kg',
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceTint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Aperçu KPI : $oeufs œufs • Taux de ponte estimé : $tpPreview %',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppTheme.primaryGreen,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () async {
                      final kg = double.tryParse(alimCtrl.text.replaceAll(',', '.')) ?? 0;
                      final authVm = context.read<AuthViewModel>();
                      if (authVm.isPreviewMode) {
                        setState(() {
                          selectedLot.effectifPresent = eff;
                          _releves.insert(
                            0,
                            _MockReleve(
                              date: formatIsoDateFr(todayIsoDate()),
                              codeLot: selectedLot.codeLot,
                              auteur: authVm.user?.nomComplet ?? 'Propriétaire',
                              alveolesComm: alveoles,
                              resteUnitesComm: 0,
                              casses: 0,
                              sales: 0,
                              nbMorts: nbMorts,
                              motifMortalite: nbMorts > 0 ? motif : null,
                              alimentKg: kg,
                              tauxPontePct: double.tryParse(tpPreview) ?? 0,
                              consoG: double.parse((kg * 1000 / eff).toStringAsFixed(1)),
                              synchronise: true,
                            ),
                          );
                        });
                        Navigator.pop(ctx);
                      } else {
                        final fermeId = authVm.activeFerme?.id;
                        if (fermeId == null) return;
                        try {
                          await context.read<ElevageRepository>().saveReleveOfflineFirst(
                                fermeId: fermeId,
                                lotId: selectedLot.id,
                                codeLot: selectedLot.codeLot,
                                dateReleve: todayIsoDate(),
                                passage: 'Matin',
                                alveolesCommercialisables: alveoles,
                                quantiteAlimentKg: kg,
                                nbMorts: nbMorts,
                                motifMortalite: nbMorts > 0 ? motif : null,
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
                        title: 'Ramassage enregistré !',
                        subtitle: selectedLot.codeLot,
                        highlight: '$alveoles alvéole(s) ($oeufs œufs)',
                        details: 'Aliment : ${kg.toStringAsFixed(0)} kg • Mortes : $nbMorts',
                        icon: Icons.egg_rounded,
                      );
                    },
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Valider le relevé'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Color _phaseColor(String phase) {
    return switch (phase) {
      'PIC_PONTE' => AppTheme.primaryGreen,
      'ENTREE_PONTE' => AppTheme.infoBlue,
      'DEMARRAGE' => AppTheme.accentAmber,
      'REFORME' => AppTheme.purpleCommercial,
      _ => Colors.grey.shade600,
    };
  }

  String _phaseLabel(String phase) {
    return switch (phase) {
      'PIC_PONTE' => 'Pic de ponte',
      'ENTREE_PONTE' => 'Entrée en ponte',
      'DEMARRAGE' => 'Démarrage',
      'REFORME' => 'Réforme',
      _ => 'Clôturé',
    };
  }
}

class _MiniStatPill extends StatelessWidget {
  const _MiniStatPill({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade700)),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _BigCounterRow extends StatelessWidget {
  const _BigCounterRow({
    required this.label,
    required this.value,
    required this.onDecrement,
    required this.onIncrement,
    this.accentColor = AppTheme.primaryGreen,
  });

  final String label;
  final int value;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          ),
          IconButton.filledTonal(
            onPressed: onDecrement,
            style: IconButton.styleFrom(backgroundColor: accentColor.withValues(alpha: 0.12)),
            icon: Icon(Icons.remove_rounded, color: accentColor),
          ),
          SizedBox(
            width: 48,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: accentColor),
            ),
          ),
          IconButton.filled(
            onPressed: onIncrement,
            style: IconButton.styleFrom(backgroundColor: accentColor, foregroundColor: Colors.white),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}

class _MockBatiment {
  _MockBatiment({
    required this.id,
    required this.code,
    required this.nom,
    required this.capaciteMax,
    required this.occupants,
    required this.statut,
    this.lotCode,
  });

  final int id;
  final String code;
  final String nom;
  final int capaciteMax;
  int occupants;
  String statut;
  String? lotCode;
}

class _MockLot {
  _MockLot({
    required this.id,
    required this.batimentId,
    required this.codeLot,
    required this.batimentCode,
    required this.batimentNom,
    required this.souche,
    required this.dateArrivee,
    required this.effectifInitial,
    required this.effectifPresent,
    int? ageSemaines,
    int? ageJours,
    required this.tauxPontePct,
    required this.consoG,
    required this.coutAchat,
    required this.phase,
    this.alerteCapacite = false,
    this.messageCapacite,
  }) : ageJours = ageJours ?? ((ageSemaines ?? 0) * 7);

  final int id;
  int batimentId;
  final String codeLot;
  String batimentCode;
  String batimentNom;
  final String souche;
  final String dateArrivee;
  final int effectifInitial;
  int effectifPresent;
  final int ageJours;
  final double tauxPontePct;
  final double consoG;
  final String coutAchat;
  String phase;
  final bool alerteCapacite;
  final String? messageCapacite;

  int get ageSemaines => ageJours ~/ 7;
}

class _MockReleve {
  _MockReleve({
    required this.date,
    required this.codeLot,
    required this.auteur,
    required this.alveolesComm,
    required this.resteUnitesComm,
    required this.casses,
    required this.sales,
    required this.nbMorts,
    required this.motifMortalite,
    required this.alimentKg,
    required this.tauxPontePct,
    required this.consoG,
    required this.synchronise,
  });

  final String date;
  final String codeLot;
  final String auteur;
  final int alveolesComm;
  final int resteUnitesComm;
  final int casses;
  final int sales;
  final int nbMorts;
  final String? motifMortalite;
  final double alimentKg;
  final double tauxPontePct;
  final double consoG;
  final bool synchronise;
}
