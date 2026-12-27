import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';

/// Page 4 du Commercial : Stock d'Œufs Disponible & Grille Tarifaire (lecture seule).
/// Permet au Commercial de vérifier instantanément les disponibilités en cartons/alvéoles/unités,
/// de simuler rapidement un devis pour un client (avec contrôle de stock) et de consulter
/// les tarifs officiels définis par le Propriétaire ou le Chef d'Élevage.
class CommercialStockOeufsTab extends StatefulWidget {
  const CommercialStockOeufsTab({
    super.key,
    required this.onGoToVentes,
  });

  final VoidCallback onGoToVentes;

  @override
  State<CommercialStockOeufsTab> createState() => _CommercialStockOeufsTabState();
}

class _CommercialStockOeufsTabState extends State<CommercialStockOeufsTab> {
  // Stock disponible & tarifs officiels (lecture seule pour le Commercial)
  static const int _stockOeufsDispo = 4440; // 148 alvéoles = 12 cartons + 4 alvéoles
  static const int _stockPetits = 112;
  static const int _stockSales = 48;

  static const int _prixCarton = 29000;
  static const int _prixAlveole = 2500;
  static const int _prixUnite = 100;

  // Simulateur rapide de devis
  int _simCartons = 3;
  int _simAlveoles = 2;
  int _simUnites = 0;

  static const List<_EggStockMove> _mouvementsJour = [
    _EggStockMove(
      titre: 'Vente FAC-2026-0145 (Supermarché Étoile)',
      detail: '5 cartons + 2 alvéoles',
      deltaLabel: '-1 860 œufs',
      heure: '14:20',
      isEntree: false,
    ),
    _EggStockMove(
      titre: 'Récolte BAT-A • Passage Midi',
      detail: '18 alvéoles + 6 œufs commercialisables',
      deltaLabel: '+546 œufs',
      heure: '13:12',
      isEntree: true,
    ),
    _EggStockMove(
      titre: 'Vente FAC-2026-0144 (Boulangerie Le Soleil)',
      detail: '2 cartons + 4 alvéoles',
      deltaLabel: '-840 œufs',
      heure: '10:45',
      isEntree: false,
    ),
    _EggStockMove(
      titre: 'Récolte BAT-A & BAT-B • Passages Matin',
      detail: '44 alvéoles commercialisables',
      deltaLabel: '+1 320 œufs',
      heure: '08:42',
      isEntree: true,
    ),
  ];

