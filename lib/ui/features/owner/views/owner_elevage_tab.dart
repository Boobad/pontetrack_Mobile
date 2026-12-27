import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/success_popup.dart';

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

  final List<_MockBatiment> _batiments = [
    _MockBatiment(
      code: 'BAT-A',
      nom: 'Poulailler Nord A',
      capaciteMax: 2000,
      occupants: 1480,
      statut: 'OCCUPE',
      lotCode: 'LOT-2026-01',
    ),
    _MockBatiment(
      code: 'BAT-B',
      nom: 'Poulailler Est B',
      capaciteMax: 2000,
      occupants: 1462,
      statut: 'OCCUPE',
      lotCode: 'LOT-2026-02',
    ),
    _MockBatiment(
      code: 'BAT-C',
      nom: 'Poussinière C',
      capaciteMax: 1200,
      occupants: 900,
      statut: 'OCCUPE',
      lotCode: 'LOT-2026-03',
    ),
    _MockBatiment(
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
            Expanded(
              child: switch (_subTabIndex) {
                0 => _buildLotsView(),
                1 => _buildBatimentsView(),
                _ => _buildRelevesView(),
              },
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
                        '${lot.souche} • ${lot.batimentCode} (${lot.ageSemaines} sem.)',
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

            if (!isCloture) ...[
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 42),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      onPressed: () => _openChangePhaseSheet(lot),
                      icon: const Icon(Icons.swap_vert_rounded, size: 18),
                      label: const Text('Phase', style: TextStyle(fontSize: 13.5)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 42),
                        foregroundColor: AppTheme.dangerRed,
                        side: const BorderSide(color: AppTheme.dangerRed, width: 1.3),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      onPressed: () => _confirmCloturerLot(lot),
                      icon: const Icon(Icons.lock_outline_rounded, size: 18),
                      label: const Text('Clôturer', style: TextStyle(fontSize: 13.5)),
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
                  onTap: () {
                    setState(() => lot.phase = p);
                    Navigator.pop(ctx);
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
            onPressed: () {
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
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Lot ${lot.codeLot} clôturé et ${lot.batimentCode} libéré.')),
              );
            },
            child: const Text('Confirmer la clôture'),
          ),
        ],
      ),
    );
  }

  void _openCreateLotSheet() {
    final codeCtrl = TextEditingController(text: 'LOT-2026-0${_lots.length + 1}');
    final effCtrl = TextEditingController(text: '1000');
    final ageCtrl = TextEditingController(text: '18');
    String selectedSouche = 'ISA Brown';
    String selectedBat = _batiments.first.code;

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
                DropdownButtonFormField<String>(
                  initialValue: selectedBat,
                  decoration: const InputDecoration(labelText: 'Bâtiment (poulailler)'),
                  items: _batiments
                      .map((b) => DropdownMenuItem(value: b.code, child: Text('${b.code} • ${b.nom}')))
                      .toList(),
                  onChanged: (v) => setModalState(() => selectedBat = v ?? selectedBat),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedSouche,
                  decoration: const InputDecoration(labelText: 'Souche'),
                  items: const [
                    DropdownMenuItem(value: 'ISA Brown', child: Text('ISA Brown')),
                    DropdownMenuItem(value: 'Lohmann Brown', child: Text('Lohmann Brown')),
                  ],
                  onChanged: (v) => setModalState(() => selectedSouche = v ?? selectedSouche),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: effCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Effectif initial'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: ageCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Âge (sem.)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () {
                    final eff = int.tryParse(effCtrl.text) ?? 1000;
                    final age = int.tryParse(ageCtrl.text) ?? 18;
                    setState(() {
                      _lots.insert(
                        0,
                        _MockLot(
                          codeLot: codeCtrl.text.trim().isEmpty ? 'LOT-NEW' : codeCtrl.text.trim(),
                          batimentCode: selectedBat,
                          batimentNom: selectedBat,
                          souche: selectedSouche,
                          dateArrivee: '23/12/2026',
                          effectifInitial: eff,
                          effectifPresent: eff,
                          ageSemaines: age,
                          tauxPontePct: 0,
                          consoG: 90,
                          coutAchat: '2 500 000 FCFA',
                          phase: 'DEMARRAGE',
                        ),
                      );
                    });
                    Navigator.pop(ctx);
                  },
                  child: const Text('Enregistrer le lot'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openCreateBatimentSheet() {
    final codeCtrl = TextEditingController(text: 'BAT-E');
    final nomCtrl = TextEditingController(text: 'Poulailler Ouest E');
    final capCtrl = TextEditingController(text: '2000');

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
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
              onPressed: () {
                setState(() {
                  _batiments.add(
                    _MockBatiment(
                      code: codeCtrl.text.trim().toUpperCase(),
                      nom: nomCtrl.text.trim(),
                      capaciteMax: int.tryParse(capCtrl.text) ?? 1500,
                      occupants: 0,
                      statut: 'LIBRE',
                      lotCode: null,
                    ),
                  );
                });
                Navigator.pop(ctx);
                showSuccessPopup(
                  context,
                  title: 'Poulailler ajouté !',
                  subtitle: 'Prêt à accueillir une nouvelle bande.',
                  icon: Icons.home_work_rounded,
                );
              },
              child: const Text('Créer le bâtiment'),
            ),
          ],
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
                    onPressed: () {
                      final kg = double.tryParse(alimCtrl.text.replaceAll(',', '.')) ?? 0;
                      setState(() {
                        selectedLot.effectifPresent = eff;
                        _releves.insert(
                          0,
                          _MockReleve(
                            date: '23/12/2026',
                            codeLot: selectedLot.codeLot,
                            auteur: 'Jean Kouassi',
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
    required this.code,
    required this.nom,
    required this.capaciteMax,
    required this.occupants,
    required this.statut,
    this.lotCode,
  });

  final String code;
  final String nom;
  final int capaciteMax;
  int occupants;
  String statut;
  String? lotCode;
}

class _MockLot {
  _MockLot({
    required this.codeLot,
    required this.batimentCode,
    required this.batimentNom,
    required this.souche,
    required this.dateArrivee,
    required this.effectifInitial,
    required this.effectifPresent,
    required this.ageSemaines,
    required this.tauxPontePct,
    required this.consoG,
    required this.coutAchat,
    required this.phase,
  });

  final String codeLot;
  final String batimentCode;
  final String batimentNom;
  final String souche;
  final String dateArrivee;
  final int effectifInitial;
  int effectifPresent;
  final int ageSemaines;
  final double tauxPontePct;
  final double consoG;
  final String coutAchat;
  String phase;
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
