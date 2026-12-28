import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/success_popup.dart';
import '../../../../data/repositories/elevage_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../../domain/models/elevage_models.dart';
import '../../auth/view_models/auth_view_model.dart';

/// Page 3 du Chef d'Élevage : Suivi & Contrôle des Relevés Quotidiens (multi-passages).
/// Permet de contrôler les passages saisis par les agents (Matin/Midi/Soir),
/// visualiser le cumul du jour, repérer les anomalies (mortalité, casse) et saisir
/// directement un relevé si nécessaire.
class ChefRelevesTab extends StatefulWidget {
  const ChefRelevesTab({
    super.key,
    required this.onReleveSavedLocally,
  });

  final VoidCallback onReleveSavedLocally;

  @override
  State<ChefRelevesTab> createState() => _ChefRelevesTabState();
}

class _ChefRelevesTabState extends State<ChefRelevesTab> {
  static const _passages = ['Matin', 'Midi', 'Soir'];
  static const _motifsMortalite = [
    'CHALEUR',
    'MALADIE',
    'PICAGE',
    'AUTRE',
  ];

  bool _isLoading = false;
  bool _hasLoadedOnce = false;
  String? _error;
  List<LotModel> _activeLots = const [];
  String _lotFilter = 'Tous';
  bool _onlyAnomalies = false;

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
        repo.listLots(fermeId, actifsSeulement: true),
        repo.getLocalReleves(fermeId),
        repo.listReleves(fermeId),
      ]);
      final lots = results[0] as List<LotModel>;
      final localRecords = results[1] as List<OfflineReleveRecord>;
      final serverReleves = results[2] as List<ReleveModel>;
      final lotById = {for (final l in lots) l.id: l};
      final today = todayIsoDate();

      final entries = <_ChefReleveEntry>[];
      final seenUuids = <String>{};

      // 1. Relevés locaux encore en attente de synchronisation
      for (final r in localRecords) {
        if (r.isSynced) continue;
        seenUuids.add(r.clientUuid);
        final lot = lotById[r.lotId];
        entries.add(
          _ChefReleveEntry(
            id: r.clientUuid,
            dateLabel: '${r.dateReleve == today ? "Aujourd'hui" : formatIsoDateFr(r.dateReleve)} • Hors-ligne',
            isToday: r.dateReleve == today,
            lotCode: r.codeLot,
            batiment: lot != null ? '${lot.batimentCode} • ${lot.batimentNom}' : r.codeLot,
            passage: r.passageLabel,
            auteur: 'Saisie locale',
            alveoles: r.alveolesCommercialisables,
            unitesExtra: r.oeufsCommercialisables,
            felesCasses: r.oeufsFelesCasses,
            sales: r.oeufsSales,
            petits: r.oeufsPetits,
            alimentKg: r.quantiteAlimentKg,
            morts: r.nbMorts,
            motifMortalite: r.motifMortalite,
            tauxPonteCumulePct: 0,
            synced: false,
            valideChef: false,
            commentaire: r.commentaire,
          ),
        );
      }

      // 2. Relevés serveur (30 derniers jours)
      for (final r in serverReleves) {
        if (seenUuids.contains(r.clientUuid)) continue;
        final lot = lotById[r.lotId];
        String heureLabel = r.dateReleve == today ? 'Aujourd\'hui' : formatIsoDateFr(r.dateReleve);
        final parsed = r.dateSaisieLocale != null ? DateTime.tryParse(r.dateSaisieLocale!)?.toLocal() : null;
        if (parsed != null) {
          final hh = parsed.hour.toString().padLeft(2, '0');
          final mm = parsed.minute.toString().padLeft(2, '0');
          heureLabel = '$heureLabel • $hh:$mm';
        }
        entries.add(
          _ChefReleveEntry(
            id: 'SRV-${r.id}',
            dateLabel: heureLabel,
            isToday: r.dateReleve == today,
            lotCode: r.codeLot,
            batiment: lot != null ? '${lot.batimentCode} • ${lot.batimentNom}' : r.codeLot,
            passage: r.passageLabel,
            auteur: r.auteurNom.isNotEmpty ? r.auteurNom : 'Terrain',
            alveoles: r.alveolesComm,
            unitesExtra: r.resteUnitesComm,
            felesCasses: r.oeufsFelesCasses,
            sales: r.oeufsSales,
            petits: r.oeufsPetits,
            alimentKg: r.quantiteAlimentKg,
            morts: r.nbMorts,
            motifMortalite: r.motifMortalite,
            tauxPonteCumulePct: r.tauxPontePct,
            synced: true,
            valideChef: true,
            commentaire: r.commentaireNet,
          ),
        );
      }

      if (!mounted) return;
      setState(() {
        _activeLots = lots;
        _releves
          ..clear()
          ..addAll(entries);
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

  final List<_ChefReleveEntry> _releves = [
    _ChefReleveEntry(
      id: 'REL-105',
      dateLabel: 'Aujourd\'hui • 13:12',
      isToday: true,
      lotCode: 'LOT-2026-01',
      batiment: 'BAT-A • Nord A',
      passage: 'Midi',
      auteur: 'Moussa Traoré (Agent)',
      alveoles: 18,
      unitesExtra: 6,
      felesCasses: 2,
      sales: 1,
      petits: 2,
      alimentKg: 80,
      morts: 0,
      motifMortalite: null,
      tauxPonteCumulePct: 86.2,
      synced: false,
      valideChef: false,
      commentaire: 'Bonne activité dans le bâtiment, abreuvoirs vérifiés.',
    ),
    _ChefReleveEntry(
      id: 'REL-104',
      dateLabel: 'Aujourd\'hui • 08:42',
      isToday: true,
      lotCode: 'LOT-2026-02',
      batiment: 'BAT-B • Est B',
      passage: 'Matin',
      auteur: 'Awa Diallo (Agent)',
      alveoles: 20,
      unitesExtra: 0,
      felesCasses: 6,
      sales: 2,
      petits: 3,
      alimentKg: 85,
      morts: 1,
      motifMortalite: 'CHALEUR',
      tauxPonteCumulePct: 41.0,
      synced: false,
      valideChef: false,
      commentaire: 'Légère hausse des œufs fêlés sur les pondoirs côté Est.',
    ),
    _ChefReleveEntry(
      id: 'REL-103',
      dateLabel: 'Aujourd\'hui • 07:55',
      isToday: true,
      lotCode: 'LOT-2026-01',
      batiment: 'BAT-A • Nord A',
      passage: 'Matin',
      auteur: 'Moussa Traoré (Agent)',
      alveoles: 24,
      unitesExtra: 0,
      felesCasses: 2,
      sales: 1,
      petits: 3,
      alimentKg: 90,
      morts: 1,
      motifMortalite: 'NATURELLE',
      tauxPonteCumulePct: 48.6,
      synced: true,
      valideChef: true,
      commentaire: 'RAS.',
    ),
    _ChefReleveEntry(
      id: 'REL-102',
      dateLabel: 'Aujourd\'hui • 08:04',
      isToday: true,
      lotCode: 'LOT-2026-03',
      batiment: 'BAT-C • Poussinière',
      passage: 'Matin',
      auteur: 'Moussa Traoré (Agent)',
      alveoles: 0,
      unitesExtra: 0,
      felesCasses: 0,
      sales: 0,
      petits: 0,
      alimentKg: 65,
      morts: 0,
      motifMortalite: null,
      tauxPonteCumulePct: 0.0,
      synced: true,
      valideChef: true,
      commentaire: 'Distribution aliment démarrage complète.',
    ),
    _ChefReleveEntry(
      id: 'REL-101',
      dateLabel: 'Hier • 17:40',
      isToday: false,
      lotCode: 'LOT-2026-01',
      batiment: 'BAT-A • Nord A',
      passage: 'Soir',
      auteur: 'Moussa Traoré (Agent)',
      alveoles: 14,
      unitesExtra: 12,
      felesCasses: 1,
      sales: 0,
      petits: 1,
      alimentKg: 0,
      morts: 0,
      motifMortalite: null,
      tauxPonteCumulePct: 93.4,
      synced: true,
      valideChef: true,
      commentaire: 'Dernière ramasse du soir, cumul conforme à la norme.',
    ),
  ];

  List<_ChefReleveEntry> get _todayReleves =>
      _releves.where((r) => r.isToday).toList();

  List<_ChefReleveEntry> get _filteredReleves {
    return _releves.where((r) {
      if (_lotFilter != 'Tous' && r.lotCode != _lotFilter) return false;
      if (_onlyAnomalies && !r.hasAnomalie) return false;
      return true;
    }).toList();
  }

  void _toggleValidate(_ChefReleveEntry entry) {
    setState(() {
      final idx = _releves.indexWhere((r) => r.id == entry.id);
      if (idx != -1) {
        _releves[idx] = _releves[idx].copyWith(valideChef: !_releves[idx].valideChef);
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          entry.valideChef
              ? 'Validation retirée pour ${entry.lotCode} (${entry.passage}).'
              : 'Relevé ${entry.lotCode} (${entry.passage}) contrôlé et validé.',
        ),
        backgroundColor: AppTheme.primaryGreen,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _openDetailSheet(_ChefReleveEntry entry) {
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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${entry.lotCode} • Passage ${entry.passage}',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          '${entry.batiment} • ${entry.dateLabel}',
                          style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                        ),
                      ],
                    ),
                  ),
                  _StatusPill(
                    label: entry.valideChef ? 'Validé' : 'À vérifier',
                    color: entry.valideChef ? AppTheme.primaryGreen : AppTheme.accentAmber,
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
                    _DetailRow(label: 'Saisi par', value: entry.auteur),
                    const Divider(height: 16),
                    _DetailRow(
                      label: 'Œufs commercialisables',
                      value: '${entry.alveoles} alv. + ${entry.unitesExtra} u (${entry.totalOeufsComm} œufs)',
                      valueColor: AppTheme.primaryGreen,
                    ),
                    const Divider(height: 16),
                    _DetailRow(
                      label: 'Tri (Fêlés / Sales / Petits)',
                      value: '${entry.felesCasses} / ${entry.sales} / ${entry.petits}',
                      valueColor: entry.felesCasses >= 5 ? AppTheme.accentAmber : null,
                    ),
                    const Divider(height: 16),
                    _DetailRow(
                      label: 'Aliment distribué',
                      value: '${entry.alimentKg.toStringAsFixed(0)} kg',
                    ),
                    const Divider(height: 16),
                    _DetailRow(
                      label: 'Mortalité',
                      value: entry.morts == 0
                          ? '0 sujet'
                          : '${entry.morts} sujet(s) (${entry.motifMortalite ?? "Autre"})',
                      valueColor: entry.morts > 0 ? AppTheme.dangerRed : null,
                    ),
                    const Divider(height: 16),
                    _DetailRow(
                      label: 'Synchronisation',
                      value: entry.synced ? 'Synchronisé serveur' : 'En attente de sync',
                      valueColor: entry.synced ? AppTheme.primaryGreen : AppTheme.infoBlue,
                    ),
                  ],
                ),
              ),
              if (entry.commentaire != null && entry.commentaire!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Observation terrain',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(entry.commentaire!, style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
              ],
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
                        _toggleValidate(entry);
                      },
                      icon: Icon(
                        entry.valideChef ? Icons.undo_rounded : Icons.verified_outlined,
                        size: 18,
                      ),
                      label: Text(entry.valideChef ? 'Dévalider' : 'Valider'),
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

  void _openNewReleveModal() {
    final authVm = context.read<AuthViewModel>();
    final previewLots = const [
      LotModel(
        id: 1,
        fermeId: 1,
        batimentId: 1,
        batimentCode: 'BAT-A',
        batimentNom: 'Nord A',
        soucheId: 1,
        soucheNom: 'ISA Brown',
        codeLot: 'LOT-2026-01',
        dateArrivee: '2026-06-01',
        effectifInitial: 1500,
        effectifPresent: 1480,
        ageInitialSemaines: 18,
        ageActuelSemaines: 30,
        phase: 'PIC_PONTE',
      ),
      LotModel(
        id: 2,
        fermeId: 1,
        batimentId: 2,
        batimentCode: 'BAT-B',
        batimentNom: 'Est B',
        soucheId: 2,
        soucheNom: 'Lohmann Brown',
        codeLot: 'LOT-2026-02',
        dateArrivee: '2026-07-15',
        effectifInitial: 1500,
        effectifPresent: 1462,
        ageInitialSemaines: 18,
        ageActuelSemaines: 24,
        phase: 'ENTREE_PONTE',
      ),
      LotModel(
        id: 3,
        fermeId: 1,
        batimentId: 3,
        batimentCode: 'BAT-C',
        batimentNom: 'Poussinière C',
        soucheId: 1,
        soucheNom: 'ISA Brown',
        codeLot: 'LOT-2026-03',
        dateArrivee: '2026-11-10',
        effectifInitial: 920,
        effectifPresent: 900,
        ageInitialSemaines: 10,
        ageActuelSemaines: 12,
        phase: 'DEMARRAGE',
      ),
    ];
    final availableLots = authVm.isPreviewMode ? previewLots : _activeLots;
    if (availableLots.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aucun lot actif disponible pour noter un ramassage.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    LotModel selectedLot = availableLots.first;
    String selectedPassage = 'Soir';
    final alvCtrl = TextEditingController(text: '16');
    final unitesCtrl = TextEditingController(text: '0');
    final cassesCtrl = TextEditingController(text: '0');
    final salesCtrl = TextEditingController(text: '0');
    final alimentCtrl = TextEditingController(text: '75');
    final mortsCtrl = TextEditingController(text: '0');
    final obsCtrl = TextEditingController();
    String selectedMotif = _motifsMortalite.first;
    bool showMotif = false;
    bool saving = false;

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
                  const Text(
                    'Noter un ramassage',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<int>(
                    initialValue: selectedLot.id,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Lot / Poulailler',
                      prefixIcon: Icon(Icons.egg_outlined),
                    ),
                    items: availableLots
                        .map(
                          (l) => DropdownMenuItem(
                            value: l.id,
                            child: Text(
                              '${l.codeLot} (${l.batimentCode})',
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setModalState(
                          () => selectedLot = availableLots.firstWhere((l) => l.id == v),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Créneau de passage',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: _passages.map((p) {
                      final active = selectedPassage == p;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: p == _passages.last ? 0 : 8),
                          child: ChoiceChip(
                            label: Center(child: Text(p)),
                            selected: active,
                            selectedColor: AppTheme.primaryGreen,
                            checkmarkColor: Colors.white,
                            backgroundColor: Colors.white,
                            labelStyle: TextStyle(
                              color: active ? Colors.white : Colors.black87,
                              fontWeight: FontWeight.w700,
                            ),
                            onSelected: (_) => setModalState(() => selectedPassage = p),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: alvCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Alvéoles (×30)',
                            prefixIcon: Icon(Icons.grid_view_rounded),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: unitesCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Reste unités',
                            prefixIcon: Icon(Icons.exposure_plus_1_rounded),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: cassesCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Fêlés / Cassés',
                            prefixIcon: Icon(Icons.broken_image_outlined),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: salesCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Sales / Petits',
                            prefixIcon: Icon(Icons.filter_alt_outlined),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: alimentCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Aliment (kg)',
                            prefixIcon: Icon(Icons.grain_rounded),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: mortsCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Mortalité',
                            prefixIcon: Icon(Icons.warning_amber_rounded),
                          ),
                          onChanged: (v) {
                            final parsed = int.tryParse(v.trim()) ?? 0;
                            setModalState(() => showMotif = parsed > 0);
                          },
                        ),
                      ),
                    ],
                  ),
                  if (showMotif) ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedMotif,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Motif de mortalité (obligatoire)',
                        prefixIcon: Icon(Icons.medical_information_outlined),
                      ),
                      items: _motifsMortalite
                          .map(
                            (m) => DropdownMenuItem(
                              value: m,
                              child: Text(m, overflow: TextOverflow.ellipsis),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setModalState(() => selectedMotif = v);
                      },
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: obsCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Observation (optionnel)',
                      hintText: 'Ex : Contrôle qualité coquille ok',
                      prefixIcon: Icon(Icons.notes_rounded),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: saving
                          ? null
                          : () async {
                              final alv = int.tryParse(alvCtrl.text.trim()) ?? 0;
                              final u = int.tryParse(unitesCtrl.text.trim()) ?? 0;
                              final casses = int.tryParse(cassesCtrl.text.trim()) ?? 0;
                              final sales = int.tryParse(salesCtrl.text.trim()) ?? 0;
                              final alim = double.tryParse(alimentCtrl.text.trim().replaceAll(',', '.')) ?? 0;
                              final morts = int.tryParse(mortsCtrl.text.trim()) ?? 0;

                              if (authVm.isPreviewMode) {
                                final now = TimeOfDay.now();
                                final hh = now.hour.toString().padLeft(2, '0');
                                final mm = now.minute.toString().padLeft(2, '0');
                                setState(() {
                                  _releves.insert(
                                    0,
                                    _ChefReleveEntry(
                                      id: 'REL-${106 + _releves.length}',
                                      dateLabel: 'Aujourd\'hui • $hh:$mm',
                                      isToday: true,
                                      lotCode: selectedLot.codeLot,
                                      batiment: '${selectedLot.batimentCode} • ${selectedLot.batimentNom}',
                                      passage: selectedPassage,
                                      auteur: 'Chef d\'Élevage (Direct)',
                                      alveoles: alv,
                                      unitesExtra: u,
                                      felesCasses: casses,
                                      sales: sales,
                                      petits: 0,
                                      alimentKg: alim,
                                      morts: morts,
                                      motifMortalite: morts > 0 ? selectedMotif : null,
                                      tauxPonteCumulePct: 91.5,
                                      synced: false,
                                      valideChef: true,
                                      commentaire: obsCtrl.text.trim().isEmpty ? null : obsCtrl.text.trim(),
                                    ),
                                  );
                                });
                                widget.onReleveSavedLocally();
                                Navigator.pop(ctx);
                              } else {
                                final fermeId = authVm.activeFerme?.id;
                                if (fermeId == null) return;
                                setModalState(() => saving = true);
                                try {
                                  await context.read<ElevageRepository>().saveReleveOfflineFirst(
                                        fermeId: fermeId,
                                        lotId: selectedLot.id,
                                        codeLot: selectedLot.codeLot,
                                        dateReleve: todayIsoDate(),
                                        passage: selectedPassage,
                                        alveolesCommercialisables: alv,
                                        oeufsCommercialisablesExtra: u,
                                        oeufsFelesCasses: casses,
                                        oeufsSales: sales,
                                        quantiteAlimentKg: alim,
                                        nbMorts: morts,
                                        motifMortalite: morts > 0 ? selectedMotif : null,
                                        commentaire: obsCtrl.text.trim(),
                                      );
                                  widget.onReleveSavedLocally();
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
                                title: 'Ramassage enregistré !',
                                subtitle: '${selectedLot.codeLot} • Passage $selectedPassage',
                                highlight: '$alv alvéole(s)${u > 0 ? " + $u œuf(s)" : ""}',
                                details: 'Aliment : ${alim.toStringAsFixed(0)} kg • Mortes : $morts',
                                icon: Icons.egg_rounded,
                              );
                            },
                      icon: const Icon(Icons.save_outlined),
                      label: Text(saving ? 'Enregistrement...' : 'Enregistrer le ramassage'),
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

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final today = _todayReleves;
    final totalOeufsJour = today.fold<int>(0, (acc, r) => acc + r.totalOeufsComm);
    final totalAlvJour = totalOeufsJour ~/ 30;
    final resteOeufsJour = totalOeufsJour % 30;
    final totalAlimentJour = today.fold<double>(0, (acc, r) => acc + r.alimentKg);
    final totalMortsJour = today.fold<int>(0, (acc, r) => acc + r.morts);
    final totalCassesJour = today.fold<int>(0, (acc, r) => acc + r.felesCasses);
    final aVerifierCount = _releves.where((r) => !r.valideChef).length;

    final lotCodes = <String>[
      'Tous',
      ...{for (final r in _releves) r.lotCode},
    ];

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
        // 1. Bandeau cumul temps réel du jour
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Total ramassé aujourd\'hui',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (aVerifierCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$aVerifierCount à vérifier',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _SummaryMiniBox(
                      label: 'Récolte',
                      value: '$totalAlvJour alv.',
                      sub: resteOeufsJour > 0 ? '+$resteOeufsJour u ($totalOeufsJour)' : '$totalOeufsJour œufs',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SummaryMiniBox(
                      label: 'Aliment',
                      value: '${totalAlimentJour.toStringAsFixed(0)} kg',
                      sub: '${today.length} passages',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SummaryMiniBox(
                      label: 'Mortes / Cassés',
                      value: '$totalMortsJour morte(s)',
                      sub: '$totalCassesJour cassés',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // 2. Barre d'action + bouton Saisir
        Row(
          children: [
            const Expanded(
              child: Text(
                'Ramassages du jour',
                style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
              ),
            ),
            FilledButton.icon(
              onPressed: _openNewReleveModal,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Noter'),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // 3. Filtres par lot + filtre Anomalies
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final lot in lotCodes)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(lot),
                    selected: _lotFilter == lot,
                    selectedColor: AppTheme.primaryGreen,
                    checkmarkColor: Colors.white,
                    backgroundColor: Colors.white,
                    labelStyle: TextStyle(
                      color: _lotFilter == lot ? Colors.white : Colors.grey.shade800,
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                    ),
                    onSelected: (_) => setState(() => _lotFilter = lot),
                  ),
                ),
              FilterChip(
                label: const Text('Problèmes'),
                selected: _onlyAnomalies,
                selectedColor: AppTheme.dangerRed,
                checkmarkColor: Colors.white,
                backgroundColor: Colors.white,
                labelStyle: TextStyle(
                  color: _onlyAnomalies ? Colors.white : AppTheme.dangerRed,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
                side: BorderSide(
                  color: _onlyAnomalies ? AppTheme.dangerRed : AppTheme.dangerRed.withValues(alpha: 0.4),
                ),
                onSelected: (v) => setState(() => _onlyAnomalies = v),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // 4. Liste des passages
        if (_filteredReleves.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(Icons.fact_check_outlined, size: 40, color: Colors.grey.shade400),
                  const SizedBox(height: 8),
                  const Text(
                    'Aucun relevé correspondant',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Essayez un autre filtre ou saisissez un nouveau passage.',
                    style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          )
        else
          for (final entry in _filteredReleves) ...[
            _ReleveCard(
              entry: entry,
              onTap: () => _openDetailSheet(entry),
              onQuickValidate: () => _toggleValidate(entry),
            ),
            const SizedBox(height: 10),
          ],
      ],
      ),
    );
  }
}

class _SummaryMiniBox extends StatelessWidget {
  const _SummaryMiniBox({
    required this.label,
    required this.value,
    required this.sub,
  });

  final String label;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
          const SizedBox(height: 2),
          Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w900),
          ),
          Text(
            sub,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 10.5),
          ),
        ],
      ),
    );
  }
}

