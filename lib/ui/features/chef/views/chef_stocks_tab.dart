import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/success_popup.dart';
import '../../../../data/repositories/stock_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../../domain/models/sante_stocks_models.dart';
import '../../auth/view_models/auth_view_model.dart';

/// Page 5 du Chef d'Élevage : Stocks d'Aliments (Prêts + Matières premières + Fabrication de mélanges)
/// et Stock d'Œufs & Prix de l'alvéole.
class ChefStocksTab extends StatefulWidget {
  const ChefStocksTab({super.key});

  @override
  State<ChefStocksTab> createState() => _ChefStocksTabState();
}

class _ChefStocksTabState extends State<ChefStocksTab> {
  int _subTabIndex = 0; // 0: Aliments, 1: Œufs & Prix
  String _alimentFilter = 'Tous'; // Tous | Aliments prêts | Matières premières
  bool _isLoading = false;
  bool _hasLoadedOnce = false;
  String? _error;

  // Stocks d'aliments prêts & matières premières
  final List<_AlimentStock> _aliments = [
    // Aliments prêts (donnés directement aux poules)
    _AlimentStock(
      id: 'ALIM-01',
      rawId: 1,
      nom: 'Pondeuse Phase 1',
      estMatierePremiere: false,
      stockKg: 420,
      seuilAlerteKg: 500,
      consoJourKg: 280,
      dernierFournisseur: 'Mélange maison',
    ),
    _AlimentStock(
      id: 'ALIM-02',
      rawId: 2,
      nom: 'Pondeuse Phase 2',
      estMatierePremiere: false,
      stockKg: 850,
      seuilAlerteKg: 400,
      consoJourKg: 120,
      dernierFournisseur: 'AgroFeed Pro',
    ),
    _AlimentStock(
      id: 'ALIM-03',
      rawId: 3,
      nom: 'Aliment Démarrage',
      estMatierePremiere: false,
      stockKg: 360,
      seuilAlerteKg: 250,
      consoJourKg: 65,
      dernierFournisseur: 'Provenderie du Faso',
    ),
    // Matières premières (pour fabriquer les mélanges sur place)
    _AlimentStock(
      id: 'MP-01',
      rawId: 4,
      nom: 'Maïs grain',
      estMatierePremiere: true,
      stockKg: 2500, // 50 sacs
      seuilAlerteKg: 1000,
      consoJourKg: 0,
      dernierFournisseur: 'Coopérative Bobo',
    ),
    _AlimentStock(
      id: 'MP-02',
      rawId: 5,
      nom: 'Tourteau de soja',
      estMatierePremiere: true,
      stockKg: 900, // 18 sacs
      seuilAlerteKg: 400,
      consoJourKg: 0,
      dernierFournisseur: 'AgroNégoce',
    ),
    _AlimentStock(
      id: 'MP-03',
      rawId: 6,
      nom: 'Poisson séché (Farine)',
      estMatierePremiere: true,
      stockKg: 600, // 12 sacs
      seuilAlerteKg: 250,
      consoJourKg: 0,
      dernierFournisseur: 'Marché Central',
    ),
    _AlimentStock(
      id: 'MP-04',
      rawId: 7,
      nom: 'Coquilles & Prémix',
      estMatierePremiere: true,
      stockKg: 300, // 6 sacs
      seuilAlerteKg: 100,
      consoJourKg: 0,
      dernierFournisseur: 'VétoPlus',
    ),
  ];

  final List<_StockMouvement> _mouvements = [
    const _StockMouvement(
      libelle: 'Donné au Poulailler Nord A',
      detail: 'Pondeuse Phase 1',
      deltaLabel: '-80 kg',
      dateLabel: 'Aujourd\'hui • 13:12',
      isEntree: false,
    ),
    const _StockMouvement(
      libelle: 'Achat 50 sacs de Maïs grain',
      detail: 'Matière première • Coopérative Bobo',
      deltaLabel: '+2 500 kg',
      dateLabel: 'Hier • 15:40',
      isEntree: true,
    ),
    const _StockMouvement(
      libelle: 'Donné à la Poussinière C',
      detail: 'Aliment Démarrage',
      deltaLabel: '-65 kg',
      dateLabel: 'Aujourd\'hui • 08:04',
      isEntree: false,
    ),
  ];

  // Stock d'œufs & prix officiel de l'alvéole (30 œufs)
  int _oeufsCommercialisables = 4440; // 148 alvéoles
  int _oeufsPetits = 112;
  int _oeufsSales = 48;
  int _oeufsCassesMois = 86;
  int _prixAlveole = 2500;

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
      final repo = context.read<StockRepository>();
      final results = await Future.wait<dynamic>([
        repo.listStocksAliments(fermeId),
        repo.listStocksOeufs(fermeId),
      ]);

      final aliments = results[0] as List<StockAlimentModel>;
      final oeufs = results[1] as List<StockOeufModel>;

      final comm = oeufs.where((e) => e.categorie == 'COMMERCIALISABLE').firstOrNull;
      final petits = oeufs.where((e) => e.categorie == 'PETIT_HORS_CALIBRE').firstOrNull;
      final sales = oeufs.where((e) => e.categorie == 'SALE').firstOrNull;
      final casses = oeufs.where((e) => e.categorie == 'FELE_CASSE').firstOrNull;

