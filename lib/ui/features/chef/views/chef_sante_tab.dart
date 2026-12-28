import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/success_popup.dart';
import '../../../../data/repositories/elevage_repository.dart';
import '../../../../data/repositories/sante_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../../domain/models/elevage_models.dart';
import '../../../../domain/models/sante_stocks_models.dart';
import '../../auth/view_models/auth_view_model.dart';

/// Page 4 du Chef d'Élevage : Santé, Calendrier Prophylaxie & Alertes Sanitaires.
/// Permet de planifier/exécuter/annuler les actes vétérinaires (vaccins, vitamines,
/// déparasitage), suivre les rappels J-2 / Jour J et traiter les alertes & incidents terrain.
class ChefSanteTab extends StatefulWidget {
  const ChefSanteTab({super.key});

  @override
  State<ChefSanteTab> createState() => _ChefSanteTabState();
}

class _ChefSanteTabState extends State<ChefSanteTab> {
  int _subTabIndex = 0; // 0: Prophylaxie, 1: Alertes & Incidents
  String _acteFilter = 'Tous'; // Tous | À faire | Réalisés | Annulés
  bool _onlyUnreadAlerts = false;
  bool _isLoading = false;
  bool _hasLoadedOnce = false;
  String? _error;

  List<LotModel> _activeLots = const [];

  static const _typesActes = [
    'VACCIN',
    'ANTI_STRESS',
    'VERMIFUGE',
    'TRAITEMENT',
  ];
  static const _voiesAdmin = [
    'Eau de boisson',
    'Nébulisation (Spray)',
    'Goutte oculaire',
    'Injection IM',
    'Dans l\'aliment',
  ];

  final List<_ProphylaxieActe> _actes = [
    _ProphylaxieActe(
      id: 'PRO-01',
      rawId: 1,
      lotCode: 'LOT-2026-01',
      batiment: 'BAT-A • Nord A',
      type: 'VACCIN',
      produit: 'Vaccin Newcastle (LaSota)',
      voie: 'Eau de boisson',
      dosage: '1000 doses / 20 L eau fraîche',
      datePrevue: 'Aujourd\'hui (27/12)',
      echeanceBadge: 'JOUR J',
      statut: 'PLANIFIE',
      notes: 'Couper l\'eau 2h avant administration.',
    ),
    _ProphylaxieActe(
      id: 'PRO-02',
      rawId: 2,
      lotCode: 'LOT-2026-02',
      batiment: 'BAT-B • Est B',
      type: 'ANTI_STRESS',
      produit: 'Complexe Vitamines AD3E + C',
      voie: 'Eau de boisson',
      dosage: '1 ml / 2 L pendant 3 jours',
      datePrevue: 'Dans 2 jours (29/12)',
      echeanceBadge: 'J-2',
      statut: 'PLANIFIE',
      notes: 'Soutien entrée en ponte et anti-stress thermique.',
    ),
    _ProphylaxieActe(
      id: 'PRO-03',
      rawId: 3,
      lotCode: 'LOT-2026-03',
      batiment: 'BAT-C • Poussinière',
      type: 'VERMIFUGE',
      produit: 'Lévamisole 20 %',
      voie: 'Eau de boisson',
      dosage: '1 g / 10 kg poids vif',
      datePrevue: '04/01/2027',
      echeanceBadge: 'À VENIR',
      statut: 'PLANIFIE',
      notes: 'Déparasitage préventif avant transfert.',
    ),
    _ProphylaxieActe(
      id: 'PRO-04',
      rawId: 4,
      lotCode: 'LOT-2026-01',
      batiment: 'BAT-A • Nord A',
      type: 'VACCIN',
      produit: 'Rappel Bronchite Infectieuse (H120)',
      voie: 'Nébulisation (Spray)',
      dosage: '1500 doses complètes',
      datePrevue: '15/12/2026',
      echeanceBadge: 'FAIT',
      statut: 'REALISE',
      operateur: 'Dr. Koné (Vétérinaire)',
      dateRealisation: '15/12/2026 à 07:30',
      notes: 'Lot vaccin #BI-8824 — Aucune réaction secondaire.',
    ),
    _ProphylaxieActe(
      id: 'PRO-05',
      rawId: 5,
      lotCode: 'LOT-2026-02',
      batiment: 'BAT-B • Est B',
      type: 'TRAITEMENT',
      produit: 'Anticoccidien préventif',
      voie: 'Eau de boisson',
      dosage: '1 ml / L',
      datePrevue: '10/12/2026',
      echeanceBadge: 'ANNULÉ',
      statut: 'ANNULE',
      notes: 'Annulé après analyse coprologique négative.',
    ),
  ];