class _ReleveCard extends StatelessWidget {
  const _ReleveCard({
    required this.entry,
    required this.onTap,
    required this.onQuickValidate,
  });

  final _ChefReleveEntry entry;
  final VoidCallback onTap;
  final VoidCallback onQuickValidate;

  @override
  Widget build(BuildContext context) {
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
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: (entry.hasAnomalie ? AppTheme.dangerRed : AppTheme.primaryGreen)
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      entry.hasAnomalie ? Icons.report_problem_outlined : Icons.assignment_outlined,
                      color: entry.hasAnomalie ? AppTheme.dangerRed : AppTheme.primaryGreen,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                entry.lotCode,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                entry.passage,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.grey.shade800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${entry.dateLabel} • ${entry.auteur}',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  _StatusPill(
                    label: entry.valideChef ? 'Validé' : 'À vérifier',
                    color: entry.valideChef ? AppTheme.primaryGreen : AppTheme.accentAmber,
                  ),
                ],
              ),
              const SizedBox(height: 11),
              Wrap(
                spacing: 7,
                runSpacing: 6,
                children: [
                  _MetricChip(
                    icon: Icons.egg_outlined,
                    label: entry.unitesExtra > 0
                        ? '${entry.alveoles} alv. +${entry.unitesExtra}'
                        : '${entry.alveoles} alvéoles',
                    color: AppTheme.primaryGreen,
                  ),
                  _MetricChip(
                    icon: Icons.grain_rounded,
                    label: '${entry.alimentKg.toStringAsFixed(0)} kg',
                    color: AppTheme.infoBlue,
                  ),
                  if (entry.felesCasses > 0)
                    _MetricChip(
                      icon: Icons.broken_image_outlined,
                      label: '${entry.felesCasses} fêlés',
                      color: entry.felesCasses >= 5 ? AppTheme.accentAmber : Colors.grey.shade700,
                    ),
                  if (entry.morts > 0)
                    _MetricChip(
                      icon: Icons.warning_amber_rounded,
                      label: '${entry.morts} mort(s) • ${entry.motifMortalite ?? ""}',
                      color: AppTheme.dangerRed,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    entry.synced ? Icons.cloud_done_outlined : Icons.schedule_rounded,
                    size: 14,
                    color: entry.synced ? AppTheme.primaryGreen : AppTheme.infoBlue,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      entry.synced ? 'Synchronisé' : 'En attente de sync',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: entry.synced ? Colors.grey.shade600 : AppTheme.infoBlue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (!entry.valideChef)
                    TextButton.icon(
                      onPressed: onQuickValidate,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                      label: const Text('Valider', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});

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
        style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: 11.8, fontWeight: FontWeight.w700, color: color),
          ),
        ],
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