      if (!mounted) return;
      setState(() {
        _aliments
          ..clear()
          ..addAll(
            aliments.map(
              (a) => _AlimentStock(
                id: 'ALIM-${a.id}',
                rawId: a.id,
                nom: a.typeAliment,
                estMatierePremiere: a.estMatierePremiere,
                stockKg: a.quantiteActuelleKg,
                seuilAlerteKg: a.seuilCritiqueKg,
                consoJourKg: 0,
                dernierFournisseur: a.estMatierePremiere ? 'Matière première' : 'Stock ferme',
              ),
            ),
          );

        _oeufsCommercialisables = comm?.quantiteUnites ?? 0;
        _oeufsPetits = petits?.quantiteUnites ?? 0;
        _oeufsSales = sales?.quantiteUnites ?? 0;
        _oeufsCassesMois = casses?.quantiteUnites ?? 0;
        if (comm != null && comm.prixAlveole30 > 0) {
          _prixAlveole = comm.prixAlveole30.round();
        }
        _hasLoadedOnce = true;
        _isLoading = false;
      });

      // Charge les mouvements récents en parallèle sans bloquer l'affichage des stocks
      if (aliments.isNotEmpty) {
        Future.wait(
          aliments.take(4).map(
                (a) => repo
                    .listMouvementsAliment(fermeId, a.id)
                    .catchError((_) => <MouvementAlimentModel>[]),
              ),
        ).then((lists) {
          if (!mounted) return;
          final allMoves = lists.expand((x) => x).toList()
            ..sort((a, b) => (b.dateMouvement ?? '').compareTo(a.dateMouvement ?? ''));
          setState(() {
            _mouvements
              ..clear()
              ..addAll(
                allMoves.take(12).map((m) {
                  final sign = m.isEntree ? '+' : '-';
                  return _StockMouvement(
                    libelle: (m.motif != null && m.motif!.isNotEmpty)
                        ? m.motif!
                        : m.type.replaceAll('_', ' '),
                    detail: m.typeAliment,
                    deltaLabel: '$sign${m.quantiteKg.abs().toStringAsFixed(0)} kg',
                    dateLabel: formatInstantShortFr(m.dateMouvement),
                    isEntree: m.isEntree,
                  );
                }),
              );
          });
        }).catchError((_) {});
      }
    } on ApiFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = e.message;
      });
    }
  }

  List<_AlimentStock> get _alimentsPrets =>
      _aliments.where((a) => !a.estMatierePremiere).toList();

  List<_AlimentStock> get _matieresPremieres =>
      _aliments.where((a) => a.estMatierePremiere).toList();

  List<_AlimentStock> get _filteredAliments {
    return switch (_alimentFilter) {
      'Aliments prêts' => _alimentsPrets,
      'Matières premières' => _matieresPremieres,
      _ => _aliments,
    };
  }

  static String _formatFcfa(int amount) {
    final str = amount.toString();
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

  /// Modal "Faire un mélange" : permet de choisir un aliment existant OU d'écrire un nouveau nom,
  /// de sélectionner les matières premières du stock (boutons +/- ou saisie directe),
  /// et d'ajouter des ingrédients supplémentaires librement !
  void _openFabriquerMelangeModal() {
    final prets = _alimentsPrets;
    final mps = _matieresPremieres;

    bool useNewTargetName = prets.isEmpty;
    String? targetAlimentId = prets.isNotEmpty ? prets.first.id : null;
    final newTargetNameCtrl = TextEditingController();
    final extraNameCtrl = TextEditingController();
    final extraKgCtrl = TextEditingController(text: '25');
    bool showAddExtraForm = false;

    final Map<String, double> selectedKg = {
      for (final mp in mps) mp.id: 0.0,
    };
    if (selectedKg.containsKey('MP-01')) selectedKg['MP-01'] = 200;
    if (selectedKg.containsKey('MP-02')) selectedKg['MP-02'] = 100;
    if (selectedKg.containsKey('MP-03')) selectedKg['MP-03'] = 50;

    final List<({String nom, double kg})> extraIngredients = [];

    Future<void> editKgDirectly(
      BuildContext dialogCtx,
      String nom,
      double currentKg,
      ValueChanged<double> onSaved,
    ) async {
      final ctrl = TextEditingController(text: currentKg.toStringAsFixed(0));
      final result = await showDialog<double>(
        context: dialogCtx,
        builder: (dCtx) => AlertDialog(
          title: Text('Quantité • $nom'),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Quantité à prendre (kg)',
              hintText: 'Ex : 500 (10 sacs de 50 kg)',
              suffixText: 'kg',
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dCtx), child: const Text('Annuler')),
            FilledButton(
              onPressed: () {
                final val = double.tryParse(ctrl.text.trim().replaceAll(',', '.'));
                Navigator.pop(dCtx, val ?? currentKg);
              },
              child: const Text('Valider'),
            ),
          ],
        ),
      );
      if (result != null) {
        onSaved(result.clamp(0.0, 100000.0));
      }
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final mpTotalKg = selectedKg.values.fold<double>(0, (acc, v) => acc + v);
          final extraTotalKg = extraIngredients.fold<double>(0, (acc, e) => acc + e.kg);
          final totalMelangeKg = mpTotalKg + extraTotalKg;
          final hasStockError = mps.any((mp) => (selectedKg[mp.id] ?? 0) > mp.stockKg);
          final usedIngredientsCount =
              selectedKg.values.where((v) => v > 0).length + extraIngredients.length;
          final targetValid = !useNewTargetName
              ? targetAlimentId != null
              : newTargetNameCtrl.text.trim().isNotEmpty;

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
                      'Faire un mélange maison',
                      style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Choisis un aliment déjà enregistré ou écris un nouveau nom, puis sélectionne tes ingrédients.',
                      style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
                    ),
                    const SizedBox(height: 14),

                    // Choix : Aliment existant OU écrire un nouveau nom
                    const Text(
                      'Aliment obtenu après mélange',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (prets.isNotEmpty) ...[
                          Expanded(
                            child: ChoiceChip(
                              label: const Center(child: Text('Déjà ajouté')),
                              selected: !useNewTargetName,
                              selectedColor: AppTheme.primaryGreen,
                              checkmarkColor: Colors.white,
                              backgroundColor: Colors.white,
                              labelStyle: TextStyle(
                                color: !useNewTargetName ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                              onSelected: (_) => setModalState(() => useNewTargetName = false),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('+ Nouveau nom')),
                            selected: useNewTargetName,
                            selectedColor: AppTheme.primaryGreen,
                            checkmarkColor: Colors.white,
                            backgroundColor: Colors.white,
                            labelStyle: TextStyle(
                              color: useNewTargetName ? Colors.white : Colors.black87,
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                            onSelected: (_) => setModalState(() => useNewTargetName = true),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    if (!useNewTargetName && prets.isNotEmpty)
                      DropdownButtonFormField<String>(
                        initialValue: targetAlimentId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Sélectionner l\'aliment',
                          prefixIcon: Icon(Icons.blender_outlined),
                        ),
                        items: prets
                            .map(
                              (a) => DropdownMenuItem(
                                value: a.id,
                                child: Text(
                                  '${a.nom} (actuel : ${a.stockKg.toStringAsFixed(0)} kg)',
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setModalState(() => targetAlimentId = v);
                        },
                      )
                    else
                      TextField(
                        controller: newTargetNameCtrl,
                        onChanged: (_) => setModalState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Nom du nouvel aliment fabriqué',
                          hintText: 'Ex : Mélange Pondeuse Spécial Maison',
                          prefixIcon: Icon(Icons.edit_note_rounded),
                        ),
                      ),

                    const SizedBox(height: 16),
                    const Text(
                      'Ingrédients du stock (touche les kg pour taper)',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),

                    for (final mp in mps) ...[
                      _IngredientMixRow(
                        nom: mp.nom,
                        stockDispoKg: mp.stockKg,
                        selectedKg: selectedKg[mp.id] ?? 0,
                        onTapDirectInput: () => editKgDirectly(
                          ctx,
                          mp.nom,
                          selectedKg[mp.id] ?? 0,
                          (v) => setModalState(() => selectedKg[mp.id] = v),
                        ),
                        onChanged: (nextKg) {
                          setModalState(() {
                            selectedKg[mp.id] = nextKg.clamp(0.0, 100000.0);
                          });
                        },
                      ),
                      const SizedBox(height: 8),
                    ],

                    // Ingrédients supplémentaires ajoutés librement
                    if (extraIngredients.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      const Text(
                        'Ingrédients supplémentaires',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      for (var i = 0; i < extraIngredients.length; i++)
                        Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppTheme.infoBlue.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppTheme.infoBlue.withValues(alpha: 0.25)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.add_circle_outline_rounded, size: 18, color: AppTheme.infoBlue),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  extraIngredients[i].nom,
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                ),
                              ),
                              Text(
                                '+${extraIngredients[i].kg.toStringAsFixed(0)} kg',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: AppTheme.infoBlue,
                                ),
                              ),
                              const SizedBox(width: 4),
                              InkWell(
                                onTap: () => setModalState(() => extraIngredients.removeAt(i)),
                                child: const Icon(Icons.close_rounded, size: 18, color: AppTheme.dangerRed),
                              ),
                            ],
                          ),
                        ),
                    ],

                    const SizedBox(height: 6),
                    if (!showAddExtraForm)
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 42),
                            foregroundColor: AppTheme.infoBlue,
                            side: BorderSide(color: AppTheme.infoBlue.withValues(alpha: 0.5)),
                          ),
                          onPressed: () => setModalState(() => showAddExtraForm = true),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Ajouter un ingrédient supplémentaire'),
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppTheme.infoBlue.withValues(alpha: 0.4)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Nouvel ingrédient / supplément',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: extraNameCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Nom (ex : Son de riz, Sel, Calcaire...)',
                                isDense: true,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: extraKgCtrl,
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    decoration: const InputDecoration(
                                      labelText: 'Quantité (kg)',
                                      isDense: true,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                TextButton(
                                  onPressed: () => setModalState(() => showAddExtraForm = false),
                                  child: const Text('Annuler'),
                                ),
                                FilledButton(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppTheme.infoBlue,
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  ),
                                  onPressed: () {
                                    final nom = extraNameCtrl.text.trim();
                                    final kg = double.tryParse(
                                          extraKgCtrl.text.trim().replaceAll(',', '.'),
                                        ) ??
                                        0;
                                    if (nom.isEmpty || kg <= 0) return;
                                    setModalState(() {
                                      extraIngredients.add((nom: nom, kg: kg));
                                      extraNameCtrl.clear();
                                      extraKgCtrl.text = '25';
                                      showAddExtraForm = false;
                                    });
                                  },
                                  child: const Text('Ajouter'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                    const SizedBox(height: 12),

                    // Récapitulatif total fabriqué
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: hasStockError
                            ? AppTheme.dangerRed.withValues(alpha: 0.08)
                            : AppTheme.surfaceTint,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            hasStockError ? Icons.error_outline_rounded : Icons.blender_rounded,
                            color: hasStockError ? AppTheme.dangerRed : AppTheme.primaryGreen,
                            size: 26,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  hasStockError
                                      ? 'Stock insuffisant sur un ingrédient !'
                                      : 'Mélange obtenu ($usedIngredientsCount ingrédient(s))',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: hasStockError ? AppTheme.dangerRed : Colors.grey.shade800,
                                  ),
                                ),
                                Text(
                                  '+ ${totalMelangeKg.toStringAsFixed(0)} kg  (${(totalMelangeKg / 50).toStringAsFixed(1)} sacs)',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: hasStockError ? AppTheme.dangerRed : AppTheme.primaryGreen,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: (totalMelangeKg <= 0 || hasStockError || !targetValid)
                            ? null
                            : () async {
                                final authVm = context.read<AuthViewModel>();
                                late String targetNom;

                                if (authVm.isPreviewMode) {
                                  final resumeParts = <String>[];
                                  setState(() {
                                    for (final mp in mps) {
                                      final used = selectedKg[mp.id] ?? 0;
                                      if (used > 0) {
                                        final mpIdx = _aliments.indexWhere((a) => a.id == mp.id);
                                        if (mpIdx != -1) {
                                          _aliments[mpIdx] = _aliments[mpIdx].copyWith(
                                            stockKg: (_aliments[mpIdx].stockKg - used).clamp(0, 9999999),
                                          );
                                        }
                                        resumeParts.add('${mp.nom} -${used.toStringAsFixed(0)} kg');
                                      }
                                    }
                                    for (final extra in extraIngredients) {
                                      resumeParts.add('${extra.nom} (${extra.kg.toStringAsFixed(0)} kg)');
                                    }

                                    if (useNewTargetName) {
                                      targetNom = newTargetNameCtrl.text.trim();
                                      _aliments.insert(
                                        0,
                                        _AlimentStock(
                                          id: 'ALIM-${_aliments.length + 1}',
                                          rawId: _aliments.length + 10,
                                          nom: targetNom,
                                          estMatierePremiere: false,
                                          stockKg: totalMelangeKg,
                                          seuilAlerteKg: 300,
                                          consoJourKg: 100,
                                          dernierFournisseur: 'Mélange maison',
                                        ),
                                      );
                                    } else {
                                      final targetIdx =
                                          _aliments.indexWhere((a) => a.id == targetAlimentId);
                                      targetNom = _aliments[targetIdx].nom;
                                      _aliments[targetIdx] = _aliments[targetIdx].copyWith(
                                        stockKg: _aliments[targetIdx].stockKg + totalMelangeKg,
                                        dernierFournisseur: 'Mélange maison',
                                      );
                                    }

                                    _mouvements.insert(
                                      0,
                                      _StockMouvement(
                                        libelle: 'Mélange fabriqué : $targetNom',
                                        detail: resumeParts.join(', '),
                                        deltaLabel: '+${totalMelangeKg.toStringAsFixed(0)} kg',
                                        dateLabel: 'À l\'instant',
                                        isEntree: true,
                                      ),
                                    );
                                  });
                                  Navigator.pop(ctx);
                                } else {
                                  final fermeId = authVm.activeFerme?.id;
                                  if (fermeId == null) return;
                                  final stockItems = <MelangeIngredientStock>[
                                    for (final mp in mps)
                                      if ((selectedKg[mp.id] ?? 0) > 0)
                                        MelangeIngredientStock(
                                          alimentId: mp.rawId,
                                          quantiteKg: selectedKg[mp.id]!,
                                        ),
                                  ];
                                  final extraItems = extraIngredients
                                      .map((e) => MelangeIngredientExtra(nom: e.nom, quantiteKg: e.kg))
                                      .toList();

                                  int? targetRawId;
                                  if (!useNewTargetName && targetAlimentId != null) {
                                    final targetObj =
                                        prets.where((a) => a.id == targetAlimentId).firstOrNull;
                                    targetRawId = targetObj?.rawId;
                                    targetNom = targetObj?.nom ?? 'Mélange maison';
                                  } else {
                                    targetNom = newTargetNameCtrl.text.trim();
                                  }

                                  try {
                                    await context.read<StockRepository>().fabriquerMelange(
                                          fermeId,
                                          targetAlimentId: useNewTargetName ? null : targetRawId,
                                          nouveauNomAliment: useNewTargetName ? targetNom : null,
                                          seuilCritiqueKg: 300,
                                          ingredientsStock: stockItems,
                                          ingredientsSupplementaires: extraItems,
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
                                  title: 'Mélange fabriqué !',
                                  subtitle: targetNom,
                                  highlight: '+ ${totalMelangeKg.toStringAsFixed(0)} kg (${(totalMelangeKg / 50).toStringAsFixed(1)} sacs)',
                                  details: 'Matières premières déduites automatiquement.',
                                  icon: Icons.blender_rounded,
                                );
                              },
                        icon: const Icon(Icons.check_circle_rounded),
                        label: Text('Valider le mélange (+${totalMelangeKg.toStringAsFixed(0)} kg)'),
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

  void _openApproModal(_AlimentStock aliment) {
    final qteCtrl = TextEditingController(text: '500');
    final fournCtrl = TextEditingController(text: aliment.dernierFournisseur);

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
              Text(
                'Nouvel achat • ${aliment.nom}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                'Stock actuel : ${aliment.stockKg.toStringAsFixed(0)} kg (${(aliment.stockKg / 50).floor()} sacs)',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: qteCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Quantité achetée / reçue (kg)',
                  hintText: 'Ex : 500 (10 sacs de 50 kg)',
                  prefixIcon: Icon(Icons.add_box_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: fournCtrl,
                decoration: const InputDecoration(
                  labelText: 'Fournisseur',
                  prefixIcon: Icon(Icons.local_shipping_outlined),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () async {
                    final qte = double.tryParse(qteCtrl.text.trim().replaceAll(',', '.')) ?? 0;
                    if (qte <= 0) return;
                    final fourn = fournCtrl.text.trim().isEmpty
                        ? aliment.dernierFournisseur
                        : fournCtrl.text.trim();
                    final authVm = context.read<AuthViewModel>();
                    if (authVm.isPreviewMode) {
                      setState(() {
                        final idx = _aliments.indexWhere((a) => a.id == aliment.id);
                        if (idx != -1) {
                          _aliments[idx] = _aliments[idx].copyWith(
                            stockKg: _aliments[idx].stockKg + qte,
                            dernierFournisseur: fourn,
                          );
                        }
                        _mouvements.insert(
                          0,
                          _StockMouvement(
                            libelle: 'Achat ${aliment.nom}',
                            detail: '${aliment.estMatierePremiere ? "Matière première" : "Aliment prêt"} • $fourn',
                            deltaLabel: '+${qte.toStringAsFixed(0)} kg',
                            dateLabel: 'À l\'instant',
                            isEntree: true,
                          ),
                        );
                      });
                      Navigator.pop(ctx);
                    } else {
                      final fermeId = authVm.activeFerme?.id;
                      if (fermeId == null) return;
                      try {
                        await context.read<StockRepository>().entreeStockAliment(
                              fermeId,
                              aliment.rawId,
                              quantiteKg: qte,
                              motif: 'Approvisionnement • $fourn',
                              enregistrerCharge: true,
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
                      title: 'Stock ajouté !',
                      subtitle: '${aliment.nom} • $fourn',
                      highlight: '+ ${qte.toStringAsFixed(0)} kg (${(qte / 50).toStringAsFixed(1)} sacs)',
                      icon: Icons.add_box_rounded,
                    );
                  },
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Ajouter au stock'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openAjusterAlimentModal(_AlimentStock aliment) {
    final qteCtrl = TextEditingController(text: '50');
    final motifCtrl = TextEditingController();
    bool isRetrait = true;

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
                  'Corriger le stock • ${aliment.nom}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(child: Text('Perte / Retrait (-)')),
                        selected: isRetrait,
                        selectedColor: AppTheme.dangerRed,
                        checkmarkColor: Colors.white,
                        backgroundColor: Colors.white,
                        labelStyle: TextStyle(
                          color: isRetrait ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) => setModalState(() => isRetrait = true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(child: Text('En plus (+)')),
                        selected: !isRetrait,
                        selectedColor: AppTheme.primaryGreen,
                        checkmarkColor: Colors.white,
                        backgroundColor: Colors.white,
                        labelStyle: TextStyle(
                          color: !isRetrait ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) => setModalState(() => isRetrait = false),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: qteCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Quantité (kg)',
                    prefixIcon: Icon(Icons.scale_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: motifCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Raison (obligatoire)',
                    hintText: 'Ex : Sac mouillé / Recomptage au magasin',
                    prefixIcon: Icon(Icons.notes_rounded),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      final qte = double.tryParse(qteCtrl.text.trim().replaceAll(',', '.')) ?? 0;
                      final motif = motifCtrl.text.trim();
                      if (qte <= 0 || motif.isEmpty) return;

                      final authVm = context.read<AuthViewModel>();
                      if (authVm.isPreviewMode) {
                        setState(() {
                          final idx = _aliments.indexWhere((a) => a.id == aliment.id);
                          if (idx != -1) {
                            final nextKg = isRetrait
                                ? (_aliments[idx].stockKg - qte).clamp(0.0, 999999.0)
                                : _aliments[idx].stockKg + qte;
                            _aliments[idx] = _aliments[idx].copyWith(stockKg: nextKg);
                          }
                          _mouvements.insert(
                            0,
                            _StockMouvement(
                              libelle: 'Correction : $motif',
                              detail: aliment.nom,
                              deltaLabel: '${isRetrait ? "-" : "+"}${qte.toStringAsFixed(0)} kg',
                              dateLabel: 'À l\'instant',
                              isEntree: !isRetrait,
                            ),
                          );
                        });
                        Navigator.pop(ctx);
                      } else {
                        final fermeId = authVm.activeFerme?.id;
                        if (fermeId == null) return;
                        try {
                          await context.read<StockRepository>().ajusterStockAliment(
                                fermeId,
                                aliment.rawId,
                                variationKg: isRetrait ? -qte : qte,
                                motif: motif,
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
                        title: 'Stock corrigé !',
                        subtitle: aliment.nom,
                        highlight: '${isRetrait ? "-" : "+"}${qte.toStringAsFixed(0)} kg',
                        details: 'Raison : $motif',
                        icon: Icons.tune_rounded,
                        color: isRetrait ? AppTheme.accentAmber : AppTheme.primaryGreen,
                      );
                    },
                    child: const Text('Enregistrer la correction'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openCreateAlimentModal() {
    final nomCtrl = TextEditingController();
    final stockCtrl = TextEditingController(text: '500');
    final seuilCtrl = TextEditingController(text: '200');
    bool estMatierePremiere = true;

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
                  'Ajouter un aliment ou ingrédient',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(child: Text('Matière première')),
                        selected: estMatierePremiere,
                        selectedColor: AppTheme.infoBlue,
                        checkmarkColor: Colors.white,
                        backgroundColor: Colors.white,
                        labelStyle: TextStyle(
                          color: estMatierePremiere ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                        onSelected: (_) => setModalState(() => estMatierePremiere = true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(child: Text('Aliment prêt')),
                        selected: !estMatierePremiere,
                        selectedColor: AppTheme.primaryGreen,
                        checkmarkColor: Colors.white,
                        backgroundColor: Colors.white,
                        labelStyle: TextStyle(
                          color: !estMatierePremiere ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                        onSelected: (_) => setModalState(() => estMatierePremiere = false),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nomCtrl,
                  decoration: InputDecoration(
                    labelText: estMatierePremiere
                        ? 'Nom de la matière première'
                        : 'Nom de l\'aliment prêt',
                    hintText: estMatierePremiere
                        ? 'Ex : Son de blé, Maïs, Tourteau coton...'
                        : 'Ex : Pondeuse Spéciale Maison',
                    prefixIcon: const Icon(Icons.grain_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: stockCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Stock actuel (kg)',
                          prefixIcon: Icon(Icons.inventory_2_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: seuilCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Alerte stock bas (kg)',
                          prefixIcon: Icon(Icons.notifications_outlined),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () async {
                      final nom = nomCtrl.text.trim();
                      if (nom.isEmpty) return;
                      final stock = double.tryParse(stockCtrl.text.trim().replaceAll(',', '.')) ?? 0;
                      final seuil = double.tryParse(seuilCtrl.text.trim().replaceAll(',', '.')) ?? 200;

                      final authVm = context.read<AuthViewModel>();
                      if (authVm.isPreviewMode) {
                        setState(() {
                          _aliments.add(
                            _AlimentStock(
                              id: '${estMatierePremiere ? "MP" : "ALIM"}-${_aliments.length + 1}',
                              rawId: _aliments.length + 10,
                              nom: nom,
                              estMatierePremiere: estMatierePremiere,
                              stockKg: stock,
                              seuilAlerteKg: seuil,
                              consoJourKg: estMatierePremiere ? 0 : 60,
                              dernierFournisseur: 'À préciser',
                            ),
                          );
                        });
                        Navigator.pop(ctx);
                      } else {
                        final fermeId = authVm.activeFerme?.id;
                        if (fermeId == null) return;
                        try {
                          await context.read<StockRepository>().createStockAliment(
                                fermeId,
                                typeAliment: nom,
                                quantiteInitialeKg: stock,
                                seuilCritiqueKg: seuil,
                                estMatierePremiere: estMatierePremiere,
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
                        title: estMatierePremiere ? 'Ingrédient ajouté !' : 'Aliment ajouté !',
                        subtitle: nom,
                        highlight: '${stock.toStringAsFixed(0)} kg en stock',
                        icon: Icons.grain_rounded,
                        color: estMatierePremiere ? AppTheme.infoBlue : AppTheme.primaryGreen,
                      );
                    },
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Enregistrer'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openConfigTarifsModal() {
    final alvCtrl = TextEditingController(text: '$_prixAlveole');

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
                'Modifier le prix de l\'alvéole',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                'Ce prix sera appliqué automatiquement lors des ventes par le Commercial.',
                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: alvCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Prix d\'une alvéole (30 œufs) — FCFA',
                  prefixIcon: Icon(Icons.grid_view_rounded),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () async {
                    final a = int.tryParse(alvCtrl.text.trim()) ?? _prixAlveole;
                    if (a <= 0) return;

                    final authVm = context.read<AuthViewModel>();
                    if (authVm.isPreviewMode) {
                      setState(() => _prixAlveole = a);
                      Navigator.pop(ctx);
                    } else {
                      final fermeId = authVm.activeFerme?.id;
                      if (fermeId == null) return;
                      try {
                        await context.read<StockRepository>().updatePrixOeuf(
                              fermeId,
                              'COMMERCIALISABLE',
                              prixAlveole30: a.toDouble(),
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
                      title: 'Prix mis à jour !',
                      subtitle: 'Alvéole (30 œufs)',
                      highlight: _formatFcfa(a),
                      details: 'Appliqué immédiatement aux ventes du Commercial.',
                      icon: Icons.price_check_rounded,
                    );
                  },
                  icon: const Icon(Icons.price_check_rounded),
                  label: const Text('Enregistrer le prix'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openDeclarerCasseModal() {
    final nbCtrl = TextEditingController(text: '10');
    String selectedMotif = 'Manutention magasin';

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
                  'Signaler des œufs cassés en stock',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nbCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Nombre d\'œufs cassés / perdus',
                    prefixIcon: Icon(Icons.broken_image_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedMotif,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Raison',
                    prefixIcon: Icon(Icons.report_problem_outlined),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'Manutention magasin',
                      child: Text('Manutention magasin', overflow: TextOverflow.ellipsis),
                    ),
                    DropdownMenuItem(
                      value: 'Transport interne',
                      child: Text('Transport interne', overflow: TextOverflow.ellipsis),
                    ),
                    DropdownMenuItem(
                      value: 'Œufs périmés / déclassés',
                      child: Text('Œufs périmés / déclassés', overflow: TextOverflow.ellipsis),
                    ),
                    DropdownMenuItem(
                      value: 'Consommation / Don interne',
                      child: Text('Consommation / Don interne', overflow: TextOverflow.ellipsis),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setModalState(() => selectedMotif = v);
                  },
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: AppTheme.dangerRed),
                    onPressed: () async {
                      final nb = int.tryParse(nbCtrl.text.trim()) ?? 0;
                      if (nb <= 0) return;

                      final authVm = context.read<AuthViewModel>();
                      if (authVm.isPreviewMode) {
                        setState(() {
                          _oeufsCommercialisables =
                              (_oeufsCommercialisables - nb).clamp(0, 9999999);
                          _oeufsCassesMois += nb;
                        });
                        Navigator.pop(ctx);
                      } else {
                        final fermeId = authVm.activeFerme?.id;
                        if (fermeId == null) return;
                        try {
                          await context.read<StockRepository>().ajusterCasseOeufs(
                                fermeId,
                                'COMMERCIALISABLE',
                                variationUnites: -nb,
                                motif: selectedMotif,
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
                        title: 'Casse enregistrée',
                        subtitle: selectedMotif,
                        highlight: '- $nb œuf(s) retiré(s) du stock',
                        icon: Icons.broken_image_rounded,
                        color: AppTheme.dangerRed,
                      );
                    },
                    icon: const Icon(Icons.remove_circle_outline_rounded),
                    label: const Text('Retirer du stock'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final alertAlimentsCount = _aliments.where((a) => a.isCritique).length;

    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: _SubTabPill(
                  label: alertAlimentsCount > 0
                      ? 'Aliments ($alertAlimentsCount bas)'
                      : 'Aliments (${_aliments.length})',
                  icon: Icons.grain_rounded,
                  selected: _subTabIndex == 0,
                  accentColor: alertAlimentsCount > 0 ? AppTheme.accentAmber : AppTheme.primaryGreen,
                  onTap: () => setState(() => _subTabIndex = 0),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SubTabPill(
                  label: 'Œufs & Prix',
                  icon: Icons.egg_alt_outlined,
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
                  child: _subTabIndex == 0 ? _buildAlimentsView() : _buildOeufsTarifsView(),
                ),
        ),
      ],
    );
  }

  Widget _buildAlimentsView() {
    final totalPretsKg = _alimentsPrets.fold<double>(0, (acc, a) => acc + a.stockKg);
    final totalMpKg = _matieresPremieres.fold<double>(0, (acc, a) => acc + a.stockKg);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        // Bandeau résumé + bouton Faire un mélange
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
              const Text(
                'Magasin d\'aliments & ingrédients',
                style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _EggStatMini(
                      label: 'Aliments prêts',
                      value: '${totalPretsKg.toStringAsFixed(0)} kg (${(totalPretsKg / 50).floor()} sacs)',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _EggStatMini(
                      label: 'Matières premières',
                      value: '${totalMpKg.toStringAsFixed(0)} kg (${(totalMpKg / 50).floor()} sacs)',
                    ),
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
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _openFabriquerMelangeModal,
                  icon: const Icon(Icons.blender_outlined),
                  label: const Text(
                    'Faire un mélange maison',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        Row(
          children: [
            const Expanded(
              child: Text(
                'Mes stocks',
                style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
              ),
            ),
            FilledButton.icon(
              onPressed: _openCreateAlimentModal,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Ajouter'),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Filtre Aliments prêts / Matières premières / Tous
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['Tous', 'Aliments prêts', 'Matières premières'].map((f) {
              final selected = _alimentFilter == f;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(f),
                  selected: selected,
                  selectedColor: f == 'Matières premières' ? AppTheme.infoBlue : AppTheme.primaryGreen,
                  checkmarkColor: Colors.white,
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : Colors.grey.shade800,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                  onSelected: (_) => setState(() => _alimentFilter = f),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),

        for (final alim in _filteredAliments) ...[
          _AlimentCard(
            aliment: alim,
            onAppro: () => _openApproModal(alim),
            onAjuster: () => _openAjusterAlimentModal(alim),
          ),
          const SizedBox(height: 12),
        ],

        const SizedBox(height: 6),
        const Text(
          'Derniers mouvements',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),

        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < _mouvements.length; i++) ...[
                ListTile(
                  dense: true,
                  leading: CircleAvatar(
                    radius: 18,
                    backgroundColor: (_mouvements[i].isEntree ? AppTheme.primaryGreen : AppTheme.infoBlue)
                        .withValues(alpha: 0.12),
                    child: Icon(
                      _mouvements[i].isEntree ? Icons.south_west_rounded : Icons.north_east_rounded,
                      size: 18,
                      color: _mouvements[i].isEntree ? AppTheme.primaryGreen : AppTheme.infoBlue,
                    ),
                  ),
                  title: Text(
                    _mouvements[i].libelle,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  subtitle: Text(
                    '${_mouvements[i].detail} • ${_mouvements[i].dateLabel}',
                    style: TextStyle(fontSize: 11.8, color: Colors.grey.shade600),
                  ),
                  trailing: Text(
                    _mouvements[i].deltaLabel,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      color: _mouvements[i].isEntree ? AppTheme.primaryGreen : Colors.black87,
                    ),
                  ),
                ),
                if (i < _mouvements.length - 1) const Divider(height: 1, indent: 16, endIndent: 16),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOeufsTarifsView() {
    final totalAlveoles = _oeufsCommercialisables ~/ 30;
    final resteOeufs = _oeufsCommercialisables % 30;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        // Carte Héro Stock d'Œufs (100 % alvéoles)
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
              const Text(
                'Alvéoles prêtes à vendre',
                style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                '$totalAlveoles alvéoles',
                style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900),
              ),
              Text(
                'Soit $_oeufsCommercialisables œufs${resteOeufs > 0 ? " (+$resteOeufs en plus)" : ""}',
                style: const TextStyle(color: Colors.white70, fontSize: 12.5),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _EggStatMini(label: 'Petits', value: '$_oeufsPetits u'),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _EggStatMini(label: 'Sales', value: '$_oeufsSales u'),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _EggStatMini(label: 'Cassés mois', value: '$_oeufsCassesMois u'),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.dangerRed,
              side: BorderSide(color: AppTheme.dangerRed.withValues(alpha: 0.6)),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            onPressed: _openDeclarerCasseModal,
            icon: const Icon(Icons.broken_image_outlined, size: 19),
            label: const Text(
              'Signaler des œufs cassés en stock',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),

        const SizedBox(height: 20),

        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Prix de vente des œufs',
                    style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'Modifiable par Propriétaire & Chef d\'Élevage',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
            ),
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.surfaceTint,
                foregroundColor: AppTheme.primaryGreen,
              ),
              onPressed: _openConfigTarifsModal,
              icon: const Icon(Icons.edit_outlined, size: 17),
              label: const Text('Modifier'),
            ),
          ],
        ),
        const SizedBox(height: 10),

        _TarifRowCard(
          titre: 'Alvéole (30 œufs)',
          sousTitre: 'Prix unique appliqué aux ventes',
          prix: _formatFcfa(_prixAlveole),
          icon: Icons.grid_view_rounded,
          color: AppTheme.primaryGreen,
        ),
      ],
    );
  }
}

class _IngredientMixRow extends StatelessWidget {
  const _IngredientMixRow({
    required this.nom,
    required this.stockDispoKg,
    required this.selectedKg,
    required this.onTapDirectInput,
    required this.onChanged,
  });

  final String nom;
  final double stockDispoKg;
  final double selectedKg;
  final VoidCallback onTapDirectInput;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final overStock = selectedKg > stockDispoKg;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: overStock ? AppTheme.dangerRed.withValues(alpha: 0.06) : const Color(0xFFF6F8F5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: overStock ? AppTheme.dangerRed : const Color(0xFFE0EAE0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nom, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    Text(
                      'Dispo : ${stockDispoKg.toStringAsFixed(0)} kg (${(stockDispoKg / 50).floor()} sacs)',
                      style: TextStyle(
                        fontSize: 11.8,
                        color: overStock ? AppTheme.dangerRed : Colors.grey.shade600,
                        fontWeight: overStock ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: onTapDirectInput,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: overStock
                          ? AppTheme.dangerRed
                          : selectedKg > 0
                              ? AppTheme.primaryGreen
                              : Colors.grey.shade300,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${selectedKg.toStringAsFixed(0)} kg',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: overStock
                              ? AppTheme.dangerRed
                              : selectedKg > 0
                                  ? AppTheme.primaryGreen
                                  : Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.edit_rounded,
                        size: 14,
                        color: overStock ? AppTheme.dangerRed : Colors.grey.shade600,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _MixMiniBtn(
                  label: '-50 kg',
                  isAdd: false,
                  onTap: () => onChanged(selectedKg - 50),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _MixMiniBtn(
                  label: '-10',
                  isAdd: false,
                  onTap: () => onChanged(selectedKg - 10),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _MixMiniBtn(
                  label: '+10',
                  isAdd: true,
                  onTap: () => onChanged(selectedKg + 10),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _MixMiniBtn(
                  label: '+50 kg',
                  isAdd: true,
                  onTap: () => onChanged(selectedKg + 50),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MixMiniBtn extends StatelessWidget {
  const _MixMiniBtn({required this.label, required this.isAdd, required this.onTap});

  final String label;
  final bool isAdd;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isAdd ? AppTheme.primaryGreen : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isAdd ? AppTheme.primaryGreen : Colors.grey.shade300,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: isAdd ? Colors.white : Colors.black87,
          ),
        ),
      ),
    );
  }
}

class _SubTabPill extends StatelessWidget {
  const _SubTabPill({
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

class _AlimentCard extends StatelessWidget {
  const _AlimentCard({
    required this.aliment,
    required this.onAppro,
    required this.onAjuster,
  });

  final _AlimentStock aliment;
  final VoidCallback onAppro;
  final VoidCallback onAjuster;

  @override
  Widget build(BuildContext context) {
    final critique = aliment.isCritique;
    final accent = critique
        ? AppTheme.dangerRed
        : (aliment.estMatierePremiere ? AppTheme.infoBlue : AppTheme.primaryGreen);
    final ratio = (aliment.stockKg / (aliment.seuilAlerteKg * 2)).clamp(0.0, 1.0);
    final sacs = (aliment.stockKg / 50).floor();

    return Card(
      margin: EdgeInsets.zero,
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
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    aliment.estMatierePremiere ? Icons.spa_outlined : Icons.grain_rounded,
                    color: accent,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        aliment.nom,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        '${aliment.estMatierePremiere ? "Matière première" : "Aliment prêt"} • ${aliment.dernierFournisseur}',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    critique ? 'Stock bas' : 'OK',
                    style: TextStyle(color: accent, fontSize: 11.5, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${aliment.stockKg.toStringAsFixed(0)} kg ($sacs sacs)',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                ),
                Text(
                  'Seuil : ${aliment.seuilAlerteKg.toStringAsFixed(0)} kg',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700, fontWeight: FontWeight.w600),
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
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)),
                    onPressed: onAjuster,
                    icon: const Icon(Icons.tune_rounded, size: 17),
                    label: const Text('Corriger'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 42)),
                    onPressed: onAppro,
                    icon: const Icon(Icons.add_box_outlined, size: 17),
                    label: const Text('Nouvel achat'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EggStatMini extends StatelessWidget {
  const _EggStatMini({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
          const SizedBox(height: 2),
          Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _TarifRowCard extends StatelessWidget {
  const _TarifRowCard({
    required this.titre,
    required this.sousTitre,
    required this.prix,
    required this.icon,
    required this.color,
  });

  final String titre;
  final String sousTitre;
  final String prix;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titre, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                  Text(sousTitre, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              prix,
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _AlimentStock {
  const _AlimentStock({
    required this.id,
    required this.rawId,
    required this.nom,
    required this.estMatierePremiere,
    required this.stockKg,
    required this.seuilAlerteKg,
    required this.consoJourKg,
    required this.dernierFournisseur,
  });

  final String id;
  final int rawId;
  final String nom;
  final bool estMatierePremiere;
  final double stockKg;
  final double seuilAlerteKg;
  final double consoJourKg;
  final String dernierFournisseur;

  bool get isCritique => stockKg <= seuilAlerteKg;

  _AlimentStock copyWith({double? stockKg, String? dernierFournisseur}) {
    return _AlimentStock(
      id: id,
      rawId: rawId,
      nom: nom,
      estMatierePremiere: estMatierePremiere,
      stockKg: stockKg ?? this.stockKg,
      seuilAlerteKg: seuilAlerteKg,
      consoJourKg: consoJourKg,
      dernierFournisseur: dernierFournisseur ?? this.dernierFournisseur,
    );
  }
}

class _StockMouvement {
  const _StockMouvement({
    required this.libelle,
    required this.detail,
    required this.deltaLabel,
    required this.dateLabel,
    required this.isEntree,
  });

  final String libelle;
  final String detail;
  final String deltaLabel;
  final String dateLabel;
  final bool isEntree;
}