  final List<_SanteAlerte> _alertes = [
    _SanteAlerte(
      id: 'AL-01',
      rawId: 1,
      titre: 'Rappel Jour J : Vaccin Newcastle',
      message: 'LOT-2026-01 (BAT-A) doit recevoir le rappel LaSota aujourd\'hui.',
      categorie: 'RAPPEL',
      severite: 'CRITIQUE',
      dateLabel: 'Aujourd\'hui • 06:00',
      traitee: false,
    ),
    _SanteAlerte(
      id: 'AL-02',
      rawId: 2,
      titre: 'Incident Agent : Coup de chaleur BAT-C',
      message: 'Moussa Traoré signale 35°C en Poussinière C entre 12h et 14h.',
      categorie: 'INCIDENT',
      severite: 'AVERTISSEMENT',
      dateLabel: 'Aujourd\'hui • 12:20',
      traitee: false,
    ),
    _SanteAlerte(
      id: 'AL-03',
      rawId: 3,
      titre: 'Rappel J-2 : Vitamines AD3E + C',
      message: 'Préparer le complexe vitaminé pour LOT-2026-02 (BAT-B) le 29/12.',
      categorie: 'RAPPEL',
      severite: 'INFO',
      dateLabel: 'Aujourd\'hui • 06:00',
      traitee: false,
    ),
    _SanteAlerte(
      id: 'AL-04',
      rawId: 4,
      titre: 'Hausse légère des œufs fêlés (BAT-B)',
      message: '6 œufs fêlés relevés ce matin. Vérifier la litière des pondoirs et l\'apport calcium.',
      categorie: 'QUALITE',
      severite: 'AVERTISSEMENT',
      dateLabel: 'Hier • 18:10',
      traitee: true,
      actionCorrective: 'Coquilles d\'huîtres ajoutées à la ration du soir.',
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
      final santeRepo = context.read<SanteRepository>();
      final elevageRepo = context.read<ElevageRepository>();
      final results = await Future.wait<dynamic>([
        santeRepo.listInterventions(fermeId),
        santeRepo.listAlertes(fermeId),
        elevageRepo.listLots(fermeId, actifsSeulement: true),
      ]);

      final interventions = results[0] as List<ProphylaxieModel>;
      final alertes = results[1] as List<AlerteModel>;
      final lots = results[2] as List<LotModel>;
      final lotById = {for (final l in lots) l.id: l};
      final today = DateTime.now();

      final mappedActes = interventions.map((i) {
        final lot = lotById[i.lotId];
        final uiStatut = switch (i.statut) {
          'EXECUTE' => 'REALISE',
          'ANNULE' => 'ANNULE',
          _ => 'PLANIFIE',
        };
        String badge;
        if (uiStatut == 'REALISE') {
          badge = 'FAIT';
        } else if (uiStatut == 'ANNULE') {
          badge = 'ANNULÉ';
        } else if (i.statut == 'RAPPEL_JJ_ENVOYE') {
          badge = 'JOUR J';
        } else if (i.statut == 'RAPPEL_J2_ENVOYE') {
          badge = 'J-2';
        } else {
          final parsed = DateTime.tryParse(i.datePrevue);
          if (parsed != null) {
            final diff = parsed.difference(DateTime(today.year, today.month, today.day)).inDays;
            if (diff <= 0) {
              badge = 'JOUR J';
            } else if (diff <= 2) {
              badge = 'J-2';
            } else {
              badge = 'À VENIR';
            }
          } else {
            badge = 'À VENIR';
          }
        }
        return _ProphylaxieActe(
          id: 'PRO-${i.id}',
          rawId: i.id,
          lotCode: i.codeLot,
          batiment: lot != null ? '${lot.batimentCode} • ${lot.batimentNom}' : i.codeLot,
          type: i.type,
          produit: i.produit,
          voie: 'Protocole ferme',
          dosage: (i.dosage != null && i.dosage!.isNotEmpty) ? i.dosage! : 'Selon protocole',
          datePrevue: formatIsoDateFr(i.datePrevue),
          echeanceBadge: badge,
          statut: uiStatut,
          operateur: i.intervenant,
          dateRealisation: i.dateExecution != null ? formatIsoDateFr(i.dateExecution!) : null,
          notes: i.notes,
        );
      }).toList();

      final mappedAlertes = alertes.map((a) {
        final sev = switch (a.severite) {
          'CRITICAL' => 'CRITIQUE',
          'INFO' => 'INFO',
          _ => 'AVERTISSEMENT',
        };
        final cat = switch (a.type) {
          'RAPPEL_VACCIN' => 'RAPPEL',
          'MORTALITE_ANORMALE' || 'SURPEUPLEMENT_LOT' => 'INCIDENT',
          _ => 'QUALITE',
        };
        return _SanteAlerte(
          id: 'AL-${a.id}',
          rawId: a.id,
          titre: a.titre,
          message: a.message,
          categorie: cat,
          severite: sev,
          dateLabel: formatInstantShortFr(a.dateCreation),
          traitee: a.lue,
        );
      }).toList();

      if (!mounted) return;
      setState(() {
        _activeLots = lots;
        _actes
          ..clear()
          ..addAll(mappedActes);
        _alertes
          ..clear()
          ..addAll(mappedAlertes);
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

  List<_ProphylaxieActe> get _filteredActes {
    return switch (_acteFilter) {
      'À faire' => _actes.where((a) => a.statut == 'PLANIFIE').toList(),
      'Réalisés' => _actes.where((a) => a.statut == 'REALISE').toList(),
      'Annulés' => _actes.where((a) => a.statut == 'ANNULE').toList(),
      _ => _actes,
    };
  }

  List<_SanteAlerte> get _filteredAlertes {
    if (_onlyUnreadAlerts) {
      return _alertes.where((a) => !a.traitee).toList();
    }
    return _alertes;
  }

  static Color _typeColor(String type) {
    return switch (type) {
      'VACCIN' => AppTheme.dangerRed,
      'ANTI_STRESS' => AppTheme.accentAmber,
      'VERMIFUGE' => AppTheme.infoBlue,
      'TRAITEMENT' => Colors.purple,
      _ => AppTheme.primaryGreen,
    };
  }

  static IconData _typeIcon(String type) {
    return switch (type) {
      'VACCIN' => Icons.vaccines_rounded,
      'ANTI_STRESS' => Icons.bolt_rounded,
      'VERMIFUGE' => Icons.medication_liquid_rounded,
      'TRAITEMENT' => Icons.medical_services_outlined,
      _ => Icons.healing_rounded,
    };
  }

  static String _typeLabel(String type) {
    return switch (type) {
      'VACCIN' => 'Vaccin',
      'ANTI_STRESS' => 'Vitamines / Anti-stress',
      'VERMIFUGE' => 'Déparasitage',
      'TRAITEMENT' => 'Traitement',
      _ => type,
    };
  }

  static Color _echeanceColor(_ProphylaxieActe acte) {
    if (acte.statut == 'REALISE') return AppTheme.primaryGreen;
    if (acte.statut == 'ANNULE') return Colors.grey;
    return switch (acte.echeanceBadge) {
      'JOUR J' => AppTheme.dangerRed,
      'J-2' => AppTheme.accentAmber,
      _ => AppTheme.infoBlue,
    };
  }

  void _openPlanifierModal() {
    final authVm = context.read<AuthViewModel>();
    const previewLots = [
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
    ];
    final availableLots = authVm.isPreviewMode ? previewLots : _activeLots;
    if (availableLots.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aucun lot actif disponible pour planifier un soin.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    LotModel selectedLot = availableLots.first;
    String selectedType = _typesActes.first;
    String selectedVoie = _voiesAdmin.first;
    final produitCtrl = TextEditingController();
    final dosageCtrl = TextEditingController();
    final inTwoDays = DateTime.now().add(const Duration(days: 2));
    final defaultDateFr =
        '${inTwoDays.day.toString().padLeft(2, '0')}/${inTwoDays.month.toString().padLeft(2, '0')}/${inTwoDays.year}';
    final dateCtrl = TextEditingController(text: defaultDateFr);
    final notesCtrl = TextEditingController();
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
                    'Prévoir un vaccin ou soin',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<int>(
                    initialValue: selectedLot.id,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Lot concerné',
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
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: selectedType,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Type d\'acte',
                            prefixIcon: Icon(Icons.category_outlined),
                          ),
                          items: _typesActes
                              .map(
                                (t) => DropdownMenuItem(
                                  value: t,
                                  child: Text(_typeLabel(t), overflow: TextOverflow.ellipsis),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => selectedType = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: dateCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Date prévue',
                            prefixIcon: Icon(Icons.calendar_today_outlined),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: produitCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nom du vaccin / produit',
                      hintText: 'Ex : Vaccin Gumboro intermédiaire',
                      prefixIcon: Icon(Icons.vaccines_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedVoie,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Voie d\'administration',
                      prefixIcon: Icon(Icons.water_drop_outlined),
                    ),
                    items: _voiesAdmin
                        .map(
                          (v) => DropdownMenuItem(
                            value: v,
                            child: Text(v, overflow: TextOverflow.ellipsis, maxLines: 1),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => selectedVoie = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: dosageCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Posologie / Dosage',
                      hintText: 'Ex : 1500 doses dans 25 L d\'eau',
                      prefixIcon: Icon(Icons.science_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Consigne pour l\'équipe (optionnel)',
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
                              final produit = produitCtrl.text.trim();
                              if (produit.isEmpty) return;

                              final dosageCombined = [
                                if (dosageCtrl.text.trim().isNotEmpty) dosageCtrl.text.trim(),
                                selectedVoie,
                              ].join(' • ');

                              if (authVm.isPreviewMode) {
                                setState(() {
                                  _actes.insert(
                                    0,
                                    _ProphylaxieActe(
                                      id: 'PRO-${_actes.length + 1}',
                                      rawId: _actes.length + 10,
                                      lotCode: selectedLot.codeLot,
                                      batiment: '${selectedLot.batimentCode} • ${selectedLot.batimentNom}',
                                      type: selectedType,
                                      produit: produit,
                                      voie: selectedVoie,
                                      dosage: dosageCtrl.text.trim().isEmpty
                                          ? 'Selon protocole'
                                          : dosageCtrl.text.trim(),
                                      datePrevue: dateCtrl.text.trim().isEmpty
                                          ? 'À définir'
                                          : dateCtrl.text.trim(),
                                      echeanceBadge: 'À VENIR',
                                      statut: 'PLANIFIE',
                                      notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
                                    ),
                                  );
                                });
                                Navigator.pop(ctx);
                              } else {
                                final fermeId = authVm.activeFerme?.id;
                                if (fermeId == null) return;
                                setModalState(() => saving = true);
                                try {
                                  await context.read<SanteRepository>().planifier(
                                        fermeId,
                                        lotId: selectedLot.id,
                                        type: selectedType,
                                        produit: produit,
                                        dosage: dosageCombined,
                                        datePrevueIso: normalizeDateToIso(dateCtrl.text),
                                        notes: notesCtrl.text.trim(),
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
                                title: 'Soin programmé !',
                                subtitle: '$produit • ${selectedLot.codeLot}',
                                highlight: dateCtrl.text.trim().isEmpty ? 'Date à définir' : dateCtrl.text.trim(),
                                details: 'Rappels automatiques J-2 et Jour J activés.',
                                icon: Icons.vaccines_rounded,
                                color: AppTheme.infoBlue,
                              );
                            },
                      icon: const Icon(Icons.event_available_rounded),
                      label: Text(saving ? 'Enregistrement...' : 'Enregistrer au calendrier'),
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

  void _openExecuteModal(_ProphylaxieActe acte) {
    final operateurCtrl = TextEditingController(
      text: context.read<AuthViewModel>().user?.nomComplet ?? 'Chef d\'Élevage',
    );
    final lotVaccinCtrl = TextEditingController();
    final obsCtrl = TextEditingController();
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
                    'Valider la réalisation',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${acte.produit} • ${acte.lotCode} (${acte.batiment})',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: operateurCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Exécuté par (vétérinaire / technicien)',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: lotVaccinCtrl,
                    decoration: const InputDecoration(
                      labelText: 'N° de lot flacon / fabricant (optionnel)',
                      hintText: 'Ex : LOT-VAC-2026-99',
                      prefixIcon: Icon(Icons.qr_code_2_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: obsCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Observation post-soin',
                      hintText: 'Ex : Consommation d\'eau complète en 1h30',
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
                              final extraNote = [
                                if (lotVaccinCtrl.text.trim().isNotEmpty)
                                  'Flacon #${lotVaccinCtrl.text.trim()}',
                                if (obsCtrl.text.trim().isNotEmpty) obsCtrl.text.trim(),
                              ].join(' — ');

                              final authVm = context.read<AuthViewModel>();
                              if (authVm.isPreviewMode) {
                                final now = TimeOfDay.now();
                                final hh = now.hour.toString().padLeft(2, '0');
                                final mm = now.minute.toString().padLeft(2, '0');
                                setState(() {
                                  final idx = _actes.indexWhere((a) => a.id == acte.id);
                                  if (idx != -1) {
                                    _actes[idx] = _actes[idx].copyWith(
                                      statut: 'REALISE',
                                      echeanceBadge: 'FAIT',
                                      operateur: operateurCtrl.text.trim(),
                                      dateRealisation: 'Aujourd\'hui à $hh:$mm',
                                      notes: extraNote.isNotEmpty ? extraNote : _actes[idx].notes,
                                    );
                                  }
                                });
                                Navigator.pop(ctx);
                              } else {
                                final fermeId = authVm.activeFerme?.id;
                                if (fermeId == null) return;
                                setModalState(() => saving = true);
                                try {
                                  await context.read<SanteRepository>().executer(
                                        fermeId,
                                        acte.rawId,
                                        dateExecutionIso: todayIsoDate(),
                                        intervenant: operateurCtrl.text.trim(),
                                        notes: extraNote.isNotEmpty ? extraNote : null,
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
                                title: 'Soin effectué !',
                                subtitle: '${acte.produit} • ${acte.lotCode}',
                                highlight: 'Marqué comme fait ✓',
                                icon: Icons.vaccines_rounded,
                              );
                            },
                      icon: const Icon(Icons.check_circle_outline_rounded),
                      label: Text(saving ? 'Validation...' : 'Confirmer la réalisation'),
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

  Future<void> _confirmCancelActe(_ProphylaxieActe acte) async {
    final motifCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Annuler cet acte sanitaire ?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${acte.produit} (${acte.lotCode})'),
            const SizedBox(height: 12),
            TextField(
              controller: motifCtrl,
              decoration: const InputDecoration(
                labelText: 'Motif d\'annulation',
                hintText: 'Ex : Reporté suite avis vétérinaire',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Retour')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.dangerRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Annuler l\'acte'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final authVm = context.read<AuthViewModel>();
      if (authVm.isPreviewMode) {
        setState(() {
          final idx = _actes.indexWhere((a) => a.id == acte.id);
          if (idx != -1) {
            _actes[idx] = _actes[idx].copyWith(
              statut: 'ANNULE',
              echeanceBadge: 'ANNULÉ',
              notes: motifCtrl.text.trim().isEmpty
                  ? 'Acte annulé par le Chef d\'Élevage.'
                  : 'Annulé : ${motifCtrl.text.trim()}',
            );
          }
        });
      } else {
        final fermeId = authVm.activeFerme?.id;
        if (fermeId == null) return;
        try {
          await context.read<SanteRepository>().annuler(fermeId, acte.rawId);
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
          content: Text('${acte.produit} annulé.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _openTraiterAlerteModal(_SanteAlerte alerte) {
    final actionCtrl = TextEditingController();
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
                'Traiter l\'alerte sanitaire',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(alerte.titre, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(alerte.message, style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
              const SizedBox(height: 14),
              TextField(
                controller: actionCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Action corrective effectuée',
                  hintText: 'Ex : Ventilation activée et vitamine C distribuée',
                  prefixIcon: Icon(Icons.task_alt_rounded),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () async {
                    final authVm = context.read<AuthViewModel>();
                    if (authVm.isPreviewMode) {
                      setState(() {
                        final idx = _alertes.indexWhere((a) => a.id == alerte.id);
                        if (idx != -1) {
                          _alertes[idx] = _alertes[idx].copyWith(
                            traitee: true,
                            actionCorrective: actionCtrl.text.trim().isEmpty
                                ? 'Pris en compte par le Chef d\'Élevage.'
                                : actionCtrl.text.trim(),
                          );
                        }
                      });
                      Navigator.pop(ctx);
                    } else {
                      final fermeId = authVm.activeFerme?.id;
                      if (fermeId == null) return;
                      try {
                        await context.read<SanteRepository>().marquerAlerteLue(fermeId, alerte.rawId);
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
                      title: 'Alerte traitée !',
                      subtitle: alerte.titre,
                      highlight: 'Problème pris en charge ✓',
                      icon: Icons.task_alt_rounded,
                    );
                  },
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Marquer comme traitée'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _triggerRappelsCheck() async {
    final authVm = context.read<AuthViewModel>();
    if (authVm.isPreviewMode) {
      final imminents = _actes
          .where((a) => a.statut == 'PLANIFIE' && (a.echeanceBadge == 'JOUR J' || a.echeanceBadge == 'J-2'))
          .length;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Vérification rappels effectuée : $imminents soin(s) imminent(s) (Jour J / J-2).'),
          backgroundColor: AppTheme.primaryGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final fermeId = authVm.activeFerme?.id;
    if (fermeId == null) return;
    try {
      final nb = await context.read<SanteRepository>().verifierRappels(fermeId);
      _loadRealData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$nb nouveau(x) rappel(s) sanitaire(s) généré(s).'),
          backgroundColor: AppTheme.primaryGreen,
          behavior: SnackBarBehavior.floating,
        ),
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
  }

  @override
  Widget build(BuildContext context) {
    final aFaireCount = _actes.where((a) => a.statut == 'PLANIFIE').length;
    final unreadAlertCount = _alertes.where((a) => !a.traitee).length;

    return Column(
      children: [
        // Sous-onglets Prophylaxie / Alertes
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: _SubTabButton(
                  label: 'Vaccins & Soins ($aFaireCount)',
                  icon: Icons.vaccines_outlined,
                  selected: _subTabIndex == 0,
                  onTap: () => setState(() => _subTabIndex = 0),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SubTabButton(
                  label: 'Alertes ($unreadAlertCount)',
                  icon: Icons.notifications_active_outlined,
                  selected: _subTabIndex == 1,
                  accentColor: unreadAlertCount > 0 ? AppTheme.dangerRed : AppTheme.primaryGreen,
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
                  child: _subTabIndex == 0 ? _buildProphylaxieView() : _buildAlertesView(),
                ),
        ),
      ],
    );
  }

  Widget _buildProphylaxieView() {
    final aFaire = _actes.where((a) => a.statut == 'PLANIFIE').length;
    final imminents = _actes
        .where((a) => a.statut == 'PLANIFIE' && (a.echeanceBadge == 'JOUR J' || a.echeanceBadge == 'J-2'))
        .length;
    final realises = _actes.where((a) => a.statut == 'REALISE').length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        // Bandeau résumé prophylaxie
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
                      'Calendrier des Vaccins',
                      style: TextStyle(color: Colors.white, fontSize: 17.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Vérifier rappels J-2 / Jour J',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.18),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.notifications_active_rounded, size: 20),
                    onPressed: _triggerRappelsCheck,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _HeroMiniStat(label: 'Imminents', value: '$imminents', sub: 'Jour J & J-2'),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _HeroMiniStat(label: 'Planifiés', value: '$aFaire', sub: 'à réaliser'),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _HeroMiniStat(label: 'Réalisés', value: '$realises', sub: 'conformes'),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        Row(
          children: [
            const Expanded(
              child: Text(
                'Vaccins et soins prévus',
                style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
              ),
            ),
            FilledButton.icon(
              onPressed: _openPlanifierModal,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Ajouter'),
            ),
          ],
        ),

        const SizedBox(height: 10),

        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['Tous', 'À faire', 'Réalisés', 'Annulés'].map((f) {
              final selected = _acteFilter == f;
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
                    fontSize: 12.5,
                  ),
                  onSelected: (_) => setState(() => _acteFilter = f),
                ),
              );
            }).toList(),
          ),
        ),

        const SizedBox(height: 12),

        if (_filteredActes.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(Icons.vaccines_outlined, size: 38, color: Colors.grey.shade400),
                  const SizedBox(height: 8),
                  const Text(
                    'Aucun acte dans cette catégorie',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          )
        else
          for (final acte in _filteredActes) ...[
            _ActeCard(
              acte: acte,
              typeLabel: _typeLabel(acte.type),
              typeColor: _typeColor(acte.type),
              typeIcon: _typeIcon(acte.type),
              echeanceColor: _echeanceColor(acte),
              onExecute: acte.statut == 'PLANIFIE' ? () => _openExecuteModal(acte) : null,
              onCancel: acte.statut == 'PLANIFIE' ? () => _confirmCancelActe(acte) : null,
            ),
            const SizedBox(height: 12),
          ],
      ],
    );
  }

  Widget _buildAlertesView() {
    final unreadCount = _alertes.where((a) => !a.traitee).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Alertes & Incidents terrain',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    '$unreadCount alerte(s) en attente d\'action',
                    style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            FilterChip(
              label: const Text('Non traitées'),
              selected: _onlyUnreadAlerts,
              selectedColor: AppTheme.primaryGreen,
              checkmarkColor: Colors.white,
              backgroundColor: Colors.white,
              labelStyle: TextStyle(
                color: _onlyUnreadAlerts ? Colors.white : Colors.grey.shade800,
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
              ),
              onSelected: (v) => setState(() => _onlyUnreadAlerts = v),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (_filteredAlertes.isEmpty)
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
                    'Aucune alerte en suspens',
                    style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Toutes les alertes sanitaires et incidents terrain ont été traités.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          )
        else
          for (final alerte in _filteredAlertes) ...[
            _AlerteCard(
              alerte: alerte,
              onTraiter: alerte.traitee ? null : () => _openTraiterAlerteModal(alerte),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

class _SubTabButton extends StatelessWidget {
  const _SubTabButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.accentColor = AppTheme.primaryGreen,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? accentColor : AppTheme.surfaceTint,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: selected ? Colors.white : accentColor),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : accentColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroMiniStat extends StatelessWidget {
  const _HeroMiniStat({required this.label, required this.value, required this.sub});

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
            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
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

class _ActeCard extends StatelessWidget {
  const _ActeCard({
    required this.acte,
    required this.typeLabel,
    required this.typeColor,
    required this.typeIcon,
    required this.echeanceColor,
    this.onExecute,
    this.onCancel,
  });

  final _ProphylaxieActe acte;
  final String typeLabel;
  final Color typeColor;
  final IconData typeIcon;
  final Color echeanceColor;
  final VoidCallback? onExecute;
  final VoidCallback? onCancel;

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
                    color: typeColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(typeIcon, color: typeColor, size: 22),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        acte.produit,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${acte.lotCode} • ${acte.batiment}',
                        style: TextStyle(fontSize: 12.2, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: echeanceColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    acte.echeanceBadge,
                    style: TextStyle(
                      color: echeanceColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _InfoPill(icon: Icons.event_outlined, label: acte.datePrevue, color: echeanceColor),
                _InfoPill(icon: Icons.category_outlined, label: typeLabel, color: typeColor),
                _InfoPill(icon: Icons.water_drop_outlined, label: acte.voie, color: AppTheme.infoBlue),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Posologie : ${acte.dosage}',
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
            if (acte.operateur != null && acte.dateRealisation != null) ...[
              const SizedBox(height: 4),
              Text(
                'Réalisé par ${acte.operateur} (${acte.dateRealisation})',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.primaryGreen,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (acte.notes != null && acte.notes!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F8F5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  acte.notes!,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade800),
                ),
              ),
            ],
            if (onExecute != null && onCancel != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 42),
                        foregroundColor: AppTheme.dangerRed,
                        side: BorderSide(color: AppTheme.dangerRed.withValues(alpha: 0.6)),
                      ),
                      onPressed: onCancel,
                      child: const Text('Annuler'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 42)),
                      onPressed: onExecute,
                      icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                      label: const Text('C\'est fait ✓'),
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

class _AlerteCard extends StatelessWidget {
  const _AlerteCard({required this.alerte, this.onTraiter});

  final _SanteAlerte alerte;
  final VoidCallback? onTraiter;

  @override
  Widget build(BuildContext context) {
    final color = alerte.traitee
        ? Colors.grey
        : switch (alerte.severite) {
            'CRITIQUE' => AppTheme.dangerRed,
            'AVERTISSEMENT' => AppTheme.accentAmber,
            _ => AppTheme.infoBlue,
          };

    final icon = switch (alerte.categorie) {
      'RAPPEL' => Icons.vaccines_rounded,
      'INCIDENT' => Icons.report_problem_rounded,
      _ => Icons.analytics_outlined,
    };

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
                    color: color.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 21),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        alerte.titre,
                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        alerte.dateLabel,
                        style: TextStyle(fontSize: 11.8, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: (alerte.traitee ? AppTheme.primaryGreen : color).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    alerte.traitee ? 'Traitée' : alerte.severite,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: alerte.traitee ? AppTheme.primaryGreen : color,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              alerte.message,
              style: TextStyle(fontSize: 12.8, color: Colors.grey.shade800),
            ),
            if (alerte.actionCorrective != null) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Action : ${alerte.actionCorrective}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryGreen,
                  ),
                ),
              ),
            ],
            if (onTraiter != null) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.surfaceTint,
                    foregroundColor: AppTheme.primaryGreen,
                  ),
                  onPressed: onTraiter,
                  icon: const Icon(Icons.task_alt_rounded, size: 17),
                  label: const Text('Traiter l\'alerte'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({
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
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }
}

class _ProphylaxieActe {
  const _ProphylaxieActe({
    required this.id,
    required this.rawId,
    required this.lotCode,
    required this.batiment,
    required this.type,
    required this.produit,
    required this.voie,
    required this.dosage,
    required this.datePrevue,
    required this.echeanceBadge,
    required this.statut,
    this.operateur,
    this.dateRealisation,
    this.notes,
  });

  final String id;
  final int rawId;
  final String lotCode;
  final String batiment;
  final String type;
  final String produit;
  final String voie;
  final String dosage;
  final String datePrevue;
  final String echeanceBadge;
  final String statut;
  final String? operateur;
  final String? dateRealisation;
  final String? notes;

  _ProphylaxieActe copyWith({
    String? statut,
    String? echeanceBadge,
    String? operateur,
    String? dateRealisation,
    String? notes,
  }) {
    return _ProphylaxieActe(
      id: id,
      rawId: rawId,
      lotCode: lotCode,
      batiment: batiment,
      type: type,
      produit: produit,
      voie: voie,
      dosage: dosage,
      datePrevue: datePrevue,
      echeanceBadge: echeanceBadge ?? this.echeanceBadge,
      statut: statut ?? this.statut,
      operateur: operateur ?? this.operateur,
      dateRealisation: dateRealisation ?? this.dateRealisation,
      notes: notes ?? this.notes,
    );
  }
}

class _SanteAlerte {
  const _SanteAlerte({
    required this.id,
    required this.rawId,
    required this.titre,
    required this.message,
    required this.categorie,
    required this.severite,
    required this.dateLabel,
    required this.traitee,
    this.actionCorrective,
  });

  final String id;
  final int rawId;
  final String titre;
  final String message;
  final String categorie;
  final String severite;
  final String dateLabel;
  final bool traitee;
  final String? actionCorrective;

  _SanteAlerte copyWith({bool? traitee, String? actionCorrective}) {
    return _SanteAlerte(
      id: id,
      rawId: rawId,
      titre: titre,
      message: message,
      categorie: categorie,
      severite: severite,
      dateLabel: dateLabel,
      traitee: traitee ?? this.traitee,
      actionCorrective: actionCorrective ?? this.actionCorrective,
    );
  }
}
