import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';

/// Page 1 du Propriétaire : Tableau de Bord KPIs, Finances, Courbe de Ponte & Alertes.
/// Version UI-First avec données de démonstration réalistes (l'intégration API viendra après validation UI).
class OwnerDashboardTab extends StatefulWidget {
  const OwnerDashboardTab({
    super.key,
    required this.fermeNom,
    required this.onNavigateTab,
  });

  final String fermeNom;
  final ValueChanged<int> onNavigateTab;

  @override
  State<OwnerDashboardTab> createState() => _OwnerDashboardTabState();
}

class _OwnerDashboardTabState extends State<OwnerDashboardTab> {
  int _selectedPeriodIndex = 2; // 0: Aujourd'hui, 1: 7 jours, 2: Ce mois
  String _selectedLot = 'LOT-2026-01 (ISA Brown)';

  static const _periods = ['Aujourd\'hui', '7 jours', 'Ce mois'];
  static const _lots = [
    'LOT-2026-01 (ISA Brown)',
    'LOT-2026-02 (Lohmann Brown)',
  ];

  // Données de démonstration réactives selon la période choisie
  _DashboardMockData get _data {
    return switch (_selectedPeriodIndex) {
      0 => const _DashboardMockData(
          ca: '185 000 FCFA',
          charges: '92 000 FCFA',
          marge: '+ 93 000 FCFA',
          tendance: '+6,2 %',
          encaisse: '155 000 FCFA',
          creances: '420 000 FCFA',
          tauxPonte: '92,1 %',
          normePonte: 'Norme 91,0 %',
          effectif: '3 842',
          lotsActifs: '3 lots actifs',
          stockOeufs: '148 alv.',
          stockOeufsSub: '4 440 œufs prêts',
          mortalite: '0,16 %',
          mortaliteSub: '6 sujets aujourd\'hui',
        ),
      1 => const _DashboardMockData(
          ca: '1 240 000 FCFA',
          charges: '680 000 FCFA',
          marge: '+ 560 000 FCFA',
          tendance: '+9,8 %',
          encaisse: '1 080 000 FCFA',
          creances: '420 000 FCFA',
          tauxPonte: '91,4 %',
          normePonte: 'Norme 90,5 %',
          effectif: '3 842',
          lotsActifs: '3 lots actifs',
          stockOeufs: '148 alv.',
          stockOeufsSub: '4 440 œufs prêts',
          mortalite: '0,24 %',
          mortaliteSub: 'Seuil normal < 1 %',
        ),
      _ => const _DashboardMockData(
          ca: '4 850 000 FCFA',
          charges: '2 910 000 FCFA',
          marge: '+ 1 940 000 FCFA',
          tendance: '+12,4 %',
          encaisse: '4 430 000 FCFA',
          creances: '420 000 FCFA',
          tauxPonte: '91,4 %',
          normePonte: 'Norme 90,5 %',
          effectif: '3 842',
          lotsActifs: '3 lots actifs',
          stockOeufs: '148 alv.',
          stockOeufsSub: '4 440 œufs prêts',
          mortalite: '0,24 %',
          mortaliteSub: 'Seuil normal < 1 %',
        ),
    };
  }

