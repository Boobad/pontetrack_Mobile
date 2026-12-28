import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/models/dashboard_equipe_models.dart';

/// Carte interactive et dynamique "Courbe de ponte vs Norme" partagée entre
/// le Tableau de bord Propriétaire et le Tableau de bord Chef d'Élevage.
/// - Garde toujours le sélecteur de lot visible (même si un lot est en démarrage).
/// - Permet de basculer entre la vue **Par jour** (idéale dès les premiers ramassages)
///   et la vue **Par semaine**.
/// - Affiche des infobulles tactiles et un résumé chiffré en temps réel.
class LayingCurveCard extends StatefulWidget {
  const LayingCurveCard({
    super.key,
    required this.selectedLot,
    required this.lots,
    required this.weeklyPoints,
    required this.dailyPoints,
    required this.onLotChanged,
    this.isLoading = false,
    this.periodIndex = 2,
  });

  final String selectedLot;
  final List<String> lots;
  final List<PointCourbeSemaineModel> weeklyPoints;
  final List<PointCourbeJourModel> dailyPoints;
  final ValueChanged<String?> onLotChanged;
  final bool isLoading;
  final int periodIndex; // 0: Aujourd'hui, 1: 7 jours, 2: Ce mois

  @override
  State<LayingCurveCard> createState() => _LayingCurveCardState();
}

class _LayingCurveCardState extends State<LayingCurveCard> {
  bool? _userChoseDaily;

