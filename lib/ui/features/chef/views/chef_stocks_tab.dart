import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';

/// Page 5 du Chef d'Élevage : Stocks Aliments, Stocks d'Œufs & Configuration des Tarifs.
/// Conformément aux règles métier, le Chef d'Élevage gère les stocks d'aliments,
/// déclare les casses de stockage et configure les tarifs officiels des œufs
/// (Unité / Alvéole / Carton) utilisés ensuite par le Commercial.
class ChefStocksTab extends StatefulWidget {
  const ChefStocksTab({super.key});

  @override
  State<ChefStocksTab> createState() => _ChefStocksTabState();
}

class _ChefStocksTabState extends State<ChefStocksTab> {
  int _subTabIndex = 0; // 0: Aliments, 1: Œufs & Tarifs

  // Stocks d'aliments (démonstration interactive)
  final List<_AlimentStock> _aliments = [
    _AlimentStock(
      id: 'ALIM-01',
      nom: 'Pondeuse Phase 1',
      type: 'PONTE_PHASE_1',
      stockKg: 420,
      seuilAlerteKg: 500,
      consoJourKg: 280,
      dernierFournisseur: 'Provenderie du Faso',
    ),
    _AlimentStock(
      id: 'ALIM-02',
      nom: 'Pondeuse Phase 2',
      type: 'PONTE_PHASE_2',
      stockKg: 850,
      seuilAlerteKg: 400,
      consoJourKg: 120,
      dernierFournisseur: 'AgroFeed Pro',
    ),
    _AlimentStock(
      id: 'ALIM-03',
      nom: 'Aliment Démarrage',
      type: 'DEMARRAGE',
      stockKg: 360,
      seuilAlerteKg: 250,
      consoJourKg: 65,
      dernierFournisseur: 'Provenderie du Faso',
    ),
  ];

  final List<_StockMouvement> _mouvements = [
    const _StockMouvement(
      libelle: 'Distribution BAT-A (Midi)',
      detail: 'Pondeuse Phase 1',
      deltaLabel: '-80 kg',
      dateLabel: 'Aujourd\'hui • 13:12',
      isEntree: false,
    ),
    const _StockMouvement(
      libelle: 'Réception sacs 50 kg',
      detail: 'Pondeuse Phase 2 • AgroFeed Pro',
      deltaLabel: '+500 kg',
      dateLabel: 'Hier • 15:40',
      isEntree: true,
    ),
    const _StockMouvement(
      libelle: 'Distribution BAT-C (Matin)',
      detail: 'Aliment Démarrage',
      deltaLabel: '-65 kg',
      dateLabel: 'Aujourd\'hui • 08:04',
      isEntree: false,
    ),
  ];

  // Stock d'œufs & tarifs officiels
  int _oeufsCommercialisables = 4440; // 148 alvéoles = 12 cartons + 4 alvéoles
  final int _oeufsPetits = 112;
  final int _oeufsSales = 48;
  int _oeufsCassesMois = 86;

