import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/success_popup.dart';

/// Page 3 du Propriétaire : Stocks d'Œufs & Tarifs, Stocks d'Aliments, Prophylaxie & Alertes.
/// Version UI-First interactive avec données de démonstration réalistes.
class OwnerStocksTab extends StatefulWidget {
  const OwnerStocksTab({super.key});

  @override
  State<OwnerStocksTab> createState() => _OwnerStocksTabState();
}

class _OwnerStocksTabState extends State<OwnerStocksTab> {
  int _subTabIndex = 0; // 0: Œufs & Tarifs, 1: Aliments, 2: Santé & Alertes

  final List<_MockStockOeuf> _stocksOeufs = [
    _MockStockOeuf(
      categorie: 'COMMERCIALISABLE',
      label: 'Œufs commercialisables',
      unites: 4452,
      prixUnite: 100,
      prixAlveole: 2500,
      prixCarton: 29000,
      color: AppTheme.primaryGreen,
    ),
    _MockStockOeuf(
      categorie: 'PETIT_HORS_CALIBRE',
      label: 'Petits / Hors calibre',
      unites: 390,
      prixUnite: 75,
      prixAlveole: 1900,
      prixCarton: 22000,
      color: AppTheme.infoBlue,
    ),
    _MockStockOeuf(
      categorie: 'SALE',
      label: 'Œufs sales',
      unites: 120,
      prixUnite: 70,
      prixAlveole: 1800,
      prixCarton: 20000,
      color: AppTheme.accentAmber,
    ),
    _MockStockOeuf(
      categorie: 'FELE_CASSE',
      label: 'Fêlés / Cassés',
      unites: 48,
      prixUnite: 50,
      prixAlveole: 1200,
      prixCarton: 0,
      color: AppTheme.dangerRed,
    ),
  ];

  final List<_MockStockAliment> _stocksAliments = [
    _MockStockAliment(
      typeAliment: 'Pondeuse Phase 1',
      quantiteKg: 240,
      seuilCritiqueKg: 300,
      prixUnitaireKg: 360,
    ),
    _MockStockAliment(
      typeAliment: 'Pondeuse Phase 2',
      quantiteKg: 1150,
      seuilCritiqueKg: 400,
      prixUnitaireKg: 345,
    ),
    _MockStockAliment(
      typeAliment: 'Aliment Démarrage',
      quantiteKg: 420,
      seuilCritiqueKg: 150,
      prixUnitaireKg: 390,
    ),
  ];

  final List<_MockAlerte> _alertes = [
    _MockAlerte(
      titre: 'Stock critique : Pondeuse Phase 1',
      message: 'Il reste 240 kg (seuil critique : 300 kg). Pensez à réapprovisionner.',
      badge: 'STOCK',
      color: AppTheme.dangerRed,
      icon: Icons.warning_amber_rounded,
      lue: false,
    ),
    _MockAlerte(
      titre: 'Rappel J-2 : Vaccin Newcastle (La Sota)',
      message: 'Intervention prévue le 25/12/2026 sur LOT-2026-01 (Dr Koné).',
      badge: 'J-2',
      color: AppTheme.accentAmber,
      icon: Icons.vaccines_rounded,
      lue: false,
    ),
  ];

