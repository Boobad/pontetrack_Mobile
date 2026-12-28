import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../data/repositories/stock_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../../domain/models/sante_stocks_models.dart';
import '../../auth/view_models/auth_view_model.dart';

/// Page 4 du Commercial : Stock d'Œufs & Prix de vente (100 % en Alvéoles de 30 œufs).
/// Lecture seule pour le Commercial : affiche les alvéoles disponibles, un calculateur
/// rapide de prix par alvéole et les entrées/sorties du jour.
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
  bool _isLoading = false;
  bool _hasLoadedOnce = false;
  String? _error;

  int _alveolesDispo = 148; // 148 alvéoles (4 440 œufs)
  int _resteUnites = 0;
  int _prixAlveole = 2500;

  // Calculateur rapide de prix
  int _simAlveoles = 10;

  final List<_EggStockMove> _mouvementsJour = [
    const _EggStockMove(
      titre: 'Vente FAC-2026-0145 (Supermarché Étoile)',
      detail: 'Sortie vente',
      deltaLabel: '-60 alv.',
      heure: '14:20',
      isEntree: false,
    ),
    const _EggStockMove(
      titre: 'Ramassage Poulailler Nord A (Midi)',
      detail: 'Entrée récolte',
      deltaLabel: '+18 alv.',
      heure: '13:12',
      isEntree: true,
    ),
    const _EggStockMove(
      titre: 'Vente FAC-2026-0144 (Boulangerie Le Soleil)',
      detail: 'Sortie vente',
      deltaLabel: '-28 alv.',
      heure: '10:45',
      isEntree: false,
    ),
    const _EggStockMove(
      titre: 'Ramassages du matin (Nord A & Est B)',
      detail: 'Entrée récolte',
      deltaLabel: '+44 alv.',
      heure: '08:42',
      isEntree: true,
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
      final repo = context.read<StockRepository>();
      final results = await Future.wait<dynamic>([
        repo.listStocksOeufs(fermeId),
        repo.listMouvementsOeuf(fermeId, 'COMMERCIALISABLE').catchError((_) => <MouvementOeufModel>[]),
      ]);

      final stocks = results[0] as List<StockOeufModel>;
      final mouvements = results[1] as List<MouvementOeufModel>;

      final comm = stocks.where((s) => s.categorie == 'COMMERCIALISABLE').firstOrNull;

      if (!mounted) return;
      setState(() {
        if (comm != null) {
          _alveolesDispo = comm.equivalentAlveoles30;
          _resteUnites = comm.resteUnites;
          _prixAlveole = comm.prixAlveole30.round();
        } else {
          _alveolesDispo = 0;
          _resteUnites = 0;
        }
        _mouvementsJour
          ..clear()
          ..addAll(
            mouvements.take(15).map((m) {
              final alv = (m.quantiteUnites.abs() / 30).toStringAsFixed(m.quantiteUnites % 30 == 0 ? 0 : 1);
              final sign = m.isEntree ? '+' : '-';
              final labelType = switch (m.type) {
                'ENTREE_RECOLTE' => 'Entrée ramassage',
                'SORTIE_VENTE' => 'Sortie vente',
                'ANNULATION_VENTE' => 'Retour annulation',
                _ => 'Ajustement / casse',
              };
              return _EggStockMove(
                titre: (m.motif != null && m.motif!.isNotEmpty) ? m.motif! : labelType,
                detail: m.auteurNom != null && m.auteurNom!.isNotEmpty
                    ? '$labelType • ${m.auteurNom}'
                    : labelType,
                deltaLabel: '$sign$alv alv.',
                heure: formatInstantShortFr(m.dateMouvement),
                isEntree: m.isEntree,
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
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final simMontant = _simAlveoles * _prixAlveole;
    final stockSuffisant = _simAlveoles <= _alveolesDispo;
    final totalOeufs = _alveolesDispo * 30 + _resteUnites;

    return RefreshIndicator(
      color: AppTheme.primaryGreen,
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
            const SizedBox(height: 12),
          ],
          // 1. Carte Héro Stock d'alvéoles disponibles
          Container(
            padding: const EdgeInsets.all(20),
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
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Alvéoles prêtes à vendre',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Disponible ✓',
                        style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '$_alveolesDispo alvéoles',
                  style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900),
                ),
                Text(
                  'Soit $totalOeufs œufs  •  Valeur ${_formatFcfa(_alveolesDispo * _prixAlveole)}',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppTheme.primaryGreen,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: widget.onGoToVentes,
                    icon: const Icon(Icons.add_shopping_cart_rounded),
                    label: const Text(
                      'Faire une vente maintenant',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // 2. Prix de vente officiel (1 seul tarif clair : l'alvéole)
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceTint,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.grid_view_rounded, color: AppTheme.primaryGreen, size: 26),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Prix d\'une alvéole (30 œufs)',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          'Fixé par le Propriétaire / Chef d\'Élevage',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _formatFcfa(_prixAlveole),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // 3. Calculateur rapide de prix par alvéole
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.calculate_outlined, color: AppTheme.primaryGreen, size: 22),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Calculer un prix rapide',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: (stockSuffisant ? AppTheme.primaryGreen : AppTheme.dangerRed)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          stockSuffisant ? 'Stock OK' : 'Pas assez',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: stockSuffisant ? AppTheme.primaryGreen : AppTheme.dangerRed,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: Text(
                      '$_simAlveoles alvéole(s)',
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _SimBtn(
                          label: '-10',
                          isAdd: false,
                          onTap: () => setState(() => _simAlveoles = (_simAlveoles - 10).clamp(0, 1000)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _SimBtn(
                          label: '-1',
                          isAdd: false,
                          onTap: () => setState(() => _simAlveoles = (_simAlveoles - 1).clamp(0, 1000)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _SimBtn(
                          label: '+1',
                          isAdd: true,
                          onTap: () => setState(() => _simAlveoles = (_simAlveoles + 1).clamp(0, 1000)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _SimBtn(
                          label: '+10',
                          isAdd: true,
                          onTap: () => setState(() => _simAlveoles = (_simAlveoles + 10).clamp(0, 1000)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: stockSuffisant
                          ? AppTheme.surfaceTint
                          : AppTheme.dangerRed.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Prix total (${_simAlveoles * 30} œufs)',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.grey.shade800,
                            ),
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
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          // 4. Entrées et sorties d'aujourd'hui
          const Text(
            'Entrées et sorties d\'aujourd\'hui',
            style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),

          Card(
            margin: EdgeInsets.zero,
            child: _mouvementsJour.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(
                      child: Text(
                        'Aucun mouvement d\'œufs enregistré pour le moment.',
                        style: TextStyle(fontSize: 13, color: Colors.black54),
                      ),
                    ),
                  )
                : Column(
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
                        fontSize: 13,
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

class _SimBtn extends StatelessWidget {
  const _SimBtn({
    required this.label,
    required this.isAdd,
    required this.onTap,
  });

  final String label;
  final bool isAdd;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isAdd ? AppTheme.primaryGreen : AppTheme.surfaceTint,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w900,
            color: isAdd ? Colors.white : AppTheme.primaryGreen,
          ),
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
