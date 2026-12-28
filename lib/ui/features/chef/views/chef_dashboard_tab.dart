import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../data/repositories/dashboard_repository.dart';
import '../../../../data/repositories/elevage_repository.dart';
import '../../../../data/repositories/sante_repository.dart';
import '../../../../data/repositories/stock_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../../domain/models/dashboard_equipe_models.dart';
import '../../../../domain/models/elevage_models.dart';
import '../../../../domain/models/sante_stocks_models.dart';
import '../../auth/view_models/auth_view_model.dart';

/// Page 1 du Chef d'Élevage : Tableau de Bord Technique & Sanitaire.
/// Strictement zootechnique (zéro donnée financière/commerciale) : taux de ponte,
/// indice de consommation, mortalité, suivi des passages agents, courbe vs norme souche
/// et alertes sanitaires/stocks prioritaires.
class ChefDashboardTab extends StatefulWidget {
  const ChefDashboardTab({
    super.key,
    required this.fermeNom,
    required this.onNavigateTab,
  });

  final String fermeNom;
  final ValueChanged<int> onNavigateTab;

  @override
  State<ChefDashboardTab> createState() => _ChefDashboardTabState();
}

class _ChefDashboardTabState extends State<ChefDashboardTab> {
  int _selectedPeriodIndex = 0; // 0: Aujourd'hui, 1: 7 jours, 2: Ce mois
  String _selectedLot = 'LOT-2026-01 (ISA Brown)';
  bool _isLoading = false;
  bool _hasLoadedOnce = false;
  String? _error;

  DashboardResumeModel? _realResume;
  List<LotModel> _realLots = const [];
  List<ReleveModel> _todayReleves = const [];
  List<StockAlimentModel> _realAliments = const [];
  List<ProphylaxieModel> _realSoins = const [];
  List<AlerteModel> _realAlertes = const [];
  CourbePonteLotModel? _realCourbe;