  static String _formatFcfa(int amount) {
    final str = amount.abs().toString();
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

  @override
  Widget build(BuildContext context) {
    final cartonsDispo = _stockOeufsDispo ~/ 360;
    final resteAlvApresCartons = (_stockOeufsDispo % 360) ~/ 30;
    final totalAlveoles = _stockOeufsDispo ~/ 30;

    final simOeufs = _simCartons * 360 + _simAlveoles * 30 + _simUnites;
    final simMontant =
        _simCartons * _prixCarton + _simAlveoles * _prixAlveole + _simUnites * _prixUnite;
    final stockSuffisant = simOeufs <= _stockOeufsDispo;

    return RefreshIndicator(
      color: AppTheme.primaryGreen,
      onRefresh: () async {
        await Future<void>.delayed(const Duration(milliseconds: 450));
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Disponibilités d\'œufs actualisées (aperçu UI).'),
            duration: Duration(seconds: 2),
          ),
        );
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          // 1. Carte Héro Disponibilité Stock d'Œufs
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
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Œufs prêts à la vente',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'En stock',
                        style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '$totalAlveoles alvéoles',
                  style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900),
                ),
                Text(
                  'Soit $cartonsDispo cartons complets + $resteAlvApresCartons alvéoles ($_stockOeufsDispo œufs)',
                  style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _HeroMiniTile(label: 'Cartons', value: '$cartonsDispo', sub: '× 360 œufs'),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _HeroMiniTile(label: 'Alvéoles', value: '$totalAlveoles', sub: '× 30 œufs'),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _HeroMiniTile(label: 'Autres', value: '${_stockPetits + _stockSales}', sub: 'petits/sales'),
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
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: widget.onGoToVentes,
                    icon: const Icon(Icons.add_shopping_cart_rounded),
                    label: const Text(
                      'Créer une vente maintenant',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // 2. Simulateur rapide de devis client
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.calculate_outlined, color: AppTheme.primaryGreen, size: 21),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Simulateur rapide de devis',
                          style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: (stockSuffisant ? AppTheme.primaryGreen : AppTheme.dangerRed)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          stockSuffisant ? 'Stock OK' : 'Insuffisant',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: stockSuffisant ? AppTheme.primaryGreen : AppTheme.dangerRed,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _QuickStepper(
                    label: 'Cartons (12 alv.)',
                    value: _simCartons,
                    onChanged: (v) => setState(() => _simCartons = v),
                  ),
                  const SizedBox(height: 8),
                  _QuickStepper(
                    label: 'Alvéoles (30 œufs)',
                    value: _simAlveoles,
                    onChanged: (v) => setState(() => _simAlveoles = v),
                  ),
                  const SizedBox(height: 8),
                  _QuickStepper(
                    label: 'Unités (1 œuf)',
                    value: _simUnites,
                    step: 5,
                    onChanged: (v) => setState(() => _simUnites = v),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: stockSuffisant
                          ? AppTheme.surfaceTint
                          : AppTheme.dangerRed.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Estimation ($simOeufs œufs)',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade700,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                _formatFcfa(simMontant),
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: stockSuffisant ? AppTheme.primaryGreen : AppTheme.dangerRed,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!stockSuffisant)
                          Text(
                            'Max : $_stockOeufsDispo œufs',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.dangerRed,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          // 3. Grille Tarifaire Officielle (lecture seule)
          const Text(
            'Grille tarifaire officielle',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'Tarifs en vigueur configurés par le Propriétaire / Chef d\'Élevage',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 10),

          _TarifTile(
            label: 'Carton (12 alvéoles / 360 œufs)',
            sub: 'Vente en gros',
            price: _formatFcfa(_prixCarton),
            icon: Icons.inventory_2_outlined,
            color: AppTheme.accentAmber,
          ),
          const SizedBox(height: 8),
          _TarifTile(
            label: 'Alvéole (30 œufs)',
            sub: 'Format standard',
            price: _formatFcfa(_prixAlveole),
            icon: Icons.grid_view_rounded,
            color: AppTheme.primaryGreen,
          ),
          const SizedBox(height: 8),
          _TarifTile(
            label: 'Unité (1 œuf)',
            sub: 'Vente au détail',
            price: _formatFcfa(_prixUnite),
            icon: Icons.egg_outlined,
            color: AppTheme.infoBlue,
          ),

          const SizedBox(height: 18),

          // 4. Mouvements d'œufs du jour
          const Text(
            'Mouvements du stock aujourd\'hui',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),

          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < _mouvementsJour.length; i++) ...[
                  ListTile(
                    dense: true,
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor: (_mouvementsJour[i].isEntree
                              ? AppTheme.primaryGreen
                              : AppTheme.infoBlue)
                          .withValues(alpha: 0.12),
                      child: Icon(
                        _mouvementsJour[i].isEntree
                            ? Icons.south_west_rounded
                            : Icons.north_east_rounded,
                        size: 18,
                        color: _mouvementsJour[i].isEntree
                            ? AppTheme.primaryGreen
                            : AppTheme.infoBlue,
                      ),
                    ),
                    title: Text(
                      _mouvementsJour[i].titre,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                    subtitle: Text(
                      '${_mouvementsJour[i].detail} • ${_mouvementsJour[i].heure}',
                      style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                    ),
                    trailing: Text(
                      _mouvementsJour[i].deltaLabel,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                        color: _mouvementsJour[i].isEntree
                            ? AppTheme.primaryGreen
                            : Colors.black87,
                      ),
                    ),
                  ),
                  if (i < _mouvementsJour.length - 1)
                    const Divider(height: 1, indent: 16, endIndent: 16),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMiniTile extends StatelessWidget {
  const _HeroMiniTile({required this.label, required this.value, required this.sub});

  final String label;
  final String value;
  final String sub;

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
            style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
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

class _QuickStepper extends StatelessWidget {
  const _QuickStepper({
    required this.label,
    required this.value,
    required this.onChanged,
    this.step = 1,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;
  final int step;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
        ),
        IconButton.filledTonal(
          visualDensity: VisualDensity.compact,
          onPressed: value >= step ? () => onChanged(value - step) : null,
          icon: const Icon(Icons.remove_rounded, size: 18),
        ),
        SizedBox(
          width: 38,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
          ),
        ),
        IconButton.filled(
          visualDensity: VisualDensity.compact,
          onPressed: () => onChanged(value + step),
          icon: const Icon(Icons.add_rounded, size: 18),
        ),
      ],
    );
  }
}

class _TarifTile extends StatelessWidget {
  const _TarifTile({
    required this.label,
    required this.sub,
    required this.price,
    required this.icon,
    required this.color,
  });

  final String label;
  final String sub;
  final String price;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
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
              child: Icon(icon, color: color, size: 21),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                  Text(sub, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              price,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _EggStockMove {
  const _EggStockMove({
    required this.titre,
    required this.detail,
    required this.deltaLabel,
    required this.heure,
    required this.isEntree,
  });

  final String titre;
  final String detail;
  final String deltaLabel;
  final String heure;
  final bool isEntree;
}