  List<FlSpot> get _realCurveSpots {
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

  List<FlSpot> get _normCurveSpots => const [
        FlSpot(20, 50),
        FlSpot(22, 75),
        FlSpot(24, 90),
        FlSpot(26, 93.5),
        FlSpot(28, 94.5),
        FlSpot(30, 94.0),
      ];

  @override
  Widget build(BuildContext context) {
    final d = _data;

    return RefreshIndicator(
      color: AppTheme.primaryGreen,
      onRefresh: () async {
        await Future<void>.delayed(const Duration(milliseconds: 500));
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tableau de bord actualisé (mode aperçu UI)'),
            duration: Duration(seconds: 2),
          ),
        );
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          // 1. Sélecteur de période + bouton export rapide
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
                tooltip: 'Exporter rapport PDF / Excel',
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.surfaceTint,
                  foregroundColor: AppTheme.primaryGreen,
                ),
                onPressed: () => _showExportSheet(context),
                icon: const Icon(Icons.download_rounded),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 2. Carte Héro Financière (Marge Nette + CA / Charges / Créances)
          _FinanceHeroCard(
            periodLabel: _periods[_selectedPeriodIndex],
            data: d,
            onTapCreances: () => widget.onNavigateTab(3),
          ),
          const SizedBox(height: 16),

          // 3. Grille 2x2 KPIs Zootechniques & Stocks
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.38,
            children: [
              _KpiTile(
                title: 'Taux de ponte',
                value: d.tauxPonte,
                subtitle: d.normePonte,
                icon: Icons.trending_up_rounded,
                accentColor: AppTheme.primaryGreen,
                bgTint: AppTheme.surfaceTint,
                onTap: () => widget.onNavigateTab(1),
              ),
              _KpiTile(
                title: 'Poules vivantes',
                value: d.effectif,
                subtitle: d.lotsActifs,
                icon: Icons.egg_rounded,
                accentColor: AppTheme.infoBlue,
                bgTint: const Color(0xFFE3F2FD),
                onTap: () => widget.onNavigateTab(1),
              ),
              _KpiTile(
                title: 'Alvéoles en stock',
                value: d.stockOeufs,
                subtitle: d.stockOeufsSub,
                icon: Icons.inventory_2_rounded,
                accentColor: AppTheme.accentAmber,
                bgTint: const Color(0xFFFFF3E0),
                onTap: () => widget.onNavigateTab(2),
              ),
              _KpiTile(
                title: 'Poules mortes',
                value: d.mortalite,
                subtitle: d.mortaliteSub,
                icon: Icons.health_and_safety_rounded,
                accentColor: const Color(0xFF00695C),
                bgTint: const Color(0xFFE0F2F1),
                onTap: () => widget.onNavigateTab(1),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // 4. Graphique Courbe de Ponte Réelle vs Norme de la Souche
          _LayingCurveCard(
            selectedLot: _selectedLot,
            lots: _lots,
            realSpots: _realCurveSpots,
            normSpots: _normCurveSpots,
            onLotChanged: (val) {
              if (val != null) setState(() => _selectedLot = val);
            },
          ),
          const SizedBox(height: 18),

          // 5. Alertes Prioritaires (Stock critique & Vaccin J-2)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Alertes prioritaires',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              TextButton(
                onPressed: () => widget.onNavigateTab(2),
                child: const Text('Voir tout'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _AlertPreviewCard(
            title: 'Stock critique : Pondeuse Phase 1',
            subtitle: 'Reste 240 kg • Seuil critique : 300 kg',
            severityColor: AppTheme.dangerRed,
            icon: Icons.warning_amber_rounded,
            badgeText: 'CRITIQUE',
            onTap: () => widget.onNavigateTab(2),
          ),
          const SizedBox(height: 10),
          _AlertPreviewCard(
            title: 'Rappel vaccin J-2 : Newcastle (La Sota)',
            subtitle: 'Prévu le 25/12 • Lot LOT-2026-01 (Dr Koné)',
            severityColor: AppTheme.accentAmber,
            icon: Icons.vaccines_rounded,
            badgeText: 'J-2',
            onTap: () => widget.onNavigateTab(2),
          ),
          const SizedBox(height: 20),

          // 6. Raccourcis Rapides Propriétaire
          const Text(
            'Accès rapides',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _QuickActionChip(
                  icon: Icons.add_business_rounded,
                  label: 'Poulaillers',
                  color: AppTheme.primaryGreen,
                  onTap: () => widget.onNavigateTab(1),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickActionChip(
                  icon: Icons.sell_rounded,
                  label: 'Prix Alvéole',
                  color: AppTheme.accentAmber,
                  onTap: () => widget.onNavigateTab(2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _QuickActionChip(
                  icon: Icons.receipt_long_rounded,
                  label: 'Ventes & Impayés',
                  color: AppTheme.purpleCommercial,
                  onTap: () => widget.onNavigateTab(3),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickActionChip(
                  icon: Icons.groups_rounded,
                  label: 'Mon Équipe',
                  color: AppTheme.infoBlue,
                  onTap: () => widget.onNavigateTab(4),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showExportSheet(BuildContext context) {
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Exporter un rapport',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                'Téléchargez vos données d\'élevage ou financières (${widget.fermeNom})',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFFFEBEE),
                  child: Icon(Icons.picture_as_pdf_rounded, color: AppTheme.dangerRed),
                ),
                title: const Text('Rapport d\'Élevage (PDF)', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Lots actifs, relevés quotidiens et KPIs'),
                onTap: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Export PDF Élevage sera branché à l\'étape API')),
                  );
                },
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppTheme.surfaceTint,
                  child: Icon(Icons.table_chart_rounded, color: AppTheme.primaryGreen),
                ),
                title: const Text('Rapport Ventes & Finances (Excel)', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('3 onglets : Ventes, Charges et Créances clients'),
                onTap: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Export Excel Ventes sera branché à l\'étape API')),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FinanceHeroCard extends StatelessWidget {
  const _FinanceHeroCard({
    required this.periodLabel,
    required this.data,
    required this.onTapCreances,
  });

  final String periodLabel;
  final _DashboardMockData data;
  final VoidCallback onTapCreances;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F3D1A), AppTheme.primaryGreen, Color(0xFF2E7D32)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryGreen.withValues(alpha: 0.24),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Bénéfice net • $periodLabel',
                style: const TextStyle(color: Colors.white70, fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.trending_up_rounded, color: Color(0xFFB9F6CA), size: 14),
                    const SizedBox(width: 4),
                    Text(
                      data.tendance,
                      style: const TextStyle(
                        color: Color(0xFFB9F6CA),
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            data.marge,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 31,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: _HeroMiniStat(
                    label: 'Total ventes',
                    value: data.ca,
                    icon: Icons.payments_outlined,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: _HeroMiniStat(
                    label: 'Dépenses',
                    value: data.charges,
                    icon: Icons.trending_down_rounded,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: onTapCreances,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.20),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(Icons.account_balance_wallet_outlined, color: Color(0xFFFFE082), size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Impayés clients en cours : ${data.creances}',
                      style: const TextStyle(
                        color: Color(0xFFFFE082),
                        fontSize: 12.8,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Colors.white70, size: 18),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMiniStat extends StatelessWidget {
  const _HeroMiniStat({required this.label, required this.value, required this.icon});

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: Colors.white70, size: 14),
            const SizedBox(width: 5),
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14.5),
        ),
      ],
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.bgTint,
    required this.onTap,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final Color bgTint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accentColor.withValues(alpha: 0.16)),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.07),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.grey.shade700,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: bgTint,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(icon, color: accentColor, size: 19),
                  ),
                ],
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                  color: Colors.grey.shade900,
                  letterSpacing: -0.3,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: accentColor,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LayingCurveCard extends StatelessWidget {
  const _LayingCurveCard({
    required this.selectedLot,
    required this.lots,
    required this.realSpots,
    required this.normSpots,
    required this.onLotChanged,
  });

  final String selectedLot;
  final List<String> lots;
  final List<FlSpot> realSpots;
  final List<FlSpot> normSpots;
  final ValueChanged<String?> onLotChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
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
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceTint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedLot,
                      isDense: true,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryGreen,
                      ),
                      items: [
                        for (final l in lots)
                          DropdownMenuItem(value: l, child: Text(l.split(' ').first)),
                      ],
                      onChanged: onLotChanged,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Row(
              children: [
                _LegendDot(color: AppTheme.primaryGreen, label: 'Ponte réelle (%)'),
                SizedBox(width: 16),
                _LegendDot(color: Color(0xFFF59E0B), label: 'Norme souche (%)'),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 190,
              child: LineChart(
                LineChartData(
                  minX: 20,
                  maxX: 30,
                  minY: 40,
                  maxY: 100,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 15,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: Colors.grey.shade200,
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 2,
                        getTitlesWidget: (val, _) => Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            'S${val.toInt()}',
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                          ),
                        ),
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 15,
                        reservedSize: 36,
                        getTitlesWidget: (val, _) => Text(
                          '${val.toInt()}%',
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                        ),
                      ),
                    ),
                  ),
                  lineBarsData: [
                    // Norme souche (pointillés ambre/or)
                    LineChartBarData(
                      spots: normSpots,
                      isCurved: true,
                      color: const Color(0xFFF59E0B),
                      barWidth: 2.5,
                      dashArray: [6, 4],
                      dotData: const FlDotData(show: false),
                    ),
                    // Courbe réelle (vert forêt + aire dégradée)
                    LineChartBarData(
                      spots: realSpots,
                      isCurved: true,
                      color: AppTheme.primaryGreen,
                      barWidth: 3.2,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppTheme.primaryGreen.withValues(alpha: 0.24),
                            AppTheme.primaryGreen.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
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
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
      ],
    );
  }
}

class _AlertPreviewCard extends StatelessWidget {
  const _AlertPreviewCard({
    required this.title,
    required this.subtitle,
    required this.severityColor,
    required this.icon,
    required this.badgeText,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final Color severityColor;
  final IconData icon;
  final String badgeText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: severityColor.withValues(alpha: 0.35)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: severityColor.withValues(alpha: 0.12),
                child: Icon(icon, color: severityColor, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: severityColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    color: severityColor,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionChip extends StatelessWidget {
  const _QuickActionChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardMockData {
  const _DashboardMockData({
    required this.ca,
    required this.charges,
    required this.marge,
    required this.tendance,
    required this.encaisse,
    required this.creances,
    required this.tauxPonte,
    required this.normePonte,
    required this.effectif,
    required this.lotsActifs,
    required this.stockOeufs,
    required this.stockOeufsSub,
    required this.mortalite,
    required this.mortaliteSub,
  });

  final String ca;
  final String charges;
  final String marge;
  final String tendance;
  final String encaisse;
  final String creances;
  final String tauxPonte;
  final String normePonte;
  final String effectif;
  final String lotsActifs;
  final String stockOeufs;
  final String stockOeufsSub;
  final String mortalite;
  final String mortaliteSub;
}
