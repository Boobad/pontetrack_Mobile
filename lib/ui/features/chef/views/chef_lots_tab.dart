import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';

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

  final List<_ChefBatiment> _batiments = [
    _ChefBatiment(
      code: 'BAT-A',
      nom: 'Poulailler Nord A',
      capaciteMax: 2000,
      occupants: 1480,
      statut: 'OCCUPE',
      lotCode: 'LOT-2026-01',
    ),
    _ChefBatiment(
      code: 'BAT-B',
      nom: 'Poulailler Est B',
      capaciteMax: 2000,
      occupants: 1462,
      statut: 'OCCUPE',
      lotCode: 'LOT-2026-02',
    ),
    _ChefBatiment(
      code: 'BAT-C',
      nom: 'Poussinière C',
      capaciteMax: 1200,
      occupants: 900,
      statut: 'OCCUPE',
      lotCode: 'LOT-2026-03',
    ),
    _ChefBatiment(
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
      'FIN_PONTE' => 'Fin de ponte',
      'CLOTURE' => 'Clôturé',
      _ => phase,
    };
  }

  static Color _phaseColor(String phase) {
    return switch (phase) {
      'DEMARRAGE' => AppTheme.accentAmber,
      'ENTREE_PONTE' => AppTheme.infoBlue,
      'PIC_PONTE' => AppTheme.primaryGreen,
      'FIN_PONTE' => Colors.deepOrange,
      'CLOTURE' => Colors.grey,
      _ => AppTheme.primaryGreen,
    };
  }

  static String _batStatutLabel(String statut) {
    return switch (statut) {
      'OCCUPE' => 'Occupé',
      'LIBRE' => 'Libre',
      'VIDE_SANITAIRE' => 'Nettoyage / Repos',
      _ => statut,
    };
  }

  static Color _batStatutColor(String statut) {
    return switch (statut) {
      'OCCUPE' => AppTheme.primaryGreen,
      'LIBRE' => AppTheme.infoBlue,
      'VIDE_SANITAIRE' => AppTheme.accentAmber,
      _ => Colors.grey,
    };
  }

  void _openChangePhaseModal(_ChefLot lot) {
    const editablePhases = ['DEMARRAGE', 'ENTREE_PONTE', 'PIC_PONTE', 'FIN_PONTE'];
    String selectedPhase = editablePhases.contains(lot.phase) ? lot.phase : 'PIC_PONTE';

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
                  '${lot.batimentNom} • ${lot.souche} (${lot.ageSemaines} sem.)',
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
                    onPressed: () {
                      setState(() {
                        final idx = _lots.indexWhere((l) => l.codeLot == lot.codeLot);
                        if (idx != -1) {
                          _lots[idx] = _lots[idx].copyWith(phase: selectedPhase);
                        }
                      });
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${lot.codeLot} passé en "${_phaseLabel(selectedPhase)}".'),
                          backgroundColor: AppTheme.primaryGreen,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    child: const Text('Enregistrer la phase'),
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
                    _InfoRow(label: 'Âge actuel', value: '${lot.ageSemaines} semaines'),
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
    final freeBats = _batiments.where((b) => b.statut == 'LIBRE').toList();
    final codeCtrl = TextEditingController(text: 'LOT-2026-0${_lots.length + 1}');
    final effCtrl = TextEditingController(text: '1200');
    final ageCtrl = TextEditingController(text: '18');
    String selectedSouche = 'ISA Brown';
    String selectedPhase = 'DEMARRAGE';
    String? selectedBatCode = freeBats.isNotEmpty ? freeBats.first.code : _batiments.first.code;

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
                  DropdownButtonFormField<String>(
                    initialValue: selectedBatCode,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Bâtiment d\'accueil',
                      prefixIcon: Icon(Icons.home_work_outlined),
                    ),
                    items: _batiments
                        .map(
                          (b) => DropdownMenuItem(
                            value: b.code,
                            child: Text(
                              '${b.code} • ${b.nom} (${_batStatutLabel(b.statut)})',
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setModalState(() => selectedBatCode = v),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedSouche,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Souche',
                      prefixIcon: Icon(Icons.pets_outlined),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'ISA Brown',
                        child: Text('ISA Brown', overflow: TextOverflow.ellipsis),
                      ),
                      DropdownMenuItem(
                        value: 'Lohmann Brown',
                        child: Text('Lohmann Brown', overflow: TextOverflow.ellipsis),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setModalState(() => selectedSouche = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: effCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Effectif initial',
                            prefixIcon: Icon(Icons.groups_outlined),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: ageCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Âge (sem.)',
                            prefixIcon: Icon(Icons.calendar_today_outlined),
                          ),
                        ),
                      ),
                    ],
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
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        final code = codeCtrl.text.trim();
                        final eff = int.tryParse(effCtrl.text.trim()) ?? 1000;
                        final age = int.tryParse(ageCtrl.text.trim()) ?? 18;
                        if (code.isEmpty || selectedBatCode == null) return;

                        final batIdx = _batiments.indexWhere((b) => b.code == selectedBatCode);
                        final bat = _batiments[batIdx];

                        setState(() {
                          _lots.insert(
                            0,
                            _ChefLot(
                              codeLot: code,
                              batimentCode: bat.code,
                              batimentNom: bat.nom,
                              souche: selectedSouche,
                              dateArrivee: '23/12/2026',
                              effectifInitial: eff,
                              effectifPresent: eff,
                              ageSemaines: age,
                              tauxPontePct: selectedPhase == 'DEMARRAGE' ? 0.0 : 82.0,
                              consoG: selectedPhase == 'DEMARRAGE' ? 75.0 : 112.0,
                              phase: selectedPhase,
                            ),
                          );
                          _batiments[batIdx] = bat.copyWith(
                            occupants: eff,
                            statut: 'OCCUPE',
                            lotCode: code,
                          );
                        });
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Lot $code mis en place dans ${bat.nom}.'),
                            backgroundColor: AppTheme.primaryGreen,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('Créer le lot'),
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

  void _openCreateBatimentModal() {
    final codeCtrl = TextEditingController(text: 'BAT-${String.fromCharCode(65 + _batiments.length)}');
    final nomCtrl = TextEditingController();
    final capCtrl = TextEditingController(text: '1500');

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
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
                  onPressed: () {
                    final code = codeCtrl.text.trim();
                    final nom = nomCtrl.text.trim();
                    final cap = int.tryParse(capCtrl.text.trim()) ?? 1500;
                    if (code.isEmpty || nom.isEmpty) return;

                    setState(() {
                      _batiments.add(
                        _ChefBatiment(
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
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Bâtiment $nom ajouté.'),
                        backgroundColor: AppTheme.primaryGreen,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  icon: const Icon(Icons.add_home_work_outlined),
                  label: const Text('Enregistrer le bâtiment'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _toggleSanitaireStatus(_ChefBatiment bat) {
    if (bat.statut == 'OCCUPE') return;
    final nextStatut = bat.statut == 'VIDE_SANITAIRE' ? 'LIBRE' : 'VIDE_SANITAIRE';
    setState(() {
      final idx = _batiments.indexWhere((b) => b.code == bat.code);
      if (idx != -1) {
        _batiments[idx] = bat.copyWith(statut: nextStatut);
      }
    });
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
        Expanded(
          child: _subTabIndex == 0 ? _buildLotsList() : _buildBatimentsList(),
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
  });

  final _ChefLot lot;
  final String phaseLabel;
  final Color phaseColor;
  final VoidCallback onDetail;
  final VoidCallback? onChangePhase;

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
                        ? '${lot.ageSemaines} sem.'
                        : '${lot.tauxPontePct.toStringAsFixed(1)} %',
                    sub: '${lot.ageSemaines} semaines',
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
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)),
                    onPressed: onDetail,
                    icon: const Icon(Icons.info_outline_rounded, size: 17),
                    label: const Text('Détails'),
                  ),
                ),
                if (onChangePhase != null) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 42),
                        backgroundColor: AppTheme.surfaceTint,
                        foregroundColor: AppTheme.primaryGreen,
                      ),
                      onPressed: onChangePhase,
                      icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                      label: const Text('Étape ponte'),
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
                    batiment.statut == 'VIDE_SANITAIRE'
                        ? Icons.check_circle_outline_rounded
                        : Icons.cleaning_services_outlined,
                    size: 18,
                  ),
                  label: Text(
                    batiment.statut == 'VIDE_SANITAIRE'
                        ? 'Finir vide sanitaire (Marquer Libre)'
                        : 'Passer en vide sanitaire',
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
    required this.code,
    required this.nom,
    required this.capaciteMax,
    required this.occupants,
    required this.statut,
    required this.lotCode,
  });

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
    required this.phase,
  });

  final String codeLot;
  final String batimentCode;
  final String batimentNom;
  final String souche;
  final String dateArrivee;
  final int effectifInitial;
  final int effectifPresent;
  final int ageSemaines;
  final double tauxPontePct;
  final double consoG;
  final String phase;

  _ChefLot copyWith({String? phase}) {
    return _ChefLot(
      codeLot: codeLot,
      batimentCode: batimentCode,
      batimentNom: batimentNom,
      souche: souche,
      dateArrivee: dateArrivee,
      effectifInitial: effectifInitial,
      effectifPresent: effectifPresent,
      ageSemaines: ageSemaines,
      tauxPontePct: tauxPontePct,
      consoG: consoG,
      phase: phase ?? this.phase,
    );
  }
}
