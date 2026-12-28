import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/success_popup.dart';
import '../../../../data/repositories/elevage_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../../domain/models/elevage_models.dart';
import '../../auth/view_models/auth_view_model.dart';
import '../../common/lot_transfer_sheet.dart';

/// Page 2 du Chef d'Élevage : Gestion des Lots (Bandes) & Bâtiments (Poulaillers).
/// Vue technique (sans coûts d'achat ni clôture de lot, cette dernière étant réservée au Propriétaire).
class ChefLotsTab extends StatefulWidget {
  const ChefLotsTab({
    super.key,
    required this.onNavigateTab,
  });

  final ValueChanged<int> onNavigateTab;

  @override
  State<ChefLotsTab> createState() => _ChefLotsTabState();
}

class _ChefLotsTabState extends State<ChefLotsTab> {
  int _subTabIndex = 0; // 0: Lots, 1: Bâtiments
  String _lotFilter = 'Actifs'; // Actifs | Clôturés | Tous
  bool _isLoading = false;
  bool _hasLoadedOnce = false;
  String? _error;

  List<SoucheModel> _souches = const [
    SoucheModel(id: 1, nom: 'ISA Brown'),
    SoucheModel(id: 2, nom: 'Lohmann Brown'),
  ];

  final List<_ChefBatiment> _batiments = [
    _ChefBatiment(
      id: 1,
      code: 'BAT-A',
      nom: 'Poulailler Nord A',
      capaciteMax: 2000,
      occupants: 1480,
      statut: 'OCCUPE',
      lotCode: 'LOT-2026-01',
    ),
    _ChefBatiment(
      id: 2,
      code: 'BAT-B',
      nom: 'Poulailler Est B',
      capaciteMax: 2000,
      occupants: 1462,
      statut: 'OCCUPE',
      lotCode: 'LOT-2026-02',
    ),
    _ChefBatiment(
      id: 3,
      code: 'BAT-C',
      nom: 'Poussinière C',
      capaciteMax: 1200,
      occupants: 900,
      statut: 'OCCUPE',
      lotCode: 'LOT-2026-03',
    ),
    _ChefBatiment(
      id: 4,
      code: 'BAT-D',
      nom: 'Poulailler Sud D',
      capaciteMax: 1500,
      occupants: 0,
      statut: 'LIBRE',
      lotCode: null,
    ),
  ];