  bool get _isDailyMode {
    if (_userChoseDaily != null) return _userChoseDaily!;
    // Par défaut : vue journalière si moins de 2 semaines de données (sinon la courbe serait un point fixe)
    if (widget.weeklyPoints.length < 2 && widget.dailyPoints.isNotEmpty) {
      return true;
    }
    if (widget.periodIndex <= 1 && widget.dailyPoints.isNotEmpty) {
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final safeLot = widget.lots.contains(widget.selectedLot)
        ? widget.selectedLot
        : (widget.lots.isNotEmpty ? widget.lots.first : null);

    final useDaily = _isDailyMode;

    // Filtrage selon la période sélectionnée en vue journalière
    final filteredDaily = switch (widget.periodIndex) {
      0 => widget.dailyPoints.length > 7
          ? widget.dailyPoints.sublist(widget.dailyPoints.length - 7)
          : widget.dailyPoints,
      1 => widget.dailyPoints.length > 7
          ? widget.dailyPoints.sublist(widget.dailyPoints.length - 7)
          : widget.dailyPoints,
      _ => widget.dailyPoints,
    };

    final labels = <String>[];
    final realSpots = <FlSpot>[];
    final normSpots = <FlSpot>[];

    if (useDaily) {
      for (var i = 0; i < filteredDaily.length; i++) {
        final p = filteredDaily[i];
        labels.add(p.shortDateLabel);
        realSpots.add(FlSpot(i.toDouble(), p.tauxPonteReelPct.clamp(0, 100)));
        normSpots.add(FlSpot(i.toDouble(), p.tauxPonteNormePct.clamp(0, 100)));
      }
    } else {
      for (var i = 0; i < widget.weeklyPoints.length; i++) {
        final p = widget.weeklyPoints[i];
        labels.add('S${p.semaineAge}');
        realSpots.add(FlSpot(i.toDouble(), p.tauxPonteReelPct.clamp(0, 100)));
        normSpots.add(FlSpot(i.toDouble(), p.tauxPonteNormePct.clamp(0, 100)));
      }
    }

    final hasData = realSpots.isNotEmpty;
    final lastReal = hasData ? realSpots.last.y : 0.0;
    final lastNorm = normSpots.isNotEmpty ? normSpots.last.y : 0.0;
    final ecart = lastReal - lastNorm;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête + Sélecteur de lot toujours visible
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Courbe de ponte vs Norme',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
                if (safeLot != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceTint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: safeLot,
                        isDense: true,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryGreen,
                        ),
                        items: [
                          for (final l in widget.lots)
                            DropdownMenuItem(
                              value: l,
                              child: Text(l.split(' ').first),
                            ),
                        ],
                        onChanged: widget.onLotChanged,
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 8),

            // Légende + Sélecteur Jour / Semaine
            Row(
              children: [
                const Expanded(
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      _ChartLegendDot(color: AppTheme.primaryGreen, label: 'Ponte réelle'),
                      _ChartLegendDot(color: Color(0xFFF59E0B), label: 'Norme'),
                    ],
                  ),
                ),
                if (widget.dailyPoints.isNotEmpty || widget.weeklyPoints.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F0),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _ModeChip(
                          label: 'Jour',
                          selected: useDaily,
                          onTap: () => setState(() => _userChoseDaily = true),
                        ),
                        _ModeChip(
                          label: 'Sem.',
                          selected: !useDaily,
                          onTap: () => setState(() => _userChoseDaily = false),
                        ),
                      ],
                    ),
                  ),
              ],
            ),

            // Résumé chiffré du dernier relevé du lot sélectionné
            if (hasData) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _StatPill(
                      label: 'Réel (${labels.last})',
                      value: '${lastReal.toStringAsFixed(1)} %',
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatPill(
                      label: 'Norme',
                      value: '${lastNorm.toStringAsFixed(1)} %',
                      color: AppTheme.accentAmber,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatPill(
                      label: 'Écart',
                      value: '${ecart >= 0 ? "+" : ""}${ecart.toStringAsFixed(1)} pt',
                      color: ecart >= 0 ? AppTheme.primaryGreen : AppTheme.dangerRed,
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 14),

            if (widget.isLoading)
              const SizedBox(
                height: 190,
                child: Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
              )
            else if (!hasData)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 22),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7FAF7),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Icon(Icons.show_chart_rounded, color: Colors.grey.shade400, size: 34),
                    const SizedBox(height: 8),
                    Text(
                      'Aucun ramassage enregistré pour ce lot.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.grey.shade800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      widget.lots.length > 1
                          ? 'Sélectionnez un autre lot ci-dessus ou enregistrez un ramassage d\'œufs.'
                          : 'La courbe s\'animera automatiquement dès votre premier ramassage.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              )
            else ...[
              SizedBox(
                height: 195,
                child: Builder(
                  builder: (_) {
                    final singlePoint = realSpots.length == 1;
                    final minX = singlePoint ? -0.5 : 0.0;
                    final maxX = singlePoint ? 0.5 : (realSpots.length - 1).toDouble();
                    final xStep = realSpots.length <= 6
                        ? 1.0
                        : (realSpots.length / 5).ceilToDouble();

                    return LineChart(
                      LineChartData(
                        minX: minX,
                        maxX: maxX,
                        minY: 0,
                        maxY: 100,
                        lineTouchData: LineTouchData(
                          enabled: true,
                          touchTooltipData: LineTouchTooltipData(
                            getTooltipItems: (touchedSpots) {
                              return touchedSpots.map((spot) {
                                final idx = spot.x.round();
                                final lbl = (idx >= 0 && idx < labels.length)
                                    ? labels[idx]
                                    : '';
                                final isNorm = spot.barIndex == 0;
                                return LineTooltipItem(
                                  '${isNorm ? "Norme" : "Réel"}${lbl.isNotEmpty ? " ($lbl)" : ""} : ${spot.y.toStringAsFixed(1)}%',
                                  TextStyle(
                                    color: isNorm ? const Color(0xFFFFD54F) : Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                );
                              }).toList();
                            },
                          ),
                        ),
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          horizontalInterval: 20,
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
                              interval: singlePoint ? 1 : xStep,
                              getTitlesWidget: (val, _) {
                                if (val != val.roundToDouble()) {
                                  return const SizedBox.shrink();
                                }
                                final idx = val.toInt();
                                if (idx < 0 || idx >= labels.length) {
                                  return const SizedBox.shrink();
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    labels[idx],
                                    style: TextStyle(fontSize: 10.5, color: Colors.grey.shade600),
                                  ),
                                );
                              },
                            ),
                          ),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              interval: 20,
                              reservedSize: 36,
                              getTitlesWidget: (val, _) => Text(
                                '${val.toInt()}%',
                                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                              ),
                            ),
                          ),
                        ),
                        lineBarsData: [
                          // Norme (pointillés ambre/or)
                          LineChartBarData(
                            spots: normSpots,
                            isCurved: normSpots.length > 2,
                            color: const Color(0xFFF59E0B),
                            barWidth: 2.5,
                            dashArray: [6, 4],
                            dotData: FlDotData(
                              show: singlePoint,
                              getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                                radius: 5,
                                color: const Color(0xFFF59E0B),
                                strokeWidth: 2,
                                strokeColor: Colors.white,
                              ),
                            ),
                          ),
                          // Ponte réelle (vert forêt + aire dégradée)
                          LineChartBarData(
                            spots: realSpots,
                            isCurved: realSpots.length > 2,
                            color: AppTheme.primaryGreen,
                            barWidth: 3.2,
                            dotData: FlDotData(
                              show: true,
                              getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                                radius: singlePoint ? 6 : 4,
                                color: AppTheme.primaryGreen,
                                strokeWidth: 2,
                                strokeColor: Colors.white,
                              ),
                            ),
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
                      duration: const Duration(milliseconds: 350),
                    );
                  },
                ),
              ),
              if (realSpots.length == 1) ...[
                const SizedBox(height: 8),
                Text(
                  '1 seul ${useDaily ? "jour" : "semaine"} enregistré(e) pour le moment — la ligne se tracera automatiquement dès le prochain jour de ramassage.',
                  style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primaryGreen : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : Colors.grey.shade700,
          ),
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10.5, color: Colors.grey.shade700, fontWeight: FontWeight.w600),
          ),
          Text(
            value,
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: color),
          ),
        ],
      ),
    );
  }
}

class _ChartLegendDot extends StatelessWidget {
  const _ChartLegendDot({required this.color, required this.label});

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
        const SizedBox(width: 5),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
      ],
    );
  }
}
