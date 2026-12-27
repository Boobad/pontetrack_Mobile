import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../data/repositories/elevage_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../../domain/models/elevage_models.dart';
import '../../auth/view_models/auth_view_model.dart';

/// Page 1 de l'Agent de Terrain — Parcours guidé ultra-simple en 3 étapes (zéro clavier !).
/// Conçu pour être utilisé facilement au poulailler, même par des personnes peu à l'aise
/// avec la lecture : 1 seule question par écran, grandes icônes et gros boutons +/-.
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
  int _step = 0; // 0: Poulailler & Moment | 1: Œufs | 2: Aliment & Poules mortes
  bool _isLoading = false;
  bool _isSaving = false;
  String? _loadError;

  final List<_PoulaillerSimple> _poulaillers = [
    _PoulaillerSimple(
      lotId: 1,
      codeLot: 'LOT-2026-01',
      nom: 'Poulailler Nord A',
      code: 'BAT-A',
      poulesVivantes: 1480,
      enPonte: true,
      passagesFaits: {'Matin'},
      alveolesDejaJour: 24,
      color: AppTheme.primaryGreen,
    ),
    _PoulaillerSimple(
      lotId: 2,
      codeLot: 'LOT-2026-02',
      nom: 'Poulailler Est B',
      code: 'BAT-B',
      poulesVivantes: 1462,
      enPonte: true,
      passagesFaits: {},
      alveolesDejaJour: 0,
      color: AppTheme.infoBlue,
    ),
    _PoulaillerSimple(
      lotId: 3,
      codeLot: 'LOT-2026-03',
      nom: 'Poussinière C',
      code: 'BAT-C',
      poulesVivantes: 900,
      enPonte: false,
      passagesFaits: {'Matin'},
      alveolesDejaJour: 0,
      color: AppTheme.accentAmber,
    ),
  ];

  int _selectedPoulaillerIndex = 0;
  String _moment = 'Midi'; // Matin | Midi | Soir

  // Étape 2 : Œufs
  int _alveoles = 18;
  int _oeufsSeuls = 0;
  int _casses = 0;
  int _sales = 0;
  bool _showDetailsOeufs = false;

  // Étape 3 : Aliment & Santé
  int _alimentKg = 50; // 0, 50, 100, 150...
  bool _hasMortes = false;
  int _nbMortes = 1;
  String _causeMort = 'Chaleur';

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadRealDataIfNeeded);
  }

  Future<void> _loadRealDataIfNeeded() async {
    final authVm = context.read<AuthViewModel>();
    if (authVm.isPreviewMode) return;
    final fermeId = authVm.activeFerme?.id;
    if (fermeId == null) return;

    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final repo = context.read<ElevageRepository>();
      final lots = await repo.listLots(fermeId, actifsSeulement: true);
      final today = todayIsoDate();

      // Cumul des passages d'aujourd'hui (serveur + local hors-ligne)
      final passagesByLot = <int, Set<String>>{};
      final alvByLot = <int, int>{};
      final seenUuids = <String>{};

      try {
        final serverReleves = await repo.listReleves(fermeId, debut: today, fin: today);
        for (final r in serverReleves) {
          seenUuids.add(r.clientUuid);
          final p = extractPassageFromComment(r.commentaire);
          if (p != null) {
            passagesByLot.putIfAbsent(r.lotId, () => <String>{}).add(p);
          }
          alvByLot[r.lotId] = (alvByLot[r.lotId] ?? 0) + r.alveolesComm;
        }
      } catch (_) {
        // Hors-ligne : on complète uniquement depuis SQLite
      }

      final localReleves = await repo.getLocalReleves(fermeId);
      for (final r in localReleves) {
        if (r.dateReleve != today || seenUuids.contains(r.clientUuid)) continue;
        final p = extractPassageFromComment(r.commentaire);
        if (p != null) {
          passagesByLot.putIfAbsent(r.lotId, () => <String>{}).add(p);
        }
        alvByLot[r.lotId] = (alvByLot[r.lotId] ?? 0) + r.alveolesCommercialisables;
      }

      const palette = [
        AppTheme.primaryGreen,
        AppTheme.infoBlue,
        AppTheme.accentAmber,
        AppTheme.purpleCommercial,
      ];

      final mapped = <_PoulaillerSimple>[];
      for (var i = 0; i < lots.length; i++) {
        final l = lots[i];
        mapped.add(
          _PoulaillerSimple(
            lotId: l.id,
            codeLot: l.codeLot,
            nom: l.batimentNom.isNotEmpty ? l.batimentNom : l.codeLot,
            code: l.batimentCode,
            poulesVivantes: l.effectifPresent,
            enPonte: l.isEnPonte,
            passagesFaits: passagesByLot[l.id] ?? <String>{},
            alveolesDejaJour: alvByLot[l.id] ?? 0,
            color: palette[i % palette.length],
          ),
        );
      }

      if (!mounted) return;
      setState(() {
        _poulaillers
          ..clear()
          ..addAll(mapped);
        _selectedPoulaillerIndex = 0;
        _isLoading = false;
      });
      if (_poulaillers.isNotEmpty) {
        _choosePoulailler(0);
      }
    } on ApiFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _poulaillers.clear();
        _isLoading = false;
        _loadError = e.message;
      });
    }
  }

  _PoulaillerSimple get _current => _poulaillers[_selectedPoulaillerIndex];

  void _choosePoulailler(int index) {
    final p = _poulaillers[index];
    final nextMoment = ['Matin', 'Midi', 'Soir'].firstWhere(
      (m) => !p.passagesFaits.contains(m),
      orElse: () => 'Soir',
    );
    setState(() {
      _selectedPoulaillerIndex = index;
      _moment = nextMoment;
      _alveoles = p.enPonte ? 15 : 0;
      _oeufsSeuls = 0;
      _casses = 0;
      _sales = 0;
    });
  }

  Future<void> _enregistrer() async {
    if (_poulaillers.isEmpty || _isSaving) return;
    final authVm = context.read<AuthViewModel>();
    final p = _current;
    final totalAlv = _alveoles;
    final mortsEnregistrees = _hasMortes ? _nbMortes : 0;

    bool syncedImmediately = false;

    if (!authVm.isPreviewMode) {
      final fermeId = authVm.activeFerme?.id;
      if (fermeId == null) return;
      setState(() => _isSaving = true);
      try {
        final outcome = await context.read<ElevageRepository>().saveReleveOfflineFirst(
              fermeId: fermeId,
              lotId: p.lotId,
              codeLot: p.codeLot,
              dateReleve: todayIsoDate(),
              passage: _moment,
              alveolesCommercialisables: totalAlv,
              oeufsCommercialisablesExtra: _oeufsSeuls,
              oeufsFelesCasses: _casses,
              oeufsSales: _sales,
              quantiteAlimentKg: _alimentKg.toDouble(),
              nbMorts: mortsEnregistrees,
              motifMortalite: _hasMortes ? _causeMort : null,
            );
        syncedImmediately = outcome.syncedImmediately;
      } on ApiFailure catch (e) {
        if (!mounted) return;
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: AppTheme.dangerRed,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
    }

    if (!mounted) return;
    setState(() {
      p.passagesFaits.add(_moment);
      p.alveolesDejaJour += totalAlv;
      p.poulesVivantes = (p.poulesVivantes - mortsEnregistrees).clamp(0, 999999);
    });

    widget.onReleveSavedLocally();

    final syncInfo = authVm.isPreviewMode
        ? null
        : syncedImmediately
            ? 'Envoyé directement au serveur ✓'
            : 'Gardé sur le téléphone (envoi auto au retour d\'internet)';

    // Bel écran de confirmation clair et rassurant
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: AppTheme.primaryGreen,
                  size: 54,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Bien enregistré !',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              Text(
                '${p.nom} • $_moment',
                style: TextStyle(fontSize: 14.5, color: Colors.grey.shade700, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceTint,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Text(
                      '$totalAlv alvéole(s)${_oeufsSeuls > 0 ? " + $_oeufsSeuls œuf(s)" : ""}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Aliment : $_alimentKg kg  •  Poules mortes : $mortsEnregistrees',
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade800, fontWeight: FontWeight.w600),
                    ),
                    if (syncInfo != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        syncInfo,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: syncedImmediately ? AppTheme.primaryGreen : AppTheme.accentAmber,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _step = 0;
                      _hasMortes = false;
                      _nbMortes = 1;
                      _casses = 0;
                      _sales = 0;
                      _oeufsSeuls = 0;
                      _showDetailsOeufs = false;
                    });
                  },
                  icon: const Icon(Icons.replay_rounded),
                  label: const Text('Faire un autre poulailler'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_poulaillers.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _loadError != null ? Icons.cloud_off_rounded : Icons.home_work_outlined,
                    size: 48,
                    color: _loadError != null ? AppTheme.dangerRed : AppTheme.primaryGreen,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _loadError ?? 'Aucun poulailler actif pour le moment',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _loadError != null
                        ? 'Vérifiez la connexion au serveur puis réessayez.'
                        : 'Demandez au Chef d\'Élevage ou au Propriétaire de créer un lot actif.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _loadRealDataIfNeeded,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Actualiser'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        // Barre de progression visuelle des 3 étapes
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              _StepPill(
                number: '1',
                label: 'Poulailler',
                active: _step == 0,
                done: _step > 0,
                onTap: () => setState(() => _step = 0),
              ),
              _StepConnector(done: _step > 0),
              _StepPill(
                number: '2',
                label: 'Œufs',
                active: _step == 1,
                done: _step > 1,
                onTap: () => setState(() => _step = 1),
              ),
              _StepConnector(done: _step > 1),
              _StepPill(
                number: '3',
                label: 'Santé',
                active: _step == 2,
                done: false,
                onTap: () => setState(() => _step = 2),
              ),
            ],
          ),
        ),
        const Divider(height: 1),

        // Contenu de l'étape active
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: switch (_step) {
              0 => _buildStep1Poulailler(),
              1 => _buildStep2Oeufs(),
              _ => _buildStep3AlimentEtSante(),
            },
          ),
        ),

        // Barre d'action fixe en bas (grands boutons tactiles)
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 10,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: Row(
            children: [
              if (_step > 0) ...[
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 52),
                    ),
                    onPressed: () => setState(() => _step--),
                    icon: const Icon(Icons.arrow_back_rounded),
                    label: const Text('Retour'),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 54),
                    backgroundColor: AppTheme.primaryGreen,
                  ),
                  onPressed: _isSaving
                      ? null
                      : () {
                          if (_step < 2) {
                            setState(() => _step++);
                          } else {
                            _enregistrer();
                          }
                        },
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                        )
                      : Icon(_step < 2 ? Icons.arrow_forward_rounded : Icons.check_circle_rounded),
                  label: Text(
                    _isSaving
                        ? 'Enregistrement...'
                        : _step < 2
                            ? 'Suivant'
                            : 'ENREGISTRER',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// ÉTAPE 1 : Choisir le poulailler et le moment de la journée
  Widget _buildStep1Poulailler() {
    return ListView(
      key: const ValueKey('step1'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        const Text(
          '1. Quel poulailler ?',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 4),
        Text(
          'Touche le poulailler où tu viens de faire le tour.',
          style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
        ),
        const SizedBox(height: 14),

        for (var i = 0; i < _poulaillers.length; i++) ...[
          _PoulaillerChoiceCard(
            poulailler: _poulaillers[i],
            selected: _selectedPoulaillerIndex == i,
            onTap: () => _choosePoulailler(i),
          ),
          const SizedBox(height: 10),
        ],

        const SizedBox(height: 14),
        const Text(
          'Quel moment de la journée ?',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),

        Row(
          children: [
            Expanded(
              child: _MomentBigButton(
                label: 'Matin',
                icon: Icons.wb_sunny_rounded,
                iconColor: Colors.orange,
                selected: _moment == 'Matin',
                alreadyDone: _current.passagesFaits.contains('Matin'),
                onTap: () => setState(() => _moment = 'Matin'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MomentBigButton(
                label: 'Midi',
                icon: Icons.light_mode_rounded,
                iconColor: Colors.amber.shade700,
                selected: _moment == 'Midi',
                alreadyDone: _current.passagesFaits.contains('Midi'),
                onTap: () => setState(() => _moment = 'Midi'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MomentBigButton(
                label: 'Soir',
                icon: Icons.nights_stay_rounded,
                iconColor: Colors.indigo,
                selected: _moment == 'Soir',
                alreadyDone: _current.passagesFaits.contains('Soir'),
                onTap: () => setState(() => _moment = 'Soir'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// ÉTAPE 2 : Compter les œufs ramassés avec de gros boutons +/-
  Widget _buildStep2Oeufs() {
    final totalOeufs = _alveoles * 30 + _oeufsSeuls;

    return ListView(
      key: const ValueKey('step2'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        // Bandeau contexte
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppTheme.surfaceTint,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const Icon(Icons.home_work_rounded, color: AppTheme.primaryGreen, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${_current.nom} • $_moment${_current.alveolesDejaJour > 0 ? " (déjà ${_current.alveolesDejaJour} alv. aujourd'hui)" : ""}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryGreen,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        const Text(
          '2. Combien d\'alvéoles d\'œufs ?',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 4),
        Text(
          'Appuie sur + ou − pour compter tes alvéoles (30 œufs par alvéole).',
          style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
        ),
        const SizedBox(height: 16),

        // Grosse carte compteur d'alvéoles
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceTint,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.egg_rounded, size: 40, color: AppTheme.primaryGreen),
                ),
                const SizedBox(height: 10),
                Text(
                  '$_alveoles',
                  style: const TextStyle(
                    fontSize: 58,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.primaryGreen,
                    height: 1.0,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'alvéole(s)  =  $totalOeufs œufs',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _BigCountBtn(
                        label: '-5',
                        isAdd: false,
                        onTap: () => setState(() => _alveoles = (_alveoles - 5).clamp(0, 500)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _BigCountBtn(
                        label: '-1',
                        isAdd: false,
                        onTap: () => setState(() => _alveoles = (_alveoles - 1).clamp(0, 500)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _BigCountBtn(
                        label: '+1',
                        isAdd: true,
                        onTap: () => setState(() => _alveoles = (_alveoles + 1).clamp(0, 500)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _BigCountBtn(
                        label: '+5',
                        isAdd: true,
                        onTap: () => setState(() => _alveoles = (_alveoles + 5).clamp(0, 500)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),

        // Section optionnelle pour œufs cassés / sales / reste unités
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                leading: const Icon(Icons.tune_rounded, color: AppTheme.accentAmber),
                title: const Text(
                  'Œufs cassés, sales ou en plus ?',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                ),
                subtitle: Text(
                  _showDetailsOeufs
                      ? 'Ajuste seulement si besoin'
                      : (_casses + _sales + _oeufsSeuls == 0)
                          ? 'Optionnel — touche pour ouvrir'
                          : 'Cassés: $_casses • Sales: $_sales • +$_oeufsSeuls u',
                  style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                ),
                trailing: Icon(
                  _showDetailsOeufs ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                ),
                onTap: () => setState(() => _showDetailsOeufs = !_showDetailsOeufs),
              ),
              if (_showDetailsOeufs)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    children: [
                      const Divider(),
                      _SimpleMiniCounter(
                        label: 'Œufs seuls en plus',
                        value: _oeufsSeuls,
                        onChanged: (v) => setState(() => _oeufsSeuls = v.clamp(0, 29)),
                      ),
                      const SizedBox(height: 8),
                      _SimpleMiniCounter(
                        label: 'Œufs cassés / fêlés',
                        value: _casses,
                        color: AppTheme.dangerRed,
                        onChanged: (v) => setState(() => _casses = v.clamp(0, 200)),
                      ),
                      const SizedBox(height: 8),
                      _SimpleMiniCounter(
                        label: 'Œufs sales ou petits',
                        value: _sales,
                        color: AppTheme.accentAmber,
                        onChanged: (v) => setState(() => _sales = v.clamp(0, 200)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// ÉTAPE 3 : Aliment distribué (en sacs) + Poules mortes (bouton vert Oui/Non)
  Widget _buildStep3AlimentEtSante() {
    final mortsFinal = _hasMortes ? _nbMortes : 0;

    return ListView(
      key: const ValueKey('step3'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        const Text(
          '3. Nourriture et santé',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 4),
        Text(
          'Choisis combien d\'aliment tu as mis et si toutes les poules vont bien.',
          style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
        ),
        const SizedBox(height: 16),

        // Bloc Aliment en sacs simples
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.grain_rounded, color: AppTheme.infoBlue, size: 22),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Aliment donné maintenant',
                        style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                    Text(
                      '$_alimentKg kg',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.infoBlue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final entry in const [
                      (0, 'Aucun (0)'),
                      (50, '1 sac (50 kg)'),
                      (100, '2 sacs (100 kg)'),
                      (150, '3 sacs (150 kg)'),
                    ])
                      ChoiceChip(
                        label: Text(entry.$2),
                        selected: _alimentKg == entry.$1,
                        selectedColor: AppTheme.infoBlue,
                        checkmarkColor: Colors.white,
                        backgroundColor: Colors.white,
                        labelStyle: TextStyle(
                          color: _alimentKg == entry.$1 ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) => setState(() => _alimentKg = entry.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 42),
                          foregroundColor: AppTheme.infoBlue,
                          side: BorderSide(color: AppTheme.infoBlue.withValues(alpha: 0.5)),
                        ),
                        onPressed: () => setState(() => _alimentKg = (_alimentKg - 10).clamp(0, 1000)),
                        child: const Text('- 10 kg'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 42),
                          foregroundColor: AppTheme.infoBlue,
                          side: BorderSide(color: AppTheme.infoBlue.withValues(alpha: 0.5)),
                        ),
                        onPressed: () => setState(() => _alimentKg = (_alimentKg + 10).clamp(0, 1000)),
                        child: const Text('+ 10 kg'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),

        // Bloc Poules mortes (choix ultra simple Vert / Rouge)
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Y a-t-il des poules mortes ?',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _HealthChoiceTile(
                        label: 'Tout va bien\n(0 morte)',
                        icon: Icons.thumb_up_alt_rounded,
                        color: AppTheme.primaryGreen,
                        selected: !_hasMortes,
                        onTap: () => setState(() => _hasMortes = false),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _HealthChoiceTile(
                        label: 'Oui, il y a\ndes mortes',
                        icon: Icons.warning_amber_rounded,
                        color: AppTheme.dangerRed,
                        selected: _hasMortes,
                        onTap: () => setState(() => _hasMortes = true),
                      ),
                    ),
                  ],
                ),
                if (_hasMortes) ...[
                  const SizedBox(height: 14),
                  _SimpleMiniCounter(
                    label: 'Nombre de poules mortes',
                    value: _nbMortes,
                    color: AppTheme.dangerRed,
                    onChanged: (v) => setState(() => _nbMortes = v.clamp(1, 200)),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Pourquoi ?',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['Chaleur', 'Maladie', 'Naturelle', 'Autre'].map((cause) {
                      final active = _causeMort == cause;
                      return ChoiceChip(
                        label: Text(cause),
                        selected: active,
                        selectedColor: AppTheme.dangerRed,
                        checkmarkColor: Colors.white,
                        backgroundColor: Colors.white,
                        labelStyle: TextStyle(
                          color: active ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) => setState(() => _causeMort = cause),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),

        // Petit résumé visuel avant de cliquer ENREGISTRER
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.surfaceTint,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.primaryGreen.withValues(alpha: 0.25)),
          ),
          child: Row(
            children: [
              Expanded(
                child: _RecapBadge(
                  icon: Icons.egg_rounded,
                  value: '$_alveoles alv.',
                  color: AppTheme.primaryGreen,
                ),
              ),
              Expanded(
                child: _RecapBadge(
                  icon: Icons.grain_rounded,
                  value: '$_alimentKg kg',
                  color: AppTheme.infoBlue,
                ),
              ),
              Expanded(
                child: _RecapBadge(
                  icon: mortsFinal == 0 ? Icons.favorite_rounded : Icons.warning_rounded,
                  value: '$mortsFinal morte(s)',
                  color: mortsFinal == 0 ? AppTheme.primaryGreen : AppTheme.dangerRed,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StepPill extends StatelessWidget {
  const _StepPill({
    required this.number,
    required this.label,
    required this.active,
    required this.done,
    required this.onTap,
  });

  final String number;
  final String label;
  final bool active;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = active || done ? AppTheme.primaryGreen : Colors.grey.shade200;
    final fg = active || done ? Colors.white : Colors.grey.shade700;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 13,
            backgroundColor: bg,
            child: done
                ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                : Text(number, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              color: active ? AppTheme.primaryGreen : Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepConnector extends StatelessWidget {
  const _StepConnector({required this.done});

  final bool done;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 3,
        margin: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: done ? AppTheme.primaryGreen : Colors.grey.shade300,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }
}

class _PoulaillerChoiceCard extends StatelessWidget {
  const _PoulaillerChoiceCard({
    required this.poulailler,
    required this.selected,
    required this.onTap,
  });

  final _PoulaillerSimple poulailler;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? AppTheme.surfaceTint : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppTheme.primaryGreen : const Color(0xFFE5ECE5),
            width: selected ? 2.2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: poulailler.color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(Icons.home_work_rounded, color: poulailler.color, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    poulailler.nom,
                    style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${poulailler.poulesVivantes} poules • ${poulailler.enPonte ? "En ponte" : "Jeunes poules"}',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                  ),
                  if (poulailler.passagesFaits.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      'Déjà fait : ${poulailler.passagesFaits.join(", ")} (${poulailler.alveolesDejaJour} alv.)',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              color: selected ? AppTheme.primaryGreen : Colors.grey.shade400,
              size: 28,
            ),
          ],
        ),
      ),
    );
  }
}

class _MomentBigButton extends StatelessWidget {
  const _MomentBigButton({
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.selected,
    required this.alreadyDone,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color iconColor;
  final bool selected;
  final bool alreadyDone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primaryGreen : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppTheme.primaryGreen : const Color(0xFFE5ECE5),
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: selected ? Colors.white : iconColor, size: 28),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : Colors.black87,
              ),
            ),
            if (alreadyDone) ...[
              const SizedBox(height: 3),
              Text(
                'Déjà fait ✓',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white70 : AppTheme.primaryGreen,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BigCountBtn extends StatelessWidget {
  const _BigCountBtn({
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
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 54,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isAdd ? AppTheme.primaryGreen : AppTheme.surfaceTint,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w900,
            color: isAdd ? Colors.white : AppTheme.primaryGreen,
          ),
        ),
      ),
    );
  }
}

class _SimpleMiniCounter extends StatelessWidget {
  const _SimpleMiniCounter({
    required this.label,
    required this.value,
    required this.onChanged,
    this.color = AppTheme.primaryGreen,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        ),
        IconButton.filledTonal(
          onPressed: () => onChanged(value - 1),
          icon: const Icon(Icons.remove_rounded),
        ),
        SizedBox(
          width: 40,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: color),
          ),
        ),
        IconButton.filled(
          style: IconButton.styleFrom(backgroundColor: color),
          onPressed: () => onChanged(value + 1),
          icon: const Icon(Icons.add_rounded),
        ),
      ],
    );
  }
}

class _HealthChoiceTile extends StatelessWidget {
  const _HealthChoiceTile({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
        decoration: BoxDecoration(
          color: selected ? color : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? color : Colors.grey.shade300,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, size: 30, color: selected ? Colors.white : color),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecapBadge extends StatelessWidget {
  const _RecapBadge({
    required this.icon,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 4),
        Text(
          value,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color),
        ),
      ],
    );
  }
}

class _PoulaillerSimple {
  _PoulaillerSimple({
    required this.lotId,
    required this.codeLot,
    required this.nom,
    required this.code,
    required this.poulesVivantes,
    required this.enPonte,
    required this.passagesFaits,
    required this.alveolesDejaJour,
    required this.color,
  });

  final int lotId;
  final String codeLot;
  final String nom;
  final String code;
  int poulesVivantes;
  final bool enPonte;
  final Set<String> passagesFaits;
  int alveolesDejaJour;
  final Color color;
}
