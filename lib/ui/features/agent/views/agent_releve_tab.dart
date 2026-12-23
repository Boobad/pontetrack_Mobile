import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';

/// Page 1 de l'Agent Terrain : Saisie rapide de récolte (< 30 secondes) en mode multi-passages.
/// Permet d'entrer 2 à 3 fois par jour dans le même lot (Matin, Midi, Soir) tout en affichant
/// automatiquement le cumul déjà récolté aujourd'hui pour éviter toute double saisie.
class AgentReleveTab extends StatefulWidget {
  const AgentReleveTab({
    super.key,
    required this.onReleveSavedLocally,
  });

  final VoidCallback onReleveSavedLocally;

  @override
  State<AgentReleveTab> createState() => _AgentReleveTabState();
}

class _AgentReleveTabState extends State<AgentReleveTab> {
  static const _passages = ['Matin', 'Midi', 'Soir'];
  static const _typesAliments = [
    'Pondeuse Phase 1',
    'Pondeuse Phase 2',
    'Aliment Démarrage',
  ];

  final List<_AssignedLot> _lots = [
    _AssignedLot(
      codeLot: 'LOT-2026-01',
      batiment: 'BAT-A • Nord A',
      effectifPresent: 1480,
      alimentDefaut: 'Pondeuse Phase 1',
      passagesFaits: {'Matin'},
      cumulOeufsCommJour: 720, // 24 alvéoles déjà ramassées le matin
      cumulAlimentKgJour: 90.0,
      cumulMortsJour: 1,
    ),
    _AssignedLot(
      codeLot: 'LOT-2026-02',
      batiment: 'BAT-B • Est B',
      effectifPresent: 1462,
      alimentDefaut: 'Pondeuse Phase 1',
      passagesFaits: {},
      cumulOeufsCommJour: 0,
      cumulAlimentKgJour: 0.0,
      cumulMortsJour: 0,
    ),
    _AssignedLot(
      codeLot: 'LOT-2026-03',
      batiment: 'BAT-C • Poussinière',
      effectifPresent: 900,
      alimentDefaut: 'Aliment Démarrage',
      passagesFaits: {'Matin'},
      cumulOeufsCommJour: 0,
      cumulAlimentKgJour: 65.0,
      cumulMortsJour: 0,
    ),
  ];

  int _selectedLotIndex = 0;
  String _selectedPassage = 'Midi';
  int _alveolesComm = 18;
  int _unitesComm = 0;
  int _felesCasses = 2;
  int _sales = 1;
  int _petits = 2;
  int _nbMorts = 0;
  String _motifMortalite = 'CHALEUR';
  int _nbReformes = 0;
  double _alimentKg = 80.0;
  String _typeAliment = 'Pondeuse Phase 1';
  bool _showTriDetails = false;
  final TextEditingController _commentCtrl = TextEditingController();

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  _AssignedLot get _lot => _lots[_selectedLotIndex];

  void _selectLot(int index) {
    final next = _lots[index];
    final suggestedPassage = _passages.firstWhere(
      (p) => !next.passagesFaits.contains(p),
      orElse: () => 'Soir',
    );
    setState(() {
      _selectedLotIndex = index;
      _selectedPassage = suggestedPassage;
      _typeAliment = next.alimentDefaut;
      _alveolesComm = next.codeLot == 'LOT-2026-03' ? 0 : 18;
      _unitesComm = 0;
      _felesCasses = 0;
      _sales = 0;
      _petits = 0;
      _nbMorts = 0;
      _nbReformes = 0;
      _alimentKg = next.passagesFaits.isEmpty
          ? (next.codeLot == 'LOT-2026-03' ? 65.0 : 90.0)
          : 50.0;
    });
  }