  final List<_MockProphylaxie> _interventions = [
    _MockProphylaxie(
      lotCode: 'LOT-2026-01',
      type: 'VACCIN',
      produit: 'Vaccin Newcastle (La Sota)',
      dosage: '1 dose / sujet (eau de boisson)',
      datePrevue: '25/12/2026',
      intervenant: 'Dr Koné',
      cout: 35000,
      statut: 'RAPPEL_J2_ENVOYE',
    ),
    _MockProphylaxie(
      lotCode: 'LOT-2026-02',
      type: 'ANTI_STRESS',
      produit: 'Complexe Vitamines AD3E + C',
      dosage: '1 ml / litre pendant 3 jours',
      datePrevue: '28/12/2026',
      intervenant: 'Moussa Traoré',
      cout: 18500,
      statut: 'PLANIFIE',
    ),
    _MockProphylaxie(
      lotCode: 'LOT-2026-01',
      type: 'VERMIFUGE',
      produit: 'Lévamisole 20%',
      dosage: '0,5 g / litre',
      datePrevue: '12/12/2026',
      intervenant: 'Dr Koné',
      cout: 24000,
      statut: 'EXECUTE',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final nonLues = _alertes.where((a) => !a.lue).length;

    return Stack(
      children: [
        Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: SegmentedButton<int>(
                segments: [
                  const ButtonSegment(
                    value: 0,
                    label: Text('Œufs'),
                    icon: Icon(Icons.egg_alt_rounded, size: 18),
                  ),
                  const ButtonSegment(
                    value: 1,
                    label: Text('Aliments'),
                    icon: Icon(Icons.grain_rounded, size: 18),
                  ),
                  ButtonSegment(
                    value: 2,
                    label: Text(nonLues > 0 ? 'Vaccins ($nonLues)' : 'Vaccins'),
                    icon: const Icon(Icons.vaccines_rounded, size: 18),
                  ),
                ],
                selected: {_subTabIndex},
                onSelectionChanged: (s) => setState(() => _subTabIndex = s.first),
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.resolveWith((states) {
                    return states.contains(WidgetState.selected)
                        ? AppTheme.surfaceTint
                        : Colors.white;
                  }),
                  foregroundColor: WidgetStateProperty.resolveWith((states) {
                    return states.contains(WidgetState.selected)
                        ? AppTheme.primaryGreen
                        : Colors.grey.shade700;
                  }),
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: switch (_subTabIndex) {
                0 => _buildOeufsView(),
                1 => _buildAlimentsView(),
                _ => _buildSanteView(),
              },
            ),
          ],
        ),
        if (_subTabIndex == 1 || _subTabIndex == 2)
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton.extended(
              backgroundColor: AppTheme.primaryGreen,
              foregroundColor: Colors.white,
              onPressed: _subTabIndex == 1 ? _openCreateAlimentSheet : _openPlanifierSoinSheet,
              icon: const Icon(Icons.add_rounded),
              label: Text(
                _subTabIndex == 1 ? 'Nouvel aliment' : 'Planifier soin',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
      ],
    );
  }

  // ===========================================================================
  // SOUS-ONGLET 1 : STOCKS D'OEUFS & CONFIGURATION DES PRIX
  // ===========================================================================
  Widget _buildOeufsView() {
    final comm = _stocksOeufs.first;
    final alv = comm.unites ~/ 30;
    final reste = comm.unites % 30;
    final valeurEstimee = alv * comm.prixAlveole;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        // Carte résumé Stock Commercialisable
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFE65100), Color(0xFFF57C00)],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFE65100).withValues(alpha: 0.25),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.egg_alt_rounded, color: Colors.white, size: 22),
                  SizedBox(width: 8),
                  Text(
                    'Stock commercialisable disponible',
                    style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '$alv alvéoles${reste > 0 ? " + $reste u." : ""}',
                style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                '${comm.unites} œufs • Valeur ≈ ${_formatFcfa(valeurEstimee)}',
                style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        const Text(
          'Stock d\'œufs & Prix de l\'alvéole',
          style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),

        for (final s in _stocksOeufs) _buildStockOeufCard(s),
      ],
    );
  }

  Widget _buildStockOeufCard(_MockStockOeuf s) {
    final alv = s.unites ~/ 30;
    final reste = s.unites % 30;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: s.color.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.egg_rounded, color: s.color, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                      const SizedBox(height: 2),
                      Text(
                        '$alv alvéole(s)${reste > 0 ? " + $reste œuf(s)" : ""} (${s.unites} œufs)',
                        style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Prix d\'une alvéole (30 œufs)',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  _PriceChip(label: 'Alvéole', value: '${s.prixAlveole} FCFA'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: () => _openPrixSheet(s),
                    icon: const Icon(Icons.sell_outlined, size: 17),
                    label: const Text('Tarifs', style: TextStyle(fontSize: 13)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 42),
                      foregroundColor: AppTheme.accentAmber,
                      side: const BorderSide(color: AppTheme.accentAmber, width: 1.3),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: () => _openAjusterCasseSheet(s),
                    icon: const Icon(Icons.tune_rounded, size: 17),
                    label: const Text('Ajuster / Casse', style: TextStyle(fontSize: 13)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // SOUS-ONGLET 2 : STOCKS D'ALIMENTS
  // ===========================================================================
  Widget _buildAlimentsView() {
    final totalKg = _stocksAliments.fold<double>(0, (acc, a) => acc + a.quantiteKg);
    final critiques = _stocksAliments.where((a) => a.estCritique).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
      children: [
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: critiques > 0 ? const Color(0xFFFFEBEE) : AppTheme.surfaceTint,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: (critiques > 0 ? AppTheme.dangerRed : AppTheme.primaryGreen).withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            children: [
              Icon(
                critiques > 0 ? Icons.warning_amber_rounded : Icons.inventory_rounded,
                color: critiques > 0 ? AppTheme.dangerRed : AppTheme.primaryGreen,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total aliments : ${totalKg.toStringAsFixed(0)} kg',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: critiques > 0 ? AppTheme.dangerRed : AppTheme.primaryGreen,
                      ),
                    ),
                    Text(
                      critiques > 0
                          ? '$critiques aliment(s) sous le seuil critique !'
                          : 'Tous les stocks d\'aliments sont confortables.',
                      style: TextStyle(fontSize: 12.5, color: Colors.grey.shade800),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        for (final alim in _stocksAliments) _buildAlimentCard(alim),
      ],
    );
  }

  Widget _buildAlimentCard(_MockStockAliment a) {
    final isCrit = a.estCritique;
    final color = isCrit ? AppTheme.dangerRed : AppTheme.primaryGreen;
    final maxBar = (a.seuilCritiqueKg * 3).clamp(1.0, 999999.0);
    final progress = (a.quantiteKg / maxBar).clamp(0.0, 1.0);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isCrit ? AppTheme.dangerRed.withValues(alpha: 0.45) : Colors.grey.shade200,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a.typeAliment, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(
                        'Prix moyen : ${a.prixUnitaireKg} FCFA/kg • Seuil : ${a.seuilCritiqueKg.toStringAsFixed(0)} kg',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    isCrit ? 'CRITIQUE' : 'OK',
                    style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 11),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${a.quantiteKg.toStringAsFixed(1)} kg disponibles',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: color),
                ),
                Text(
                  '≈ ${(a.quantiteKg / 50).toStringAsFixed(1)} sacs (50 kg)',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 7,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.primaryGreen,
                      minimumSize: const Size(0, 42),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => _openEntreeAlimentSheet(a),
                    icon: const Icon(Icons.add_shopping_cart_rounded, size: 17),
                    label: const Text('Entrée / Achat', style: TextStyle(fontSize: 13)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: () => _openAjusterAlimentSheet(a),
                    icon: const Icon(Icons.tune_rounded, size: 17),
                    label: const Text('Ajuster', style: TextStyle(fontSize: 13)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // SOUS-ONGLET 3 : SANTE, PROPHYLAXIE & ALERTES
  // ===========================================================================
  Widget _buildSanteView() {
    final nonLues = _alertes.where((a) => !a.lue).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
      children: [
        // Alertes
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Alertes (${nonLues.length} non lue${nonLues.length > 1 ? "s" : ""})',
              style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
            ),
            if (nonLues.isNotEmpty)
              TextButton(
                onPressed: () {
                  setState(() {
                    for (final a in _alertes) {
                      a.lue = true;
                    }
                  });
                },
                child: const Text('Tout marquer lu'),
              ),
          ],
        ),
        if (_alertes.isEmpty)
          const Text('Aucune alerte.')
        else
          for (final al in _alertes)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              color: al.lue ? Colors.grey.shade50 : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: al.lue ? Colors.grey.shade200 : al.color.withValues(alpha: 0.4),
                ),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: al.color.withValues(alpha: al.lue ? 0.08 : 0.14),
                  child: Icon(al.icon, color: al.lue ? Colors.grey : al.color, size: 20),
                ),
                title: Text(
                  al.titre,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: al.lue ? Colors.grey.shade600 : Colors.black87,
                  ),
                ),
                subtitle: Text(al.message, style: const TextStyle(fontSize: 12)),
                trailing: al.lue
                    ? const Icon(Icons.done_all_rounded, size: 18, color: Colors.grey)
                    : IconButton(
                        tooltip: 'Marquer lu',
                        icon: const Icon(Icons.check_circle_outline_rounded, color: AppTheme.primaryGreen),
                        onPressed: () => setState(() => al.lue = true),
                      ),
              ),
            ),
        const SizedBox(height: 16),

        const Text(
          'Calendrier des Vaccins & Soins',
          style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),

        for (final p in _interventions) _buildProphylaxieCard(p),
      ],
    );
  }

  Widget _buildProphylaxieCard(_MockProphylaxie p) {
    final isDone = p.statut == 'EXECUTE';
    final isCancelled = p.statut == 'ANNULE';
    final color = switch (p.statut) {
      'EXECUTE' => AppTheme.primaryGreen,
      'RAPPEL_J2_ENVOYE' || 'RAPPEL_JJ_ENVOYE' => AppTheme.accentAmber,
      'ANNULE' => Colors.grey,
      _ => AppTheme.infoBlue,
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.produit, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                      const SizedBox(height: 2),
                      Text(
                        '${p.type} • ${p.lotCode} • Prévu : ${p.datePrevue}',
                        style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    p.statut.replaceAll('_', ' '),
                    style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 10.5),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Dosage : ${p.dosage} • Intervenant : ${p.intervenant} • Coût : ${_formatFcfa(p.cout)}',
              style: TextStyle(fontSize: 12.5, color: Colors.grey.shade800),
            ),
            if (!isDone && !isCancelled) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primaryGreen,
                        minimumSize: const Size(0, 40),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => _openExecuterSoinSheet(p),
                      icon: const Icon(Icons.check_rounded, size: 17),
                      label: const Text('Exécuter', style: TextStyle(fontSize: 13)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      foregroundColor: AppTheme.dangerRed,
                      side: const BorderSide(color: AppTheme.dangerRed),
                    ),
                    onPressed: () => setState(() => p.statut = 'ANNULE'),
                    child: const Text('Annuler', style: TextStyle(fontSize: 13)),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // MODALES INTERACTIVES (TARIFS, CASSE, ACHAT ALIMENT, PROPHYLAXIE)
  // ===========================================================================
  void _openPrixSheet(_MockStockOeuf s) {
    final aCtrl = TextEditingController(text: '${s.prixAlveole}');

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.viewInsetsOf(ctx).bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Prix de l\'alvéole • ${s.label}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            TextField(
              controller: aCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Prix par alvéole de 30 œufs (FCFA)'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  s.prixAlveole = int.tryParse(aCtrl.text) ?? s.prixAlveole;
                });
                Navigator.pop(ctx);
                showSuccessPopup(
                  context,
                  title: 'Prix mis à jour !',
                  subtitle: s.label,
                  highlight: '${s.prixAlveole} FCFA / alvéole',
                  icon: Icons.price_check_rounded,
                );
              },
              child: const Text('Enregistrer le prix'),
            ),
          ],
        ),
      ),
    );
  }

  void _openAjusterCasseSheet(_MockStockOeuf s) {
    final varCtrl = TextEditingController(text: '-10');
    final motifCtrl = TextEditingController(text: 'Casse pendant le chargement');

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.viewInsetsOf(ctx).bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Ajuster stock • ${s.label}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            TextField(
              controller: varCtrl,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              decoration: const InputDecoration(labelText: 'Variation en unités (ex: -10 ou +30)'),
            ),
            const SizedBox(height: 12),
            TextField(controller: motifCtrl, decoration: const InputDecoration(labelText: 'Motif (obligatoire pour audit)')),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () {
                final delta = int.tryParse(varCtrl.text) ?? 0;
                setState(() => s.unites = (s.unites + delta).clamp(0, 9999999));
                Navigator.pop(ctx);
                showSuccessPopup(
                  context,
                  title: 'Stock ajusté !',
                  subtitle: s.label,
                  highlight: '${delta >= 0 ? "+" : ""}$delta œuf(s)',
                  details: motifCtrl.text.trim(),
                  icon: Icons.tune_rounded,
                  color: delta < 0 ? AppTheme.accentAmber : AppTheme.primaryGreen,
                );
              },
              child: const Text('Valider l\'ajustement'),
            ),
          ],
        ),
      ),
    );
  }

  void _openEntreeAlimentSheet(_MockStockAliment a) {
    final kgCtrl = TextEditingController(text: '500');
    final prixCtrl = TextEditingController(text: '${a.prixUnitaireKg}');
    bool enregistrerCharge = true;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.viewInsetsOf(ctx).bottom + 20),
        child: StatefulBuilder(
          builder: (ctx, setModalState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Entrée / Achat • ${a.typeAliment}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              TextField(controller: kgCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Quantité achetée (kg)')),
              const SizedBox(height: 12),
              TextField(controller: prixCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Prix unitaire (FCFA/kg)')),
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: enregistrerCharge,
                activeColor: AppTheme.primaryGreen,
                onChanged: (v) => setModalState(() => enregistrerCharge = v ?? true),
                title: const Text('Enregistrer en charge d\'exploitation', style: TextStyle(fontSize: 13.5)),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () {
                  final kg = double.tryParse(kgCtrl.text) ?? 0;
                  setState(() {
                    a.quantiteKg += kg;
                    a.prixUnitaireKg = int.tryParse(prixCtrl.text) ?? a.prixUnitaireKg;
                  });
                  Navigator.pop(ctx);
                  showSuccessPopup(
                    context,
                    title: 'Achat d\'aliment ajouté !',
                    subtitle: a.typeAliment,
                    highlight: '+ ${kg.toStringAsFixed(0)} kg (${(kg / 50).toStringAsFixed(1)} sacs)',
                    details: enregistrerCharge ? 'Dépense enregistrée automatiquement.' : null,
                    icon: Icons.add_box_rounded,
                  );
                },
                child: const Text('Ajouter au stock'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openAjusterAlimentSheet(_MockStockAliment a) {
    final varCtrl = TextEditingController(text: '-25');
    final motifCtrl = TextEditingController(text: 'Sacs abîmés par humidité');

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.viewInsetsOf(ctx).bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Ajuster • ${a.typeAliment}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            TextField(
              controller: varCtrl,
              keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
              decoration: const InputDecoration(labelText: 'Variation (kg)'),
            ),
            const SizedBox(height: 12),
            TextField(controller: motifCtrl, decoration: const InputDecoration(labelText: 'Motif (audit obligatoire)')),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () {
                final delta = double.tryParse(varCtrl.text) ?? 0;
                setState(() => a.quantiteKg = (a.quantiteKg + delta).clamp(0, 999999));
                Navigator.pop(ctx);
                showSuccessPopup(
                  context,
                  title: 'Stock corrigé !',
                  subtitle: a.typeAliment,
                  highlight: '${delta >= 0 ? "+" : ""}${delta.toStringAsFixed(0)} kg',
                  details: motifCtrl.text.trim(),
                  icon: Icons.tune_rounded,
                  color: delta < 0 ? AppTheme.accentAmber : AppTheme.primaryGreen,
                );
              },
              child: const Text('Enregistrer l\'ajustement'),
            ),
          ],
        ),
      ),
    );
  }

  void _openCreateAlimentSheet() {
    final nomCtrl = TextEditingController(text: 'Concentré Ponte');
    final qteCtrl = TextEditingController(text: '500');
    final seuilCtrl = TextEditingController(text: '150');
    final prixCtrl = TextEditingController(text: '410');

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.viewInsetsOf(ctx).bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Nouveau type d\'aliment', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            TextField(controller: nomCtrl, decoration: const InputDecoration(labelText: 'Type d\'aliment')),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: TextField(controller: qteCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Stock init. (kg)'))),
                const SizedBox(width: 12),
                Expanded(child: TextField(controller: seuilCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Seuil crit. (kg)'))),
              ],
            ),
            const SizedBox(height: 12),
            TextField(controller: prixCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Prix unitaire (FCFA/kg)')),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _stocksAliments.add(
                    _MockStockAliment(
                      typeAliment: nomCtrl.text.trim(),
                      quantiteKg: double.tryParse(qteCtrl.text) ?? 0,
                      seuilCritiqueKg: double.tryParse(seuilCtrl.text) ?? 100,
                      prixUnitaireKg: int.tryParse(prixCtrl.text) ?? 350,
                    ),
                  );
                });
                  Navigator.pop(ctx);
                  showSuccessPopup(
                    context,
                    title: 'Stock créé !',
                    subtitle: nomCtrl.text.trim(),
                    highlight: '${qteCtrl.text} kg ajoutés',
                    icon: Icons.grain_rounded,
                  );
              },
              child: const Text('Créer le stock'),
            ),
          ],
        ),
      ),
    );
  }

  void _openPlanifierSoinSheet() {
    final prodCtrl = TextEditingController(text: 'Rappel Gumboro');
    final dosCtrl = TextEditingController(text: '1 dose / sujet');
    final coutCtrl = TextEditingController(text: '30000');
    String type = 'VACCIN';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.viewInsetsOf(ctx).bottom + 20),
        child: StatefulBuilder(
          builder: (ctx, setModalState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Planifier une prophylaxie', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: type,
                decoration: const InputDecoration(labelText: 'Type'),
                items: const [
                  DropdownMenuItem(value: 'VACCIN', child: Text('Vaccin')),
                  DropdownMenuItem(value: 'VERMIFUGE', child: Text('Vermifuge')),
                  DropdownMenuItem(value: 'ANTI_STRESS', child: Text('Anti-stress')),
                  DropdownMenuItem(value: 'TRAITEMENT', child: Text('Traitement')),
                ],
                onChanged: (v) => setModalState(() => type = v ?? type),
              ),
              const SizedBox(height: 12),
              TextField(controller: prodCtrl, decoration: const InputDecoration(labelText: 'Produit')),
              const SizedBox(height: 12),
              TextField(controller: dosCtrl, decoration: const InputDecoration(labelText: 'Dosage')),
              const SizedBox(height: 12),
              TextField(controller: coutCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Coût estimé (FCFA)')),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _interventions.insert(
                      0,
                      _MockProphylaxie(
                        lotCode: 'LOT-2026-01',
                        type: type,
                        produit: prodCtrl.text.trim(),
                        dosage: dosCtrl.text.trim(),
                        datePrevue: '30/12/2026',
                        intervenant: 'Dr Koné',
                        cout: int.tryParse(coutCtrl.text) ?? 0,
                        statut: 'PLANIFIE',
                      ),
                    );
                  });
                  Navigator.pop(ctx);
                  showSuccessPopup(
                    context,
                    title: 'Soin programmé !',
                    subtitle: '${prodCtrl.text.trim()} • LOT-2026-01',
                    highlight: 'Prévu le 30/12/2026',
                    icon: Icons.vaccines_rounded,
                    color: AppTheme.infoBlue,
                  );
                },
                child: const Text('Planifier l\'intervention'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openExecuterSoinSheet(_MockProphylaxie p) {
    final coutCtrl = TextEditingController(text: '${p.cout}');
    final intCtrl = TextEditingController(text: p.intervenant);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.viewInsetsOf(ctx).bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Exécuter • ${p.produit}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            TextField(controller: intCtrl, decoration: const InputDecoration(labelText: 'Intervenant')),
            const SizedBox(height: 12),
            TextField(controller: coutCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Coût réel (FCFA)')),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  p.intervenant = intCtrl.text.trim();
                  p.cout = int.tryParse(coutCtrl.text) ?? p.cout;
                  p.statut = 'EXECUTE';
                });
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Intervention exécutée et coût imputé en soins vétérinaires.')),
                );
              },
              child: const Text('Confirmer l\'exécution'),
            ),
          ],
        ),
      ),
    );
  }

  String _formatFcfa(int amount) {
    final str = amount.toString();
    final buf = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buf.write(' ');
      buf.write(str[i]);
    }
    return '${buf.toString()} FCFA';
  }
}