class _ChefReleveEntry {
  const _ChefReleveEntry({
    required this.id,
    required this.dateLabel,
    required this.isToday,
    required this.lotCode,
    required this.batiment,
    required this.passage,
    required this.auteur,
    required this.alveoles,
    required this.unitesExtra,
    required this.felesCasses,
    required this.sales,
    required this.petits,
    required this.alimentKg,
    required this.morts,
    required this.motifMortalite,
    required this.tauxPonteCumulePct,
    required this.synced,
    required this.valideChef,
    this.commentaire,
  });

  final String id;
  final String dateLabel;
  final bool isToday;
  final String lotCode;
  final String batiment;
  final String passage;
  final String auteur;
  final int alveoles;
  final int unitesExtra;
  final int felesCasses;
  final int sales;
  final int petits;
  final double alimentKg;
  final int morts;
  final String? motifMortalite;
  final double tauxPonteCumulePct;
  final bool synced;
  final bool valideChef;
  final String? commentaire;

  int get totalOeufsComm => alveoles * 30 + unitesExtra;
  bool get hasAnomalie => morts > 0 || felesCasses >= 5;

  _ChefReleveEntry copyWith({bool? valideChef}) {
    return _ChefReleveEntry(
      id: id,
      dateLabel: dateLabel,
      isToday: isToday,
      lotCode: lotCode,
      batiment: batiment,
      passage: passage,
      auteur: auteur,
      alveoles: alveoles,
      unitesExtra: unitesExtra,
      felesCasses: felesCasses,
      sales: sales,
      petits: petits,
      alimentKg: alimentKg,
      morts: morts,
      motifMortalite: motifMortalite,
      tauxPonteCumulePct: tauxPonteCumulePct,
      synced: synced,
      valideChef: valideChef ?? this.valideChef,
      commentaire: commentaire,
    );
  }
}