  int _prixUnite = 100;
  int _prixAlveole = 2500;
  int _prixCarton = 29000;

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
                'Approvisionner • ${aliment.nom}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                'Stock actuel : ${aliment.stockKg.toStringAsFixed(0)} kg (seuil ${aliment.seuilAlerteKg.toStringAsFixed(0)} kg)',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: qteCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Quantité réceptionnée (kg)',
                  hintText: 'Ex : 500 (10 sacs de 50 kg)',
                  prefixIcon: Icon(Icons.add_box_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: fournCtrl,
                decoration: const InputDecoration(
                  labelText: 'Fournisseur / Bon de livraison',
                  prefixIcon: Icon(Icons.local_shipping_outlined),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    final qte = double.tryParse(qteCtrl.text.trim()) ?? 0;
                    if (qte <= 0) return;
                    final fourn = fournCtrl.text.trim().isEmpty
                        ? aliment.dernierFournisseur
                        : fournCtrl.text.trim();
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
                          libelle: 'Approvisionnement',
                          detail: '${aliment.nom} • $fourn',
                          deltaLabel: '+${qte.toStringAsFixed(0)} kg',
                          dateLabel: 'À l\'instant',
                          isEntree: true,
                        ),
                      );
                    });
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('+${qte.toStringAsFixed(0)} kg ajoutés à ${aliment.nom}.'),
                        backgroundColor: AppTheme.primaryGreen,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Valider l\'entrée en stock'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openAjusterAlimentModal(_AlimentStock aliment) {
    final qteCtrl = TextEditingController(text: '25');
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
                  'Ajuster le stock • ${aliment.nom}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(child: Text('Retrait / Perte (-)')),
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
                        label: const Center(child: Text('Surplus (+)')),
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
                    labelText: 'Quantité à ajuster (kg)',
                    prefixIcon: Icon(Icons.scale_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: motifCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Motif de l\'ajustement (obligatoire)',
                    hintText: 'Ex : Sac endommagé / Inventaire physique',
                    prefixIcon: Icon(Icons.notes_rounded),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      final qte = double.tryParse(qteCtrl.text.trim()) ?? 0;
                      final motif = motifCtrl.text.trim();
                      if (qte <= 0 || motif.isEmpty) return;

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
                            libelle: 'Ajustement : $motif',
                            detail: aliment.nom,
                            deltaLabel: '${isRetrait ? "-" : "+"}${qte.toStringAsFixed(0)} kg',
                            dateLabel: 'À l\'instant',
                            isEntree: !isRetrait,
                          ),
                        );
                      });
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Ajustement de stock enregistré et audité.'),
                          backgroundColor: AppTheme.primaryGreen,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    child: const Text('Enregistrer l\'ajustement'),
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
    final stockCtrl = TextEditingController(text: '300');
    final seuilCtrl = TextEditingController(text: '200');
    String selectedType = 'PONTE_PHASE_1';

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
                  'Nouvelle référence d\'aliment',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nomCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nom de l\'aliment',
                    hintText: 'Ex : Concentré Calcium Coquilles',
                    prefixIcon: Icon(Icons.grain_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedType,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Catégorie',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'DEMARRAGE',
                      child: Text('Démarrage', overflow: TextOverflow.ellipsis),
                    ),
                    DropdownMenuItem(
                      value: 'CROISSANCE',
                      child: Text('Croissance', overflow: TextOverflow.ellipsis),
                    ),
                    DropdownMenuItem(
                      value: 'PONTE_PHASE_1',
                      child: Text('Ponte Phase 1', overflow: TextOverflow.ellipsis),
                    ),
                    DropdownMenuItem(
                      value: 'PONTE_PHASE_2',
                      child: Text('Ponte Phase 2', overflow: TextOverflow.ellipsis),
                    ),
                    DropdownMenuItem(
                      value: 'COMPLEMENT',
                      child: Text('Complément minéral', overflow: TextOverflow.ellipsis),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setModalState(() => selectedType = v);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: stockCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Stock initial (kg)',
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
                          labelText: 'Seuil alerte (kg)',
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
                    onPressed: () {
                      final nom = nomCtrl.text.trim();
                      if (nom.isEmpty) return;
                      final stock = double.tryParse(stockCtrl.text.trim()) ?? 0;
                      final seuil = double.tryParse(seuilCtrl.text.trim()) ?? 200;

                      setState(() {
                        _aliments.add(
                          _AlimentStock(
                            id: 'ALIM-0${_aliments.length + 1}',
                            nom: nom,
                            type: selectedType,
                            stockKg: stock,
                            seuilAlerteKg: seuil,
                            consoJourKg: 50,
                            dernierFournisseur: 'À préciser',
                          ),
                        );
                      });
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Aliment "$nom" ajouté au stock.'),
                          backgroundColor: AppTheme.primaryGreen,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Créer la référence'),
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
    final uniteCtrl = TextEditingController(text: '$_prixUnite');
    final alvCtrl = TextEditingController(text: '$_prixAlveole');
    final cartonCtrl = TextEditingController(text: '$_prixCarton');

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
                'Configurer les tarifs des œufs',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                'Tarifs appliqués automatiquement lors des ventes par le Commercial.',
                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: uniteCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Prix Unité (1 œuf) — FCFA',
                  prefixIcon: Icon(Icons.egg_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: alvCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Prix Alvéole (30 œufs) — FCFA',
                  prefixIcon: Icon(Icons.grid_view_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: cartonCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Prix Carton (12 alv. / 360 œufs) — FCFA',
                  prefixIcon: Icon(Icons.inventory_2_outlined),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    final u = int.tryParse(uniteCtrl.text.trim()) ?? _prixUnite;
                    final a = int.tryParse(alvCtrl.text.trim()) ?? _prixAlveole;
                    final c = int.tryParse(cartonCtrl.text.trim()) ?? _prixCarton;
                    if (u <= 0 || a <= 0 || c <= 0) return;

                    setState(() {
                      _prixUnite = u;
                      _prixAlveole = a;
                      _prixCarton = c;
                    });
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Tarifs officiels des œufs mis à jour.'),
                        backgroundColor: AppTheme.primaryGreen,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  icon: const Icon(Icons.price_check_rounded),
                  label: const Text('Appliquer les nouveaux tarifs'),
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
                  'Déclarer une casse / perte en stock',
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
                    labelText: 'Motif',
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
                    onPressed: () {
                      final nb = int.tryParse(nbCtrl.text.trim()) ?? 0;
                      if (nb <= 0) return;

                      setState(() {
                        _oeufsCommercialisables =
                            (_oeufsCommercialisables - nb).clamp(0, 9999999);
                        _oeufsCassesMois += nb;
                      });
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('$nb œuf(s) déduit(s) du stock ($selectedMotif).'),
                          backgroundColor: AppTheme.dangerRed,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    icon: const Icon(Icons.remove_circle_outline_rounded),
                    label: const Text('Déduire du stock'),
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
                      ? 'Aliments ($alertAlimentsCount alerte)'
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
                  label: 'Œufs & Tarifs',
                  icon: Icons.egg_alt_outlined,
                  selected: _subTabIndex == 1,
                  onTap: () => setState(() => _subTabIndex = 1),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: _subTabIndex == 0 ? _buildAlimentsView() : _buildOeufsTarifsView(),
        ),
      ],
    );
  }

  Widget _buildAlimentsView() {
    final totalKg = _aliments.fold<double>(0, (acc, a) => acc + a.stockKg);
    final alertes = _aliments.where((a) => a.isCritique).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        // Bandeau résumé aliments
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
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Magasin Provendes',
                      style: TextStyle(color: Colors.white70, fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${totalKg.toStringAsFixed(0)} kg en stock',
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      alertes > 0
                          ? '$alertes aliment(s) sous le seuil critique'
                          : 'Tous les stocks sont au-dessus du seuil',
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.warehouse_outlined, color: Colors.white, size: 28),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        Row(
          children: [
            const Expanded(
              child: Text(
                'Stocks par formule',
                style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
              ),
            ),
            FilledButton.icon(
              onPressed: _openCreateAlimentModal,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Aliment'),
            ),
          ],
        ),
        const SizedBox(height: 10),

        for (final alim in _aliments) ...[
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
    final cartons = _oeufsCommercialisables ~/ 360;
    final resteApresCartons = _oeufsCommercialisables % 360;
    final alveoles = resteApresCartons ~/ 30;
    final unites = resteApresCartons % 30;
    final totalAlveoles = _oeufsCommercialisables ~/ 30;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        // Carte Héro Stock d'Œufs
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
                'Stock d\'œufs commercialisables',
                style: TextStyle(color: Colors.white70, fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                '$totalAlveoles alvéoles',
                style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900),
              ),
              Text(
                'Soit $cartons carton(s) + $alveoles alvéole(s)${unites > 0 ? " + $unites œuf(s)" : ""} ($_oeufsCommercialisables œufs)',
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
                    child: _EggStatMini(label: 'Casse mois', value: '$_oeufsCassesMois u'),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Bouton déclaration casse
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
              'Déclarer une casse / perte en stock',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),

        const SizedBox(height: 20),

        // Section Tarifs Officiels (Chef d'Élevage & Propriétaire)
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tarifs officiels de vente',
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
          titre: 'Unité (1 œuf)',
          sousTitre: 'Vente au détail',
          prix: _formatFcfa(_prixUnite),
          icon: Icons.egg_outlined,
          color: AppTheme.infoBlue,
        ),
        const SizedBox(height: 8),
        _TarifRowCard(
          titre: 'Alvéole (30 œufs)',
          sousTitre: 'Format standard revendeurs & particuliers',
          prix: _formatFcfa(_prixAlveole),
          icon: Icons.grid_view_rounded,
          color: AppTheme.primaryGreen,
        ),
        const SizedBox(height: 8),
        _TarifRowCard(
          titre: 'Carton (12 alvéoles / 360 œufs)',
          sousTitre: 'Format grossistes',
          prix: _formatFcfa(_prixCarton),
          icon: Icons.inventory_2_outlined,
          color: AppTheme.accentAmber,
        ),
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
    final color = critique ? AppTheme.dangerRed : AppTheme.primaryGreen;
    final ratio = (aliment.stockKg / (aliment.seuilAlerteKg * 2)).clamp(0.0, 1.0);
    final autonomieJours = aliment.consoJourKg <= 0
        ? 0.0
        : aliment.stockKg / aliment.consoJourKg;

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
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.grain_rounded, color: color, size: 22),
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
                        'Fournisseur : ${aliment.dernierFournisseur}',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    critique ? 'Sous seuil' : 'OK',
                    style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${aliment.stockKg.toStringAsFixed(0)} kg disponibles',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                ),
                Text(
                  'Seuil : ${aliment.seuilAlerteKg.toStringAsFixed(0)} kg • ~${autonomieJours.toStringAsFixed(1)} j',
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
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onAjuster,
                    icon: const Icon(Icons.tune_rounded, size: 17),
                    label: const Text('Ajuster'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onAppro,
                    icon: const Icon(Icons.add_box_outlined, size: 17),
                    label: const Text('Approvisionner'),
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
            style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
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
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: color),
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
    required this.nom,
    required this.type,
    required this.stockKg,
    required this.seuilAlerteKg,
    required this.consoJourKg,
    required this.dernierFournisseur,
  });

  final String id;
  final String nom;
  final String type;
  final double stockKg;
  final double seuilAlerteKg;
  final double consoJourKg;
  final String dernierFournisseur;

  bool get isCritique => stockKg <= seuilAlerteKg;

  _AlimentStock copyWith({double? stockKg, String? dernierFournisseur}) {
    return _AlimentStock(
      id: id,
      nom: nom,
      type: type,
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
