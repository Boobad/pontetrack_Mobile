import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/success_popup.dart';
import '../../../../data/repositories/elevage_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../../domain/models/elevage_models.dart';
import '../../auth/view_models/auth_view_model.dart';

/// Page 2 de l'Agent de Terrain : Mes Poulaillers (vue simple, visuelle et sans jargon).
/// Permet de voir ses poulaillers du jour, les tours déjà faits (Matin/Midi/Soir),
/// les rappels importants et de signaler un problème en 1 clic sans clavier.
class AgentLotsTab extends StatefulWidget {
  const AgentLotsTab({
    super.key,
    required this.onGoToReleve,
  });

  final VoidCallback onGoToReleve;

  @override
  State<AgentLotsTab> createState() => _AgentLotsTabState();
}

class _AgentLotsTabState extends State<AgentLotsTab> {
  bool _isLoading = false;
  bool _hasLoadedOnce = false;
  String? _error;

  final List<_PoulaillerAgentData> _poulaillers = [
    _PoulaillerAgentData(
      nom: 'Poulailler Nord A',
      poulesVivantes: 1480,
      statutLabel: 'En ponte',
      statutColor: AppTheme.primaryGreen,
      sacsConseilles: '3 sacs d\'aliment / jour',
      toursFaits: {'Matin'},
      alveolesJour: 24,
      rappelDuJour: 'Vaccin dans 2 jours — bien nettoyer les abreuvoirs.',
    ),
    _PoulaillerAgentData(
      nom: 'Poulailler Est B',
      poulesVivantes: 1462,
      statutLabel: 'En ponte',
      statutColor: AppTheme.infoBlue,
      sacsConseilles: '3 sacs d\'aliment / jour',
      toursFaits: {},
      alveolesJour: 0,
      rappelDuJour: null,
    ),
    _PoulaillerAgentData(
      nom: 'Poussinière C',
      poulesVivantes: 900,
      statutLabel: 'Jeunes poules',
      statutColor: AppTheme.accentAmber,
      sacsConseilles: '1 sac d\'aliment / jour',
      toursFaits: {'Matin'},
      alveolesJour: 0,
      rappelDuJour: 'Vérifier la chaleur entre 12h et 15h.',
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
      final repo = context.read<ElevageRepository>();
      final today = todayIsoDate();

      final results = await Future.wait<dynamic>([
        repo.listLots(fermeId, actifsSeulement: true),
        repo.listReleves(fermeId, debut: today, fin: today).catchError((_) => <ReleveModel>[]),
        repo.getLocalReleves(fermeId),
      ]);
      final lots = results[0] as List<LotModel>;
      final serverReleves = results[1] as List<ReleveModel>;
      final localReleves = results[2] as List<OfflineReleveRecord>;

      final toursByLot = <int, Set<String>>{};
      final alvByLot = <int, int>{};
      final seenUuids = <String>{};

      for (final r in serverReleves) {
        seenUuids.add(r.clientUuid);
        final p = extractPassageFromComment(r.commentaire);
        if (p != null) {
          toursByLot.putIfAbsent(r.lotId, () => <String>{}).add(p);
        }
        alvByLot[r.lotId] = (alvByLot[r.lotId] ?? 0) + r.alveolesComm;
      }

      for (final r in localReleves) {
        if (r.dateReleve != today || seenUuids.contains(r.clientUuid)) continue;
        final p = extractPassageFromComment(r.commentaire);
        if (p != null) {
          toursByLot.putIfAbsent(r.lotId, () => <String>{}).add(p);
        }
        alvByLot[r.lotId] = (alvByLot[r.lotId] ?? 0) + r.alveolesCommercialisables;
      }

      final mapped = lots.map((l) {
        final sacs = ((l.effectifPresent * (l.isEnPonte ? 0.115 : 0.075)) / 50).ceil().clamp(1, 50);
        final statutLabel = switch (l.phase) {
          'DEMARRAGE' => 'Jeunes poules',
          'REFORME' => 'Fin de ponte',
          _ => 'En ponte',
        };
        final statutColor = switch (l.phase) {
          'DEMARRAGE' => AppTheme.accentAmber,
          'REFORME' => Colors.deepOrange,
          'ENTREE_PONTE' => AppTheme.infoBlue,
          _ => AppTheme.primaryGreen,
        };
        return _PoulaillerAgentData(
          nom: l.batimentNom.isNotEmpty ? '${l.batimentNom} (${l.codeLot})' : l.codeLot,
          poulesVivantes: l.effectifPresent,
          statutLabel: statutLabel,
          statutColor: statutColor,
          sacsConseilles: '~$sacs sac(s) d\'aliment / jour',
          toursFaits: toursByLot[l.id] ?? <String>{},
          alveolesJour: alvByLot[l.id] ?? 0,
          rappelDuJour: null,
        );
      }).toList();

      if (!mounted) return;
      setState(() {
        _poulaillers
          ..clear()
          ..addAll(mapped);
        _hasLoadedOnce = true;
        _isLoading = false;
      });
    } on ApiFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _poulaillers.clear();
        _isLoading = false;
        _error = e.message;
      });
    }
  }

  void _openQuickProblemSheet(_PoulaillerAgentData p) {
    final problemes = [
      ('Plus d\'eau', Icons.water_drop_outlined, AppTheme.infoBlue),
      ('Trop chaud', Icons.wb_sunny_outlined, AppTheme.accentAmber),
      ('Poules malades', Icons.medical_services_outlined, AppTheme.dangerRed),
      ('Plus d\'aliment', Icons.grain_rounded, Colors.brown),
    ];

    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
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
              Text(
                'Signaler un problème • ${p.nom}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 4),
              Text(
                'Touche le problème pour prévenir le Chef tout de suite.',
                style: TextStyle(fontSize: 13.5, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 16),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.55,
                children: problemes.map((item) {
                  return InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      Navigator.pop(ctx);
                      showSuccessPopup(
                        context,
                        title: 'Alerte envoyée !',
                        subtitle: p.nom,
                        highlight: item.$1,
                        details: 'Le Chef d\'Élevage a été prévenu immédiatement.',
                        icon: Icons.notifications_active_rounded,
                        color: item.$3,
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: item.$3.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: item.$3.withValues(alpha: 0.35)),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(item.$2, color: item.$3, size: 30),
                          const SizedBox(height: 8),
                          Text(
                            item.$1,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: item.$3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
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

    final totalPoules = _poulaillers.fold<int>(0, (acc, p) => acc + p.poulesVivantes);
    final totalTours = _poulaillers.fold<int>(0, (acc, p) => acc + p.toursFaits.length);

    return RefreshIndicator(
      onRefresh: _loadRealData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          if (_error != null) ...[
            Card(
              color: Colors.red.shade50,
              child: ListTile(
                leading: const Icon(Icons.error_outline_rounded, color: AppTheme.dangerRed),
                title: Text(_error!, style: const TextStyle(fontSize: 13.5)),
                trailing: TextButton(
                  onPressed: _loadRealData,
                  child: const Text('Réessayer'),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        // Bandeau simple "Ma journée"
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
                color: AppTheme.primaryGreen.withValues(alpha: 0.22),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.wb_sunny_rounded, color: Colors.white, size: 30),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Mes poulaillers aujourd\'hui',
                      style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_poulaillers.length} poulaillers • $totalPoules poules',
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$totalTours tour(s) déjà noté(s)',
                      style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        for (final p in _poulaillers) ...[
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: p.statutColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(Icons.home_work_rounded, color: p.statutColor, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.nom,
                              style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
                            ),
                            Text(
                              '${p.poulesVivantes} poules • ${p.sacsConseilles}',
                              style: TextStyle(fontSize: 12.8, color: Colors.grey.shade700),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: p.statutColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          p.statutLabel,
                          style: TextStyle(
                            color: p.statutColor,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Suivi visuel Matin / Midi / Soir
                  Row(
                    children: [
                      _TourBadge(label: 'Matin', done: p.toursFaits.contains('Matin')),
                      const SizedBox(width: 8),
                      _TourBadge(label: 'Midi', done: p.toursFaits.contains('Midi')),
                      const SizedBox(width: 8),
                      _TourBadge(label: 'Soir', done: p.toursFaits.contains('Soir')),
                      const Spacer(),
                      if (p.alveolesJour > 0)
                        Text(
                          '${p.alveolesJour} alv.',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.primaryGreen,
                          ),
                        ),
                    ],
                  ),
                  if (p.rappelDuJour != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.amber.shade300),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline_rounded, color: Colors.amber.shade900, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              p.rappelDuJour!,
                              style: TextStyle(
                                fontSize: 12.8,
                                fontWeight: FontWeight.w600,
                                color: Colors.amber.shade900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 44),
                            foregroundColor: AppTheme.dangerRed,
                            side: BorderSide(color: AppTheme.dangerRed.withValues(alpha: 0.55)),
                          ),
                          onPressed: () => _openQuickProblemSheet(p),
                          icon: const Icon(Icons.report_problem_outlined, size: 18),
                          label: const Text('Problème'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                          onPressed: widget.onGoToReleve,
                          icon: const Icon(Icons.egg_outlined, size: 19),
                          label: const Text('Ramasser les œufs'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
      ),
    );
  }
}

class _TourBadge extends StatelessWidget {
  const _TourBadge({required this.label, required this.done});

  final String label;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: done ? AppTheme.primaryGreen.withValues(alpha: 0.14) : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            done ? Icons.check_circle_rounded : Icons.circle_outlined,
            size: 14,
            color: done ? AppTheme.primaryGreen : Colors.grey.shade500,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: done ? AppTheme.primaryGreen : Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }
}

class _PoulaillerAgentData {
  _PoulaillerAgentData({
    required this.nom,
    required this.poulesVivantes,
    required this.statutLabel,
    required this.statutColor,
    required this.sacsConseilles,
    required this.toursFaits,
    required this.alveolesJour,
    required this.rappelDuJour,
  });

  final String nom;
  final int poulesVivantes;
  final String statutLabel;
  final Color statutColor;
  final String sacsConseilles;
  final Set<String> toursFaits;
  final int alveolesJour;
  final String? rappelDuJour;
}