  final List<_ChefLot> _lots = [
    _ChefLot(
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
      phase: 'PIC_PONTE',
    ),
    _ChefLot(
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
      phase: 'ENTREE_PONTE',
    ),
    _ChefLot(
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
      phase: 'DEMARRAGE',
    ),
    _ChefLot(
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
      phase: 'CLOTURE',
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

      // Dernier taux de ponte / conso connus par lot
      final latestReleveByLot = <int, ReleveModel>{};
      for (final r in releves) {
        latestReleveByLot.putIfAbsent(r.lotId, () => r);
      }

      // Association bâtiment -> occupants cumulés et lot actif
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
              return _ChefBatiment(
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
              return _ChefLot(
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
                phase: l.phase,
                alerteCapacite: l.alerteCapacite,
                messageCapacite: l.messageCapacite,
              );
            }),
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

  List<_ChefLot> get _filteredLots {
    return switch (_lotFilter) {
      'Actifs' => _lots.where((l) => l.phase != 'CLOTURE').toList(),
      'Clôturés' => _lots.where((l) => l.phase == 'CLOTURE').toList(),
      _ => _lots,
    };
  }

  static String _phaseLabel(String phase) {
    return switch (phase) {
      'DEMARRAGE' => 'Démarrage',
      'ENTREE_PONTE' => 'Entrée en ponte',
      'PIC_PONTE' => 'Pic de ponte',
      'REFORME' => 'Fin de ponte',
      'CLOTURE' => 'Clôturé',
      _ => phase,
    };
  }

  static Color _phaseColor(String phase) {
    return switch (phase) {
      'DEMARRAGE' => AppTheme.accentAmber,
      'ENTREE_PONTE' => AppTheme.infoBlue,
      'PIC_PONTE' => AppTheme.primaryGreen,
      'REFORME' => Colors.deepOrange,
      'CLOTURE' => Colors.grey,
      _ => AppTheme.primaryGreen,
    };
  }

  static String _batStatutLabel(String statut) {
    return switch (statut) {
      'OCCUPE' => 'Occupé',
      'LIBRE' => 'Libre',
      'MAINTENANCE' => 'Nettoyage / Repos',
      _ => statut,
    };
  }

  static Color _batStatutColor(String statut) {
    return switch (statut) {
      'OCCUPE' => AppTheme.primaryGreen,
      'LIBRE' => AppTheme.infoBlue,
      'MAINTENANCE' => AppTheme.accentAmber,
      _ => Colors.grey,
    };
  }

  void _openChangePhaseModal(_ChefLot lot) {
    const editablePhases = ['DEMARRAGE', 'ENTREE_PONTE', 'PIC_PONTE', 'REFORME'];
    String selectedPhase = editablePhases.contains(lot.phase) ? lot.phase : 'PIC_PONTE';
    bool saving = false;

    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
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
                Text(
                  'Changer la phase • ${lot.codeLot}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  '${lot.batimentNom} • ${lot.souche} (${formatAgeLotCourt(lot.ageJours)})',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: editablePhases.map((p) {
                    final active = selectedPhase == p;
                    final color = _phaseColor(p);
                    return ChoiceChip(
                      label: Text(_phaseLabel(p)),
                      selected: active,
                      selectedColor: color,
                      checkmarkColor: Colors.white,
                      labelStyle: TextStyle(
                        color: active ? Colors.white : Colors.black87,
                        fontWeight: FontWeight.w700,
                      ),
                      onSelected: (_) => setModalState(() => selectedPhase = p),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.lock_outline_rounded, size: 18, color: Colors.grey.shade700),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'La clôture définitive d\'un lot est réservée au Propriétaire.',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: saving
                        ? null
                        : () async {
                            final authVm = context.read<AuthViewModel>();
                            if (authVm.isPreviewMode) {
                              setState(() {
                                final idx = _lots.indexWhere((l) => l.codeLot == lot.codeLot);
                                if (idx != -1) {
                                  _lots[idx] = _lots[idx].copyWith(phase: selectedPhase);
                                }
                              });
                              Navigator.pop(ctx);
                            } else {
                              final fermeId = authVm.activeFerme?.id;
                              if (fermeId == null) return;
                              setModalState(() => saving = true);
                              try {
                                await context
                                    .read<ElevageRepository>()
                                    .updatePhaseLot(fermeId, lot.id, selectedPhase);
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
                              title: 'Étape mise à jour !',
                              subtitle: lot.codeLot,
                              highlight: _phaseLabel(selectedPhase),
                              icon: Icons.timeline_rounded,
                            );
                          },
                    child: Text(saving ? 'Enregistrement...' : 'Enregistrer la phase'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openLotDetailSheet(_ChefLot lot) {
    final surviePct = (lot.effectifPresent / lot.effectifInitial) * 100;
    final pertes = lot.effectifInitial - lot.effectifPresent;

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
                          lot.codeLot,
                          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          '${lot.batimentCode} • ${lot.batimentNom}',
                          style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                        ),
                      ],
                    ),
                  ),
                  _Badge(
                    label: _phaseLabel(lot.phase),
                    color: _phaseColor(lot.phase),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F8F5),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    _InfoRow(label: 'Souche génétique', value: lot.souche),
                    const Divider(height: 16),
                    _InfoRow(label: 'Date de mise en place', value: lot.dateArrivee),
                    const Divider(height: 16),
                    _InfoRow(label: 'Âge actuel', value: formatAgeLotLong(lot.ageJours)),
                    const Divider(height: 16),
                    _InfoRow(
                      label: 'Effectif présent / initial',
                      value: '${lot.effectifPresent} / ${lot.effectifInitial} (${surviePct.toStringAsFixed(1)} %)',
                    ),
                    const Divider(height: 16),
                    _InfoRow(
                      label: 'Pertes cumulées',
                      value: '$pertes sujet(s)',
                      valueColor: pertes > 30 ? AppTheme.dangerRed : null,
                    ),
                    const Divider(height: 16),
                    _InfoRow(
                      label: 'Taux de ponte actuel',
                      value: lot.phase == 'DEMARRAGE'
                          ? 'Hors ponte (démarrage)'
                          : '${lot.tauxPontePct.toStringAsFixed(1)} %',
                      valueColor: AppTheme.primaryGreen,
                    ),
                    const Divider(height: 16),
                    _InfoRow(
                      label: 'Consommation moyenne',
                      value: '${lot.consoG.toStringAsFixed(1)} g / sujet / j',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                      onPressed: () {
                        Navigator.pop(ctx);
                        widget.onNavigateTab(2);
                      },
                      icon: const Icon(Icons.edit_note_rounded, size: 18),
                      label: const Text('Ramassages'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                      onPressed: () {
                        Navigator.pop(ctx);
                        widget.onNavigateTab(3);
                      },
                      icon: const Icon(Icons.vaccines_outlined, size: 18),
                      label: const Text('Vaccins'),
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

  void _openCreateLotModal() {
    if (_batiments.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Créez d\'abord un poulailler libre dans l\'onglet Poulaillers.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final freeBats = _batiments.where((b) => b.statut == 'LIBRE').toList();
    final codeCtrl = TextEditingController(text: 'LOT-${DateTime.now().year}-${(_lots.length + 1).toString().padLeft(2, '0')}');
    final effCtrl = TextEditingController(text: '1200');
    final ageCtrl = TextEditingController(text: '1');
    bool ageEnJours = true;
    SoucheModel selectedSouche = _souches.first;
    String selectedPhase = 'DEMARRAGE';
    _ChefBatiment selectedBat = freeBats.isNotEmpty ? freeBats.first : _batiments.first;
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
                    'Nouveau lot (bande)',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Code du lot',
                      prefixIcon: Icon(Icons.tag_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: selectedBat.id,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Bâtiment d\'accueil',
                      prefixIcon: Icon(Icons.home_work_outlined),
                    ),
                    items: _batiments
                        .map(
                          (b) => DropdownMenuItem(
                            value: b.id,
                            child: Text(
                              '${b.code} • ${b.nom} (${_batStatutLabel(b.statut)})',
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      final found = _batiments.firstWhere((b) => b.id == v);
                      setModalState(() => selectedBat = found);
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: selectedSouche.id,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Souche',
                      prefixIcon: Icon(Icons.pets_outlined),
                    ),
                    items: _souches
                        .map(
                          (s) => DropdownMenuItem(
                            value: s.id,
                            child: Text(s.nom, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      final found = _souches.firstWhere((s) => s.id == v);
                      setModalState(() => selectedSouche = found);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: effCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Effectif initial',
                      prefixIcon: Icon(Icons.groups_outlined),
                    ),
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
                            prefixIcon: const Icon(Icons.calendar_today_outlined),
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
                  DropdownButtonFormField<String>(
                    initialValue: selectedPhase,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Phase initiale',
                      prefixIcon: Icon(Icons.timeline_rounded),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'DEMARRAGE',
                        child: Text('Démarrage', overflow: TextOverflow.ellipsis),
                      ),
                      DropdownMenuItem(
                        value: 'ENTREE_PONTE',
                        child: Text('Entrée en ponte', overflow: TextOverflow.ellipsis),
                      ),
                      DropdownMenuItem(
                        value: 'PIC_PONTE',
                        child: Text('Pic de ponte', overflow: TextOverflow.ellipsis),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setModalState(() => selectedPhase = v);
                    },
                  ),
                  const SizedBox(height: 18),
                  Builder(
                    builder: (_) {
                      final effVal = int.tryParse(effCtrl.text.trim()) ?? 0;
                      final rawAge = int.tryParse(ageCtrl.text.trim()) ?? 0;
                      final ageJoursVal = ageEnJours ? rawAge : rawAge * 7;
                      final ageSemVal = ageJoursVal ~/ 7;
                      final maxCap = capaciteAutoriseeParAge(selectedBat.capaciteMax, ageSemVal);
                      final placesRest = (maxCap - selectedBat.occupants).clamp(0, 999999);
                      final overCap = effVal <= 0 || effVal > placesRest;
                      return SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: (saving || overCap)
                              ? null
                              : () async {
                                  final code = codeCtrl.text.trim();
                                  final eff = int.tryParse(effCtrl.text.trim()) ?? 1000;
                                  final raw = int.tryParse(ageCtrl.text.trim()) ?? 0;
                                  final ageJours = ageEnJours ? raw : raw * 7;
                                  if (code.isEmpty) return;

                                  final authVm = context.read<AuthViewModel>();
                                  if (authVm.isPreviewMode) {
                                    final batIdx = _batiments.indexWhere((b) => b.id == selectedBat.id);
                                    setState(() {
                                      _lots.insert(
                                        0,
                                        _ChefLot(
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
                                          tauxPontePct: selectedPhase == 'DEMARRAGE' ? 0.0 : 82.0,
                                          consoG: selectedPhase == 'DEMARRAGE' ? 75.0 : 112.0,
                                          phase: selectedPhase,
                                        ),
                                      );
                                      if (batIdx != -1) {
                                        _batiments[batIdx] = selectedBat.copyWith(
                                          occupants: selectedBat.occupants + eff,
                                          statut: 'OCCUPE',
                                          lotCode: code,
                                        );
                                      }
                                    });
                                    Navigator.pop(ctx);
                                  } else {
                                    final fermeId = authVm.activeFerme?.id;
                                    if (fermeId == null) return;
                                    setModalState(() => saving = true);
                                    try {
                                      final repo = context.read<ElevageRepository>();
                                      final created = await repo.createLot(
                                        fermeId,
                                        batimentId: selectedBat.id,
                                        soucheId: selectedSouche.id,
                                        codeLot: code,
                                        dateArrivee: todayIsoDate(),
                                        effectifInitial: eff,
                                        ageInitialSemaines: ageEnJours ? 0 : raw,
                                        ageInitialJours: ageEnJours ? raw : 0,
                                      );
                                      if (created.phase != selectedPhase) {
                                        await repo.updatePhaseLot(fermeId, created.id, selectedPhase);
                                      }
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
                                    details: 'Phase : ${_phaseLabel(selectedPhase)}',
                                    icon: Icons.egg_rounded,
                                  );
                                },
                          icon: const Icon(Icons.check_rounded),
                          label: Text(saving ? 'Création...' : 'Créer le lot'),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openTransferModal(_ChefLot lot) async {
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
            final srcLotIdx = _lots.indexWhere((l) => l.id == lot.id);
            final srcBatIdx = _batiments.indexWhere((b) => b.id == lot.batimentId);
            final dstBatIdx = _batiments.indexWhere((b) => b.id == dest.id);
            if (isFull && srcLotIdx != -1) {
              _lots[srcLotIdx] = _ChefLot(
                id: lot.id,
                batimentId: dest.id,
                codeLot: lot.codeLot,
                batimentCode: dest.code,
                batimentNom: dest.nom,
                souche: lot.souche,
                dateArrivee: lot.dateArrivee,
                effectifInitial: lot.effectifInitial,
                effectifPresent: lot.effectifPresent,
                ageJours: lot.ageJours,
                tauxPontePct: lot.tauxPontePct,
                consoG: lot.consoG,
                phase: lot.phase,
              );
              if (srcBatIdx != -1) {
                _batiments[srcBatIdx] = _batiments[srcBatIdx].copyWith(
                  occupants: (_batiments[srcBatIdx].occupants - submission.quantite).clamp(0, 999999),
                  statut: 'LIBRE',
                  lotCode: null,
                );
              }
            } else if (srcLotIdx != -1) {
              final rest = lot.effectifPresent - submission.quantite;
              _lots[srcLotIdx] = _ChefLot(
                id: lot.id,
                batimentId: lot.batimentId,
                codeLot: lot.codeLot,
                batimentCode: lot.batimentCode,
                batimentNom: lot.batimentNom,
                souche: lot.souche,
                dateArrivee: lot.dateArrivee,
                effectifInitial: (lot.effectifInitial - submission.quantite).clamp(rest, 999999),
                effectifPresent: rest,
                ageJours: lot.ageJours,
                tauxPontePct: lot.tauxPontePct,
                consoG: lot.consoG,
                phase: lot.phase,
              );
              _lots.insert(
                0,
                _ChefLot(
                  id: _lots.length + 20,
                  batimentId: dest.id,
                  codeLot: (submission.nouveauCodeLot?.isNotEmpty ?? false)
                      ? submission.nouveauCodeLot!
                      : '${lot.codeLot}-T1',
                  batimentCode: dest.code,
                  batimentNom: dest.nom,
                  souche: lot.souche,
                  dateArrivee: lot.dateArrivee,
                  effectifInitial: submission.quantite,
                  effectifPresent: submission.quantite,
                  ageJours: lot.ageJours,
                  tauxPontePct: lot.tauxPontePct,
                  consoG: lot.consoG,
                  phase: lot.phase,
                ),
              );
              if (srcBatIdx != -1) {
                _batiments[srcBatIdx] = _batiments[srcBatIdx].copyWith(
                  occupants: (_batiments[srcBatIdx].occupants - submission.quantite).clamp(0, 999999),
                );
              }
            }
            if (dstBatIdx != -1) {
              _batiments[dstBatIdx] = _batiments[dstBatIdx].copyWith(
                occupants: _batiments[dstBatIdx].occupants + submission.quantite,
                statut: 'OCCUPE',
                lotCode: isFull ? lot.codeLot : (submission.nouveauCodeLot ?? '${lot.codeLot}-T1'),
              );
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

  void _openCreateBatimentModal() {
    final codeCtrl = TextEditingController(text: 'BAT-${String.fromCharCode(65 + (_batiments.length % 26))}');
    final nomCtrl = TextEditingController();
    final capCtrl = TextEditingController(text: '1500');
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
                  'Nouveau bâtiment (poulailler)',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: codeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Code bâtiment',
                    prefixIcon: Icon(Icons.qr_code_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nomCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nom du poulailler',
                    hintText: 'Ex : Poulailler Ouest E',
                    prefixIcon: Icon(Icons.home_work_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: capCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Capacité maximale (sujets)',
                    prefixIcon: Icon(Icons.groups_outlined),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: saving
                        ? null
                        : () async {
                            final code = codeCtrl.text.trim();
                            final nom = nomCtrl.text.trim();
                            final cap = int.tryParse(capCtrl.text.trim()) ?? 1500;
                            if (code.isEmpty || nom.isEmpty) return;

                            final authVm = context.read<AuthViewModel>();
                            if (authVm.isPreviewMode) {
                              setState(() {
                                _batiments.add(
                                  _ChefBatiment(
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
                                      statut: 'LIBRE',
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
                              subtitle: '$code • $nom',
                              highlight: 'Capacité : $cap poules',
                              icon: Icons.home_work_rounded,
                            );
                          },
                    icon: const Icon(Icons.add_home_work_outlined),
                    label: Text(saving ? 'Enregistrement...' : 'Enregistrer le bâtiment'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _toggleSanitaireStatus(_ChefBatiment bat) async {
    if (bat.statut == 'OCCUPE') return;
    final nextStatut = bat.statut == 'MAINTENANCE' ? 'LIBRE' : 'MAINTENANCE';
    final authVm = context.read<AuthViewModel>();

    if (authVm.isPreviewMode) {
      setState(() {
        final idx = _batiments.indexWhere((b) => b.code == bat.code);
        if (idx != -1) {
          _batiments[idx] = bat.copyWith(statut: nextStatut);
        }
      });
    } else {
      final fermeId = authVm.activeFerme?.id;
      if (fermeId == null) return;
      try {
        await context.read<ElevageRepository>().updateBatiment(
              fermeId,
              bat.id,
              code: bat.code,
              nom: bat.nom,
              capaciteMax: bat.capaciteMax,
              statut: nextStatut,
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
        content: Text('${bat.nom} marqué "${_batStatutLabel(nextStatut)}".'),
        backgroundColor: AppTheme.primaryGreen,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Sélecteur de sous-onglets : Lots / Bâtiments
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: _SubTabPill(
                  label: 'Bandes (${_lots.where((l) => l.phase != 'CLOTURE').length} actives)',
                  icon: Icons.egg_outlined,
                  selected: _subTabIndex == 0,
                  onTap: () => setState(() => _subTabIndex = 0),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SubTabPill(
                  label: 'Poulaillers (${_batiments.length})',
                  icon: Icons.home_work_outlined,
                  selected: _subTabIndex == 1,
                  onTap: () => setState(() => _subTabIndex = 1),
                ),
              ),
            ],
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
                  child: _subTabIndex == 0 ? _buildLotsList() : _buildBatimentsList(),
                ),
        ),
      ],
    );
  }

  Widget _buildLotsList() {
    final activeLots = _lots.where((l) => l.phase != 'CLOTURE').toList();
    final totalEffectif = activeLots.fold<int>(0, (acc, l) => acc + l.effectifPresent);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        // Résumé rapide + bouton Nouveau Lot
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$totalEffectif poules vivantes',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    '${activeLots.length} bande(s) en cours',
                    style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: _openCreateLotModal,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Nouveau lot'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Filtres Lots
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['Actifs', 'Clôturés', 'Tous'].map((f) {
              final selected = _lotFilter == f;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(f),
                  selected: selected,
                  selectedColor: AppTheme.primaryGreen,
                  checkmarkColor: Colors.white,
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : Colors.grey.shade800,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => setState(() => _lotFilter = f),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),

        for (final lot in _filteredLots) ...[
          _LotCard(
            lot: lot,
            phaseLabel: _phaseLabel(lot.phase),
            phaseColor: _phaseColor(lot.phase),
            onDetail: () => _openLotDetailSheet(lot),
            onChangePhase: lot.phase == 'CLOTURE' ? null : () => _openChangePhaseModal(lot),
            onTransfer: lot.phase == 'CLOTURE' ? null : () => _openTransferModal(lot),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildBatimentsList() {
    final totalCap = _batiments.fold<int>(0, (acc, b) => acc + b.capaciteMax);
    final totalOcc = _batiments.fold<int>(0, (acc, b) => acc + b.occupants);
    final tauxGlobal = totalCap == 0 ? 0.0 : (totalOcc / totalCap) * 100;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Occupation : ${tauxGlobal.toStringAsFixed(0)} %',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    '$totalOcc / $totalCap places • ${_batiments.length} poulaillers',
                    style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: _openCreateBatimentModal,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Bâtiment'),
            ),
          ],
        ),
        const SizedBox(height: 14),

        for (final bat in _batiments) ...[
          _BatimentCard(
            batiment: bat,
            statutLabel: _batStatutLabel(bat.statut),
            statutColor: _batStatutColor(bat.statut),
            onToggleSanitaire: bat.statut == 'OCCUPE' ? null : () => _toggleSanitaireStatus(bat),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _SubTabPill extends StatelessWidget {
  const _SubTabPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primaryGreen : AppTheme.surfaceTint,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: selected ? Colors.white : AppTheme.primaryGreen),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppTheme.primaryGreen,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LotCard extends StatelessWidget {
  const _LotCard({
    required this.lot,
    required this.phaseLabel,
    required this.phaseColor,
    required this.onDetail,
    this.onChangePhase,
    this.onTransfer,
  });

  final _ChefLot lot;
  final String phaseLabel;
  final Color phaseColor;
  final VoidCallback onDetail;
  final VoidCallback? onChangePhase;
  final VoidCallback? onTransfer;

  @override
  Widget build(BuildContext context) {
    final surviePct = (lot.effectifPresent / lot.effectifInitial) * 100;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: phaseColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.egg_rounded, color: phaseColor, size: 22),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${lot.codeLot} • ${lot.batimentCode}',
                        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        '${lot.batimentNom} • ${lot.souche}',
                        style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                _Badge(label: phaseLabel, color: phaseColor),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MetricTile(
                    label: 'Poules',
                    value: '${lot.effectifPresent}',
                    sub: 'Survie ${surviePct.toStringAsFixed(1)}%',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MetricTile(
                    label: 'Ponte / Âge',
                    value: lot.phase == 'DEMARRAGE'
                        ? formatAgeLotCourt(lot.ageJours)
                        : '${lot.tauxPontePct.toStringAsFixed(1)} %',
                    sub: formatAgeLotLong(lot.ageJours),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MetricTile(
                    label: 'Aliment/poule',
                    value: '${lot.consoG.toStringAsFixed(0)} g',
                    sub: 'par jour',
                  ),
                ),
              ],
            ),
            if (lot.alerteCapacite && lot.messageCapacite != null && onTransfer != null)
              LotSeparationAlertBanner(
                message: lot.messageCapacite!,
                isUrgent: lot.messageCapacite!.contains('trop plein'),
                onTransferTap: onTransfer!,
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: onDetail,
                    icon: const Icon(Icons.info_outline_rounded, size: 16),
                    label: const Text('Détails', style: TextStyle(fontSize: 12.5)),
                  ),
                ),
                if (onChangePhase != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        backgroundColor: AppTheme.surfaceTint,
                        foregroundColor: AppTheme.primaryGreen,
                      ),
                      onPressed: onChangePhase,
                      icon: const Icon(Icons.timeline_rounded, size: 16),
                      label: const Text('Phase', style: TextStyle(fontSize: 12.5)),
                    ),
                  ),
                ],
                if (onTransfer != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        backgroundColor: Colors.blue.shade50,
                        foregroundColor: AppTheme.infoBlue,
                      ),
                      onPressed: onTransfer,
                      icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                      label: const Text('Transférer', style: TextStyle(fontSize: 12.5)),
                    ),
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

class _BatimentCard extends StatelessWidget {
  const _BatimentCard({
    required this.batiment,
    required this.statutLabel,
    required this.statutColor,
    this.onToggleSanitaire,
  });

  final _ChefBatiment batiment;
  final String statutLabel;
  final Color statutColor;
  final VoidCallback? onToggleSanitaire;

  @override
  Widget build(BuildContext context) {
    final ratio = batiment.capaciteMax == 0
        ? 0.0
        : (batiment.occupants / batiment.capaciteMax).clamp(0.0, 1.0);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: statutColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.home_work_rounded, color: statutColor, size: 22),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${batiment.code} • ${batiment.nom}',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        batiment.lotCode != null
                            ? 'Lot hébergé : ${batiment.lotCode}'
                            : 'Aucun lot actif actuellement',
                        style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                _Badge(label: statutLabel, color: statutColor),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Occupation : ${batiment.occupants} / ${batiment.capaciteMax} sujets',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
                Text(
                  '${(ratio * 100).toStringAsFixed(0)} %',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: statutColor),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 8,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation<Color>(statutColor),
              ),
            ),
            if (onToggleSanitaire != null) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: onToggleSanitaire,
                  icon: Icon(
                    batiment.statut == 'MAINTENANCE'
                        ? Icons.check_circle_outline_rounded
                        : Icons.cleaning_services_outlined,
                    size: 18,
                  ),
                  label: Text(
                    batiment.statut == 'MAINTENANCE'
                        ? 'Finir nettoyage / repos (Marquer Libre)'
                        : 'Passer en nettoyage / repos',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F8F5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          Text(
            sub,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10.5, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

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

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label, style: TextStyle(fontSize: 13, color: Colors.grey.shade700))),
        Text(
          value,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: valueColor ?? Colors.black87,
          ),
        ),
      ],
    );
  }
}

class _ChefBatiment {
  const _ChefBatiment({
    required this.id,
    required this.code,
    required this.nom,
    required this.capaciteMax,
    required this.occupants,
    required this.statut,
    required this.lotCode,
  });

  final int id;
  final String code;
  final String nom;
  final int capaciteMax;
  final int occupants;
  final String statut;
  final String? lotCode;

  _ChefBatiment copyWith({
    int? occupants,
    String? statut,
    String? lotCode,
  }) {
    return _ChefBatiment(
      id: id,
      code: code,
      nom: nom,
      capaciteMax: capaciteMax,
      occupants: occupants ?? this.occupants,
      statut: statut ?? this.statut,
      lotCode: lotCode ?? this.lotCode,
    );
  }
}

class _ChefLot {
  const _ChefLot({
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
    required this.phase,
    this.alerteCapacite = false,
    this.messageCapacite,
  }) : ageJours = ageJours ?? ((ageSemaines ?? 0) * 7);

  final int id;
  final int batimentId;
  final String codeLot;
  final String batimentCode;
  final String batimentNom;
  final String souche;
  final String dateArrivee;
  final int effectifInitial;
  final int effectifPresent;
  final int ageJours;
  final double tauxPontePct;
  final double consoG;
  final String phase;
  final bool alerteCapacite;
  final String? messageCapacite;

  int get ageSemaines => ageJours ~/ 7;

  _ChefLot copyWith({String? phase}) {
    return _ChefLot(
      id: id,
      batimentId: batimentId,
      codeLot: codeLot,
      batimentCode: batimentCode,
      batimentNom: batimentNom,
      souche: souche,
      dateArrivee: dateArrivee,
      effectifInitial: effectifInitial,
      effectifPresent: effectifPresent,
      ageJours: ageJours,
      tauxPontePct: tauxPontePct,
      consoG: consoG,
      phase: phase ?? this.phase,
      alerteCapacite: alerteCapacite,
      messageCapacite: messageCapacite,
    );
  }
}