  void _submitReleve() {
    final oeufsPassage = (_alveolesComm * 30) + _unitesComm;
    final newEff = (_lot.effectifPresent - _nbMorts - _nbReformes).clamp(0, 999999);
    final passageEnregistre = _selectedPassage;

    setState(() {
      _lot.effectifPresent = newEff;
      _lot.passagesFaits.add(passageEnregistre);
      _lot.cumulOeufsCommJour += oeufsPassage;
      _lot.cumulAlimentKgJour += _alimentKg;
      _lot.cumulMortsJour += _nbMorts;
    });
    widget.onReleveSavedLocally();

    final cumulAlv = _lot.cumulOeufsCommJour ~/ 30;
    final cumulReste = _lot.cumulOeufsCommJour % 30;

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: AppTheme.primaryGreen, size: 28),
            const SizedBox(width: 10),
            Expanded(child: Text('Passage "$passageEnregistre" enregistré !')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_lot.codeLot} (${_lot.batiment})',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 8),
            Text('• Ce passage : $oeufsPassage œufs ($_alveolesComm alv. + $_unitesComm u.)'),
            Text('• Aliment ajouté : ${_alimentKg.toStringAsFixed(1)} kg • Morts : $_nbMorts'),
            const Divider(height: 18),
            Text(
              'Cumul journée sur ce lot (${_lot.passagesFaits.length} passage(s)) :',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(
              '$cumulAlv alv.${cumulReste > 0 ? " + $cumulReste u." : ""} (${_lot.cumulOeufsCommJour} œufs) • ${_lot.cumulAlimentKgJour.toStringAsFixed(1)} kg',
              style: const TextStyle(color: AppTheme.primaryGreen, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.surfaceTint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Row(
                children: [
                  Icon(Icons.cloud_upload_outlined, size: 18, color: AppTheme.primaryGreen),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Sauvegardé en local (Offline-First). Synchronisation auto dès retour réseau.',
                      style: TextStyle(fontSize: 12, color: AppTheme.primaryGreen, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.primaryGreen),
            onPressed: () {
              Navigator.pop(ctx);
              _commentCtrl.clear();
              // Proposer automatiquement le prochain passage libre sur ce lot
              final nextPassage = _passages.firstWhere(
                (p) => !_lot.passagesFaits.contains(p),
                orElse: () => 'Soir',
              );
              setState(() {
                _selectedPassage = nextPassage;
                _alveolesComm = 15;
                _unitesComm = 0;
                _nbMorts = 0;
                _nbReformes = 0;
                _alimentKg = 0;
              });
            },
            child: const Text('Continuer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final oeufsPassageComm = (_alveolesComm * 30) + _unitesComm;
    final totalOeufsPassage = oeufsPassageComm + _felesCasses + _sales + _petits;

    // Cumul projeté sur toute la journée (passages précédents + ce passage)
    final cumulOeufsComm = _lot.cumulOeufsCommJour + oeufsPassageComm;
    final cumulAlimentKg = _lot.cumulAlimentKgJour + _alimentKg;
    final cumulMorts = _lot.cumulMortsJour + _nbMorts;
    final effApres = (_lot.effectifPresent - _nbMorts - _nbReformes).clamp(1, 999999);

    final tpCumulePct = (cumulOeufsComm * 100 / effApres);
    final tmCumulePct = (cumulMorts * 100 / effApres);
    final consoCumuleeG = (cumulAlimentKg * 1000 / effApres);
    final alerteMortalite = tmCumulePct >= 1.0;

    final totalPassagesTousLots = _lots.fold<int>(0, (acc, l) => acc + l.passagesFaits.length);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
      children: [
        // 1. Sélection rapide du poulailler / lot
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              '1. Choisir le poulailler',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            Text(
              '$totalPassagesTousLots passage(s) aujourd\'hui',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryGreen,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 100,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _lots.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final l = _lots[i];
              final sel = i == _selectedLotIndex;
              final nbPassages = l.passagesFaits.length;
              final alvJour = l.cumulOeufsCommJour ~/ 30;
              return InkWell(
                onTap: () => _selectLot(i),
                borderRadius: BorderRadius.circular(16),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 176,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: sel ? AppTheme.primaryGreen : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: sel ? AppTheme.primaryGreen : Colors.grey.shade300,
                      width: sel ? 2 : 1,
                    ),
                    boxShadow: sel
                        ? [
                            BoxShadow(
                              color: AppTheme.primaryGreen.withValues(alpha: 0.25),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            l.codeLot,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: sel ? Colors.white : Colors.black87,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: sel
                                  ? Colors.white.withValues(alpha: 0.2)
                                  : (nbPassages > 0 ? AppTheme.surfaceTint : Colors.orange.shade50),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${nbPassages}x',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: sel
                                    ? Colors.white
                                    : (nbPassages > 0 ? AppTheme.primaryGreen : AppTheme.accentAmber),
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        l.batiment,
                        style: TextStyle(
                          fontSize: 12,
                          color: sel ? Colors.white70 : Colors.grey.shade700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        nbPassages > 0
                            ? 'Déjà $alvJour alv. • ${l.effectifPresent} suj.'
                            : 'Aucun passage • ${l.effectifPresent} suj.',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: sel ? const Color(0xFFB9F6CA) : AppTheme.primaryGreen,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),

        // Bandeau cumul déjà saisi aujourd'hui sur ce lot
        if (_lot.passagesFaits.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFE3F2FD),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.infoBlue.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.history_rounded, color: AppTheme.infoBlue, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Déjà saisi aujourd\'hui (${_lot.passagesFaits.join(", ")}) : '
                    '${_lot.cumulOeufsCommJour ~/ 30} alv. (${_lot.cumulOeufsCommJour} œufs) • '
                    '${_lot.cumulAlimentKgJour.toStringAsFixed(0)} kg. Saisissez uniquement la nouvelle récolte.',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.infoBlue,
                    ),
                  ),
                ),
              ],
            ),
          ),

        // Sélecteur de passage (Matin / Midi / Soir)
        Row(
          children: _passages.map((p) {
            final sel = _selectedPassage == p;
            final alreadyDone = _lot.passagesFaits.contains(p);
            final icon = switch (p) {
              'Matin' => Icons.wb_twilight_rounded,
              'Midi' => Icons.wb_sunny_rounded,
              _ => Icons.nights_stay_rounded,
            };
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: p == 'Soir' ? 0 : 8),
                child: InkWell(
                  onTap: () => setState(() => _selectedPassage = p),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
                    decoration: BoxDecoration(
                      color: sel ? AppTheme.primaryGreen : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: sel ? AppTheme.primaryGreen : Colors.grey.shade300,
                        width: sel ? 1.8 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          alreadyDone ? Icons.check_circle_rounded : icon,
                          size: 16,
                          color: sel
                              ? Colors.white
                              : (alreadyDone ? AppTheme.primaryGreen : Colors.grey.shade700),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          p,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: sel ? Colors.white : Colors.grey.shade800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),

        // 2. Récolte d'œufs (Grands boutons terrain)
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.egg_alt_rounded, color: AppTheme.primaryGreen, size: 22),
                        const SizedBox(width: 8),
                        Text(
                          '2. Récolte ($_selectedPassage)',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                    Text(
                      '+$totalOeufsPassage œufs',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'Alvéoles commercialisables de ce passage (×30)',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _StepChipButton(
                      label: '-10',
                      onTap: () => setState(() => _alveolesComm = (_alveolesComm - 10).clamp(0, 999)),
                    ),
                    const SizedBox(width: 6),
                    _BigSquareButton(
                      icon: Icons.remove_rounded,
                      color: AppTheme.primaryGreen,
                      filled: false,
                      onTap: () => setState(() => _alveolesComm = (_alveolesComm - 1).clamp(0, 999)),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            '$_alveolesComm',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.primaryGreen,
                            ),
                          ),
                          Text(
                            '${_alveolesComm * 30} œufs',
                            style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                    _BigSquareButton(
                      icon: Icons.add_rounded,
                      color: AppTheme.primaryGreen,
                      filled: true,
                      onTap: () => setState(() => _alveolesComm++),
                    ),
                    const SizedBox(width: 6),
                    _StepChipButton(
                      label: '+10',
                      isPrimary: true,
                      onTap: () => setState(() => _alveolesComm += 10),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                InkWell(
                  onTap: () => setState(() => _showTriDetails = !_showTriDetails),
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Tri détaillé (+$_unitesComm u. • $_felesCasses cassés • $_sales sales • $_petits petits)',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        Icon(
                          _showTriDetails ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                          color: AppTheme.primaryGreen,
                        ),
                      ],
                    ),
                  ),
                ),
                if (_showTriDetails) ...[
                  const Divider(),
                  _CompactCounter(
                    label: 'Unités comm. isolées',
                    value: _unitesComm,
                    color: AppTheme.primaryGreen,
                    onDec: () => setState(() => _unitesComm = (_unitesComm - 1).clamp(0, 29)),
                    onInc: () => setState(() => _unitesComm = (_unitesComm + 1).clamp(0, 29)),
                  ),
                  _CompactCounter(
                    label: 'Fêlés / Cassés',
                    value: _felesCasses,
                    color: AppTheme.dangerRed,
                    onDec: () => setState(() => _felesCasses = (_felesCasses - 1).clamp(0, 999)),
                    onInc: () => setState(() => _felesCasses++),
                  ),
                  _CompactCounter(
                    label: 'Sales',
                    value: _sales,
                    color: AppTheme.accentAmber,
                    onDec: () => setState(() => _sales = (_sales - 1).clamp(0, 999)),
                    onInc: () => setState(() => _sales++),
                  ),
                  _CompactCounter(
                    label: 'Petits / Hors calibre',
                    value: _petits,
                    color: AppTheme.infoBlue,
                    onDec: () => setState(() => _petits = (_petits - 1).clamp(0, 999)),
                    onInc: () => setState(() => _petits++),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // 3. Mortalité & Réformes
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.health_and_safety_rounded, color: AppTheme.dangerRed, size: 22),
                    SizedBox(width: 8),
                    Text('3. Mortalité & Réformes', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  ],
                ),
                const SizedBox(height: 12),
                _CompactCounter(
                  label: 'Sujets morts constatés',
                  value: _nbMorts,
                  color: AppTheme.dangerRed,
                  onDec: () => setState(() => _nbMorts = (_nbMorts - 1).clamp(0, 999)),
                  onInc: () => setState(() => _nbMorts++),
                ),
                if (_nbMorts > 0) ...[
                  const SizedBox(height: 8),
                  const Text('Motif obligatoire :', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ('CHALEUR', 'Chaleur'),
                      ('MALADIE', 'Maladie'),
                      ('PICAGE', 'Picage'),
                      ('AUTRE', 'Autre'),
                    ].map((pair) {
                      final sel = _motifMortalite == pair.$1;
                      return ChoiceChip(
                        label: Text(pair.$2),
                        selected: sel,
                        selectedColor: AppTheme.dangerRed,
                        labelStyle: TextStyle(
                          color: sel ? Colors.white : Colors.grey.shade800,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) => setState(() => _motifMortalite = pair.$1),
                      );
                    }).toList(),
                  ),
                ],
                const Divider(height: 20),
                _CompactCounter(
                  label: 'Sujets réformés',
                  value: _nbReformes,
                  color: AppTheme.accentAmber,
                  onDec: () => setState(() => _nbReformes = (_nbReformes - 1).clamp(0, 999)),
                  onInc: () => setState(() => _nbReformes++),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // 4. Aliment distribué (optionnel si déjà donné au 1er passage -> peut être 0 kg)
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.grain_rounded, color: AppTheme.accentAmber, size: 22),
                        SizedBox(width: 8),
                        Text('4. Aliment (ce passage)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      ],
                    ),
                    Text(
                      '${_alimentKg.toStringAsFixed(1)} kg',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        color: AppTheme.accentAmber,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _typeAliment,
                  decoration: const InputDecoration(
                    labelText: 'Type d\'aliment',
                    contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                  items: _typesAliments.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _typeAliment = v);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _StepChipButton(
                      label: '0 kg',
                      onTap: () => setState(() => _alimentKg = 0),
                    ),
                    const SizedBox(width: 6),
                    _StepChipButton(
                      label: '-5 kg',
                      onTap: () => setState(() => _alimentKg = (_alimentKg - 5).clamp(0, 9999)),
                    ),
                    const Spacer(),
                    _StepChipButton(
                      label: '+5 kg',
                      isPrimary: true,
                      onTap: () => setState(() => _alimentKg += 5),
                    ),
                    const SizedBox(width: 6),
                    _StepChipButton(
                      label: '+50 kg',
                      isPrimary: true,
                      onTap: () => setState(() => _alimentKg += 50),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _commentCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Observation terrain (optionnel)',
                    hintText: 'Ex: Récolte midi calme, eau renouvelée',
                    contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // 5. Aperçu KPIs CUMULES de la journée
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: alerteMortalite ? const Color(0xFFFFEBEE) : AppTheme.surfaceTint,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: (alerteMortalite ? AppTheme.dangerRed : AppTheme.primaryGreen).withValues(alpha: 0.3),
            ),
          ),
          child: Column(
            children: [
              Text(
                'Cumul projeté sur la journée (${cumulOeufsComm ~/ 30} alv. • ${cumulAlimentKg.toStringAsFixed(0)} kg)',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.grey.shade800),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _LiveKpi('TP cumulé', '${tpCumulePct.toStringAsFixed(1)} %', AppTheme.primaryGreen),
                  _LiveKpi(
                    'TM jour',
                    '${tmCumulePct.toStringAsFixed(2)} %',
                    alerteMortalite ? AppTheme.dangerRed : const Color(0xFF00695C),
                  ),
                  _LiveKpi('Conso / suj.', '${consoCumuleeG.toStringAsFixed(0)} g', AppTheme.infoBlue),
                ],
              ),
              if (alerteMortalite) ...[
                const SizedBox(height: 8),
                const Text(
                  'Alerte : mortalité cumulée >= 1 % — une alerte sanitaire sera envoyée au Chef d\'Élevage.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.dangerRed, fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 6. Grand bouton de validation terrain
        SizedBox(
          height: 58,
          child: ElevatedButton.icon(
            onPressed: _submitReleve,
            icon: const Icon(Icons.check_circle_outline_rounded, size: 24),
            label: Text(
              'Valider passage $_selectedPassage (${_lot.codeLot})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    );
  }
}

class _BigSquareButton extends StatelessWidget {
  const _BigSquareButton({
    required this.icon,
    required this.color,
    required this.filled,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: filled ? color : color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 48,
          height: 48,
          child: Icon(icon, color: filled ? Colors.white : color, size: 26),
        ),
      ),
    );
  }
}

class _StepChipButton extends StatelessWidget {
  const _StepChipButton({required this.label, required this.onTap, this.isPrimary = false});

  final String label;
  final VoidCallback onTap;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isPrimary ? AppTheme.surfaceTint : Colors.grey.shade200,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 12),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
              color: isPrimary ? AppTheme.primaryGreen : Colors.grey.shade800,
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactCounter extends StatelessWidget {
  const _CompactCounter({
    required this.label,
    required this.value,
    required this.color,
    required this.onDec,
    required this.onInc,
  });

  final String label;
  final int value;
  final Color color;
  final VoidCallback onDec;
  final VoidCallback onInc;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
          IconButton.filledTonal(
            onPressed: onDec,
            style: IconButton.styleFrom(backgroundColor: color.withValues(alpha: 0.12)),
            icon: Icon(Icons.remove_rounded, color: color, size: 20),
          ),
          SizedBox(
            width: 42,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color),
            ),
          ),
          IconButton.filled(
            onPressed: onInc,
            style: IconButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white),
            icon: const Icon(Icons.add_rounded, size: 20),
          ),
        ],
      ),
    );
  }
}

class _LiveKpi extends StatelessWidget {
  const _LiveKpi(this.label, this.value, this.color);
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700)),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: color)),
      ],
    );
  }
}

class _AssignedLot {
  _AssignedLot({
    required this.codeLot,
    required this.batiment,
    required this.effectifPresent,
    required this.alimentDefaut,
    required this.passagesFaits,
    required this.cumulOeufsCommJour,
    required this.cumulAlimentKgJour,
    required this.cumulMortsJour,
  });

  final String codeLot;
  final String batiment;
  int effectifPresent;
  final String alimentDefaut;
  final Set<String> passagesFaits;
  int cumulOeufsCommJour;
  double cumulAlimentKgJour;
  int cumulMortsJour;
}