class _PriceChip extends StatelessWidget {
  const _PriceChip({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
      ],
    );
  }
}

class _MockStockOeuf {
  _MockStockOeuf({
    required this.categorie,
    required this.label,
    required this.unites,
    required this.prixUnite,
    required this.prixAlveole,
    required this.prixCarton,
    required this.color,
  });

  final String categorie;
  final String label;
  int unites;
  int prixUnite;
  int prixAlveole;
  int prixCarton;
  final Color color;
}

class _MockStockAliment {
  _MockStockAliment({
    required this.typeAliment,
    required this.quantiteKg,
    required this.seuilCritiqueKg,
    required this.prixUnitaireKg,
  });

  final String typeAliment;
  double quantiteKg;
  final double seuilCritiqueKg;
  int prixUnitaireKg;

  bool get estCritique => quantiteKg <= seuilCritiqueKg;
}

class _MockAlerte {
  _MockAlerte({
    required this.titre,
    required this.message,
    required this.badge,
    required this.color,
    required this.icon,
    required this.lue,
  });

  final String titre;
  final String message;
  final String badge;
  final Color color;
  final IconData icon;
  bool lue;
}

class _MockProphylaxie {
  _MockProphylaxie({
    required this.lotCode,
    required this.type,
    required this.produit,
    required this.dosage,
    required this.datePrevue,
    required this.intervenant,
    required this.cout,
    required this.statut,
  });

  final String lotCode;
  final String type;
  final String produit;
  final String dosage;
  final String datePrevue;
  String intervenant;
  int cout;
  String statut;
}