  static const _periods = ['Aujourd\'hui', '7 jours', 'Ce mois'];
  static const _previewLots = [
    'LOT-2026-01 (ISA Brown)',
    'LOT-2026-02 (Lohmann Brown)',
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
      final dashRepo = context.read<DashboardRepository>();
      final elevRepo = context.read<ElevageRepository>();
      final stockRepo = context.read<StockRepository>();
      final santeRepo = context.read<SanteRepository>();
      final today = todayIsoDate();

      final results = await Future.wait<dynamic>([
        dashRepo.getResume(fermeId),
        elevRepo.listLots(fermeId, actifsSeulement: true),
        elevRepo.listReleves(fermeId, debut: today, fin: today).catchError((_) => <ReleveModel>[]),
        stockRepo.listStocksAliments(fermeId).catchError((_) => <StockAlimentModel>[]),
        santeRepo.listInterventions(fermeId).catchError((_) => <ProphylaxieModel>[]),
        santeRepo.listAlertes(fermeId, nonLuesSeulement: true).catchError((_) => <AlerteModel>[]),
      ]);

      final resume = results[0] as DashboardResumeModel;
      final lots = results[1] as List<LotModel>;
      final releves = results[2] as List<ReleveModel>;
      final aliments = results[3] as List<StockAlimentModel>;
      final soins = results[4] as List<ProphylaxieModel>;
      final alertes = results[5] as List<AlerteModel>;

      String selectedLotLabel = _selectedLot;
      LotModel? chosen;
      if (lots.isNotEmpty) {
        chosen = lots.firstWhere(
          (l) => '${l.codeLot} (${l.soucheNom})' == _selectedLot,
          orElse: () => lots.first,
        );
        selectedLotLabel = '${chosen.codeLot} (${chosen.soucheNom})';
      }

      if (!mounted) return;
      setState(() {
        _realResume = resume;
        _realLots = lots;
        _todayReleves = releves;
        _realAliments = aliments;
        _realSoins = soins;
        _realAlertes = alertes;
        _selectedLot = selectedLotLabel;
        _hasLoadedOnce = true;
        _isLoading = false;
      });

      // Charge la courbe sans bloquer l'affichage des KPIs
      if (chosen != null) {
        dashRepo.getCourbePonteLot(fermeId, chosen.id).then((courbe) {
          if (!mounted) return;
          setState(() => _realCourbe = courbe);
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

  Future<void> _onSelectLot(String? val) async {
    if (val == null) return;
    setState(() => _selectedLot = val);
    final authVm = context.read<AuthViewModel>();
    if (authVm.isPreviewMode) return;
    final fermeId = authVm.activeFerme?.id;
    if (fermeId == null) return;
    final lot = _realLots.where((l) => '${l.codeLot} (${l.soucheNom})' == val).firstOrNull;
    if (lot == null) return;
    try {
      final courbe = await context.read<DashboardRepository>().getCourbePonteLot(fermeId, lot.id);
      if (mounted) setState(() => _realCourbe = courbe);
    } catch (_) {}
  }

  List<String> get _lotLabels {
    if (context.read<AuthViewModel>().isPreviewMode) return _previewLots;
    return _realLots.map((l) => '${l.codeLot} (${l.soucheNom})').toList();
  }

  _ChefMockData get _data {
    final r = _realResume;
    if (r != null) {
      final oeufsJour = _todayReleves.fold<int>(0, (acc, e) => acc + e.oeufsCommercialisables);
      final cassesJour = _todayReleves.fold<int>(0, (acc, e) => acc + e.oeufsFelesCasses);
      final totalOeufsJour = _todayReleves.fold<int>(0, (acc, e) => acc + e.totalOeufsJour);
      final alimJour = _todayReleves.fold<double>(0, (acc, e) => acc + e.quantiteAlimentKg);
      final tauxCasse = totalOeufsJour > 0 ? (cassesJour * 100.0 / totalOeufsJour) : 0.0;
      final totalStockAlim = _realAliments.fold<double>(0, (acc, a) => acc + a.quantiteActuelleKg);
      final soinsAFaire = _realSoins.where((s) => s.isPlanifie).length;

      return _ChefMockData(
        tauxPonte: '${r.tauxPonteMoyenPct.toStringAsFixed(1)} %',
        ecartNorme: '${r.nombreLotsActifs} bande(s)',
        effectifActif: '${r.effectifTotalActif}',
        productionAlveoles: '${oeufsJour ~/ 30} alv.',
        productionOeufsSub: '$oeufsJour œufs',
        indiceConso: '${r.consoMoyenneParSujetG.toStringAsFixed(0)} g/j',
        alimentTotal: '${alimJour.toStringAsFixed(0)} kg',
        mortalitePct: '${r.tauxMortaliteMoyen7jPct.toStringAsFixed(2)} %',
        mortaliteSub: r.tauxMortaliteMoyen7jPct < 1.0 ? 'Normal (< 1 %)' : 'À surveiller !',
        tauxCassePct: '${tauxCasse.toStringAsFixed(1)} %',
        tauxCasseSub: '$cassesJour cassés aujourd\'hui',
        stockAlimentKg: '${totalStockAlim.toStringAsFixed(0)} kg',
        stockAlimentSub: r.stocksAlimentsCritiquesCount > 0
            ? '${r.stocksAlimentsCritiquesCount} aliment(s) bas'
            : 'Stocks OK ✓',
        prophylaxieCount: '$soinsAFaire soin(s)',
        prophylaxieSub: 'à faire au calendrier',
      );
    }
    return switch (_selectedPeriodIndex) {
      0 => const _ChefMockData(
          tauxPonte: '92,1 %',
          ecartNorme: '+1,1 pt vs norme',
          effectifActif: '3 842',
          productionAlveoles: '89 alv.',
          productionOeufsSub: '2 670 œufs',
          indiceConso: '2,04',
          alimentTotal: '395 kg',
          mortalitePct: '0,05 %',
          mortaliteSub: '2 sujets • Normal',
          tauxCassePct: '1,3 %',
          tauxCasseSub: '35 œufs déclassés',
          stockAlimentKg: '620 kg',
          stockAlimentSub: '1 aliment sous seuil',
          prophylaxieCount: '2 soins',
          prophylaxieSub: '1 à J-2 • 1 semaine',
        ),
      1 => const _ChefMockData(
          tauxPonte: '91,4 %',
          ecartNorme: '+0,9 pt vs norme',
          effectifActif: '3 842',
          productionAlveoles: '618 alv.',
          productionOeufsSub: '18 540 œufs',
          indiceConso: '2,08',
          alimentTotal: '2 780 kg',
          mortalitePct: '0,21 %',
          mortaliteSub: '8 sujets • Seuil < 1%',
          tauxCassePct: '1,5 %',
          tauxCasseSub: '278 œufs déclassés',
          stockAlimentKg: '620 kg',
          stockAlimentSub: 'Autonomie ~1,5 j',
          prophylaxieCount: '3 soins',
          prophylaxieSub: '2 réalisés • 1 prévu',
        ),
      _ => const _ChefMockData(
          tauxPonte: '90,8 %',
          ecartNorme: '+0,3 pt vs norme',
          effectifActif: '3 842',
          productionAlveoles: '2 640 alv.',
          productionOeufsSub: '79 200 œufs',
          indiceConso: '2,10',
          alimentTotal: '11 850 kg',
          mortalitePct: '0,68 %',
          mortaliteSub: '26 sujets • Normal',
          tauxCassePct: '1,6 %',
          tauxCasseSub: 'Cible < 2,0 %',
          stockAlimentKg: '620 kg',
          stockAlimentSub: 'Réappro à prévoir',
          prophylaxieCount: '6 soins',
          prophylaxieSub: '100 % à jour',
        ),
    };
  }

  List<FlSpot> get _realCurveSpots {
    if (!context.read<AuthViewModel>().isPreviewMode) {
      final pts = _realCourbe?.points ?? const [];
      if (pts.isEmpty) return const [];
      return pts.map((p) => FlSpot(p.semaineAge.toDouble(), p.tauxPonteReelPct)).toList();
    }
    if (_selectedLot.contains('LOT-2026-02')) {
      return const [
        FlSpot(20, 46),
        FlSpot(22, 74),
        FlSpot(24, 88),
        FlSpot(26, 92),
        FlSpot(28, 93.5),
        FlSpot(30, 91.8),
      ];
    }
    return const [
      FlSpot(20, 52),
      FlSpot(22, 78),
      FlSpot(24, 91),
      FlSpot(26, 94.2),
      FlSpot(28, 95.0),
      FlSpot(30, 93.4),
    ];
  }

  List<FlSpot> get _normCurveSpots {
    if (!context.read<AuthViewModel>().isPreviewMode) {
      final pts = _realCourbe?.points ?? const [];
      if (pts.isEmpty) return const [];
      return pts.map((p) => FlSpot(p.semaineAge.toDouble(), p.tauxPonteNormePct)).toList();
    }
    return const [
      FlSpot(20, 50),
      FlSpot(22, 75),
      FlSpot(24, 90),
      FlSpot(26, 93.5),
      FlSpot(28, 94.5),
      FlSpot(30, 94.0),
    ];
  }

  Future<void> _downloadExport(BuildContext ctx, String format) async {
    final authVm = context.read<AuthViewModel>();
    Navigator.pop(ctx);
    if (authVm.isPreviewMode) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Export $format Élevage prêt (aperçu UI).'),
          backgroundColor: AppTheme.primaryGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final fermeId = authVm.activeFerme?.id;
    if (fermeId == null) return;
    try {
      await context.read<DashboardRepository>().openRapportExport(
            fermeId,
            type: 'elevage',
            format: format,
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

  void _showExportSheet() {
    showModalBottomSheet<void>(
      context: context,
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
              const Text(
                'Exporter le rapport d\'élevage',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                'Période : ${_periods[_selectedPeriodIndex]} • Données zootechniques & sanitaires',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 16),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                leading: CircleAvatar(
                  backgroundColor: AppTheme.dangerRed.withValues(alpha: 0.12),
                  child: const Icon(Icons.picture_as_pdf_rounded, color: AppTheme.dangerRed),
                ),
                title: const Text('Rapport Technique PDF', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Courbes de ponte, mortalité, IC et prophylaxie'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _downloadExport(ctx, 'pdf'),
              ),
              const SizedBox(height: 10),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                leading: CircleAvatar(
                  backgroundColor: AppTheme.primaryGreen.withValues(alpha: 0.12),
                  child: const Icon(Icons.table_chart_rounded, color: AppTheme.primaryGreen),
                ),
                title: const Text('Tableau Relevés Excel (.xlsx)', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Détail quotidien par bâtiment et souche'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _downloadExport(ctx, 'excel'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _realResume == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final d = _data;
    final isPreview = context.watch<AuthViewModel>().isPreviewMode;
    final lotLabels = _lotLabels;

    return RefreshIndicator(
      color: AppTheme.primaryGreen,
      onRefresh: () async {
        if (isPreview) {
          await Future<void>.delayed(const Duration(milliseconds: 400));
          return;
        }
        await _loadRealData();
      },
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
            const SizedBox(height: 12),
          ],
          // 1. Période + export technique
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List.generate(_periods.length, (i) {
                      final selected = _selectedPeriodIndex == i;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(_periods[i]),
                          selected: selected,
                          selectedColor: AppTheme.primaryGreen,
                          backgroundColor: Colors.white,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : Colors.grey.shade800,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(
                              color: selected ? AppTheme.primaryGreen : Colors.grey.shade300,
                            ),
                          ),
                          onSelected: (_) => setState(() => _selectedPeriodIndex = i),
                        ),
                      );
                    }),
                  ),
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Exporter rapport élevage',
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.surfaceTint,
                  foregroundColor: AppTheme.primaryGreen,
                ),
                icon: const Icon(Icons.download_rounded),
                onPressed: _showExportSheet,
              ),
            ],
          ),

          const SizedBox(height: 14),

          // 2. Carte Héro Performance Technique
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
                  color: AppTheme.primaryGreen.withValues(alpha: 0.28),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.egg_rounded, color: Colors.white70, size: 18),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Ponte de la ferme • ${widget.fermeNom}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        d.ecartNorme,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      d.tauxPonte,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        'Taux de ponte moyen',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _HeroMiniStat(
                        label: 'Poules vivantes',
                        value: d.effectifActif,
                        sub: isPreview
                            ? '3 bandes actives'
                            : '${_realLots.length} bande(s) active(s)',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _HeroMiniStat(
                        label: 'Ramassage',
                        value: d.productionAlveoles,
                        sub: d.productionOeufsSub,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _HeroMiniStat(
                        label: 'Aliment donné',
                        value: d.alimentTotal,
                        sub: 'IC ${d.indiceConso}',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // 3. Suivi en temps réel des passages terrain du jour
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.fact_check_outlined, color: AppTheme.primaryGreen, size: 20),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Ramassages d\'aujourd\'hui',
                          style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                        ),
                      ),
                      TextButton(
                        onPressed: () => widget.onNavigateTab(2),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text('Voir tout'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (isPreview) ...[
                    const _BuildingPassageRow(
                      batiment: 'BAT-A • LOT-2026-01',
                      alveoles: '42 alv.',
                      matin: true,
                      midi: true,
                      soir: false,
                    ),
                    const Divider(height: 16),
                    const _BuildingPassageRow(
                      batiment: 'BAT-B • LOT-2026-02',
                      alveoles: '20 alv.',
                      matin: true,
                      midi: false,
                      soir: false,
                    ),
                    const Divider(height: 16),
                    const _BuildingPassageRow(
                      batiment: 'BAT-C • LOT-2026-03 (Dém.)',
                      alveoles: '65 kg alim.',
                      matin: true,
                      midi: false,
                      soir: false,
                    ),
                  ] else if (_realLots.isEmpty) ...[
                    Text(
                      'Aucun lot actif pour le moment.',
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                    ),
                  ] else ...[
                    for (var i = 0; i < _realLots.length; i++) ...[
                      Builder(
                        builder: (_) {
                          final lot = _realLots[i];
                          final lotRels = _todayReleves.where((r) => r.lotId == lot.id).toList();
                          final passages = lotRels
                              .map((r) => extractPassageFromComment(r.commentaire))
                              .whereType<String>()
                              .toSet();
                          final alv = lotRels.fold<int>(0, (acc, r) => acc + r.alveolesComm);
                          final alim = lotRels.fold<double>(0, (acc, r) => acc + r.quantiteAlimentKg);
                          return _BuildingPassageRow(
                            batiment: '${lot.batimentCode} • ${lot.codeLot}',
                            alveoles: alv > 0 ? '$alv alv.' : '${alim.toStringAsFixed(0)} kg alim.',
                            matin: passages.contains('Matin') || (lotRels.isNotEmpty && passages.isEmpty),
                            midi: passages.contains('Midi'),
                            soir: passages.contains('Soir'),
                          );
                        },
                      ),
                      if (i < _realLots.length - 1) const Divider(height: 16),
                    ],
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // 4. Grille KPIs Techniques 2x2
          Row(
            children: [
              Expanded(
                child: _TechKpiCard(
                  title: 'Poules mortes',
                  value: d.mortalitePct,
                  subtitle: d.mortaliteSub,
                  icon: Icons.monitor_heart_outlined,
                  color: AppTheme.primaryGreen,
                  onTap: () => widget.onNavigateTab(2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _TechKpiCard(
                  title: 'Œufs cassés',
                  value: d.tauxCassePct,
                  subtitle: d.tauxCasseSub,
                  icon: Icons.broken_image_outlined,
                  color: AppTheme.infoBlue,
                  onTap: () => widget.onNavigateTab(2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _TechKpiCard(
                  title: 'Stock Aliments',
                  value: d.stockAlimentKg,
                  subtitle: d.stockAlimentSub,
                  icon: Icons.grain_rounded,
                  color: AppTheme.accentAmber,
                  onTap: () => widget.onNavigateTab(4),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _TechKpiCard(
                  title: 'Vaccins & Soins',
                  value: d.prophylaxieCount,
                  subtitle: d.prophylaxieSub,
                  icon: Icons.vaccines_outlined,
                  color: AppTheme.dangerRed,
                  onTap: () => widget.onNavigateTab(3),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // 5. Courbe de Ponte Réelle vs Norme Souche
          if (lotLabels.isNotEmpty && _realCurveSpots.isNotEmpty)
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Courbe de ponte vs Norme',
                            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceTint,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: lotLabels.contains(_selectedLot) ? _selectedLot : lotLabels.first,
                              isDense: true,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primaryGreen,
                              ),
                              items: lotLabels
                                  .map((l) => DropdownMenuItem(value: l, child: Text(l.split(' ').first)))
                                  .toList(),
                              onChanged: _onSelectLot,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$_selectedLot • Évolution par semaine',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 195,
                      child: LineChart(
                        LineChartData(
                          minY: 0,
                          maxY: 100,
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            horizontalInterval: 20,
                            getDrawingHorizontalLine: (v) => FlLine(
                              color: Colors.grey.shade200,
                              strokeWidth: 1,
                            ),
                          ),
                          borderData: FlBorderData(show: false),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 36,
                                interval: 20,
                                getTitlesWidget: (v, _) => Text(
                                  '${v.toInt()}%',
                                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                                ),
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                interval: 2,
                                getTitlesWidget: (v, _) => Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    'S${v.toInt()}',
                                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          lineBarsData: [
                            LineChartBarData(
                              spots: _realCurveSpots,
                              isCurved: true,
                              color: AppTheme.primaryGreen,
                              barWidth: 3,
                              dotData: const FlDotData(show: true),
                              belowBarData: BarAreaData(
                                show: true,
                                color: AppTheme.primaryGreen.withValues(alpha: 0.12),
                              ),
                            ),
                            LineChartBarData(
                              spots: _normCurveSpots,
                              isCurved: true,
                              color: AppTheme.accentAmber,
                              barWidth: 2,
                              dashArray: [6, 4],
                              dotData: const FlDotData(show: false),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        _LegendDot(color: AppTheme.primaryGreen, label: 'Ponte réelle'),
                        SizedBox(width: 18),
                        _LegendDot(color: AppTheme.accentAmber, label: 'Norme souche'),
                      ],
                    ),
                  ],
                ),
              ),
            )
          else
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.show_chart_rounded, color: Colors.grey.shade400, size: 30),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'La courbe de ponte s\'affichera dès les premiers ramassages enregistrés.',
                        style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 18),

          // 6. Alertes sanitaires & techniques prioritaires
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Alertes importantes',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
              TextButton(
                onPressed: () => widget.onNavigateTab(3),
                child: const Text('Tout voir'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (isPreview) ...[
            _AlertTile(
              title: 'Rappel Vaccin Newcastle (J-2)',
              subtitle: 'LOT-2026-01 • Prévu le 25/12 — Eau de boisson',
              severityLabel: 'CRITIQUE',
              color: AppTheme.dangerRed,
              icon: Icons.vaccines_rounded,
              onTap: () => widget.onNavigateTab(3),
            ),
            const SizedBox(height: 8),
            _AlertTile(
              title: 'Stock Aliment Pondeuse Phase 1 bas',
              subtitle: 'Reste 420 kg (seuil 500 kg) — ~1,5 jour d\'autonomie',
              severityLabel: 'STOCK',
              color: AppTheme.accentAmber,
              icon: Icons.inventory_2_outlined,
              onTap: () => widget.onNavigateTab(4),
            ),
            const SizedBox(height: 8),
            _AlertTile(
              title: 'Chaleur signalée en Poussinière C',
              subtitle: 'Incident agent à 11:30 — Contrôler ventilation',
              severityLabel: 'TERRAIN',
              color: AppTheme.infoBlue,
              icon: Icons.thermostat_rounded,
              onTap: () => widget.onNavigateTab(1),
            ),
          ] else if (_realAlertes.isEmpty) ...[
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_rounded, color: AppTheme.primaryGreen),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Aucune alerte urgente — tous les poulaillers sont au vert.',
                        style: TextStyle(fontSize: 13, color: Colors.grey.shade800, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            for (final al in _realAlertes.take(3)) ...[
              _AlertTile(
                title: al.titre,
                subtitle: al.message,
                severityLabel: al.severite == 'CRITICAL' ? 'URGENT' : 'INFO',
                color: al.severite == 'CRITICAL'
                    ? AppTheme.dangerRed
                    : (al.severite == 'WARNING' ? AppTheme.accentAmber : AppTheme.infoBlue),
                icon: switch (al.type) {
                  'RAPPEL_VACCIN' => Icons.vaccines_rounded,
                  'STOCK_CRITIQUE' => Icons.inventory_2_outlined,
                  'SURPEUPLEMENT_LOT' => Icons.home_work_outlined,
                  _ => Icons.warning_amber_rounded,
                },
                onTap: () => widget.onNavigateTab(
                  al.type == 'STOCK_CRITIQUE' ? 4 : (al.type == 'SURPEUPLEMENT_LOT' ? 1 : 3),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],

          const SizedBox(height: 18),

          // 7. Actions rapides Chef d'Élevage
          const Text(
            'Actions rapides',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.35,
            children: [
              _QuickActionBtn(
                label: 'Mes poulaillers',
                icon: Icons.egg_outlined,
                color: AppTheme.primaryGreen,
                onTap: () => widget.onNavigateTab(1),
              ),
              _QuickActionBtn(
                label: 'Noter ramassage',
                icon: Icons.edit_note_rounded,
                color: AppTheme.infoBlue,
                onTap: () => widget.onNavigateTab(2),
              ),
              _QuickActionBtn(
                label: 'Vaccins & Soins',
                icon: Icons.vaccines_outlined,
                color: AppTheme.dangerRed,
                onTap: () => widget.onNavigateTab(3),
              ),
              _QuickActionBtn(
                label: 'Stocks & Prix',
                icon: Icons.price_change_outlined,
                color: AppTheme.accentAmber,
                onTap: () => widget.onNavigateTab(4),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroMiniStat extends StatelessWidget {
  const _HeroMiniStat({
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
            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900),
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

class _BuildingPassageRow extends StatelessWidget {
  const _BuildingPassageRow({
    required this.batiment,
    required this.alveoles,
    required this.matin,
    required this.midi,
    required this.soir,
  });

  final String batiment;
  final String alveoles;
  final bool matin;
  final bool midi;
  final bool soir;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(batiment, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
              Text(alveoles, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            ],
          ),
        ),
        _PassageDot(label: 'M', done: matin),
        const SizedBox(width: 5),
        _PassageDot(label: 'Mi', done: midi),
        const SizedBox(width: 5),
        _PassageDot(label: 'S', done: soir),
      ],
    );
  }
}

class _PassageDot extends StatelessWidget {
  const _PassageDot({required this.label, required this.done});

  final String label;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: done ? AppTheme.primaryGreen.withValues(alpha: 0.14) : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: done ? AppTheme.primaryGreen : Colors.grey.shade300,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: done ? AppTheme.primaryGreen : Colors.grey.shade500,
        ),
      ),
    );
  }
}

class _TechKpiCard extends StatelessWidget {
  const _TechKpiCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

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
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 18, color: color),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                value,
                style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AlertTile extends StatelessWidget {
  const _AlertTile({
    required this.title,
    required this.subtitle,
    required this.severityLabel,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String severityLabel;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(13),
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
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(fontSize: 13.8, fontWeight: FontWeight.w800),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            severityLabel,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: color,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 12.2, color: Colors.grey.shade700),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionBtn extends StatelessWidget {
  const _QuickActionBtn({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade700),
        ),
      ],
    );
  }
}

class _ChefMockData {
  const _ChefMockData({
    required this.tauxPonte,
    required this.ecartNorme,
    required this.effectifActif,
    required this.productionAlveoles,
    required this.productionOeufsSub,
    required this.indiceConso,
    required this.alimentTotal,
    required this.mortalitePct,
    required this.mortaliteSub,
    required this.tauxCassePct,
    required this.tauxCasseSub,
    required this.stockAlimentKg,
    required this.stockAlimentSub,
    required this.prophylaxieCount,
    required this.prophylaxieSub,
  });

  final String tauxPonte;
  final String ecartNorme;
  final String effectifActif;
  final String productionAlveoles;
  final String productionOeufsSub;
  final String indiceConso;
  final String alimentTotal;
  final String mortalitePct;
  final String mortaliteSub;
  final String tauxCassePct;
  final String tauxCasseSub;
  final String stockAlimentKg;
  final String stockAlimentSub;
  final String prophylaxieCount;
  final String prophylaxieSub;
}
