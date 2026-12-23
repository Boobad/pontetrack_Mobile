import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';

/// Page 2 de l'Agent Terrain : Mes Lots & Poulaillers assignés.
/// Vue épurée orientée terrain (sans données financières), affichant les consignes du jour,
/// l'avancement des passages (Matin / Midi / Soir) et un bouton rapide de signalement d'incident.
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
  final List<_AgentLotCardData> _lots = [
    _AgentLotCardData(
      codeLot: 'LOT-2026-01',
      batimentCode: 'BAT-A',
      batimentNom: 'Poulailler Nord A',
      souche: 'ISA Brown',
      ageSemaines: 30,
      phaseLabel: 'Pic de ponte',
      phaseColor: AppTheme.primaryGreen,
      effectifPresent: 1480,
      aliment: 'Pondeuse Phase 1',
      rationConseilleeKg: 170,
      passagesFaits: {'Matin'},
      alveolesJour: 24,
      consigneSanitaire: 'Vaccin Newcastle prévu dans 2 jours (25/12) — préparer les abreuvoirs.',
    ),
    _AgentLotCardData(
      codeLot: 'LOT-2026-02',
      batimentCode: 'BAT-B',
      batimentNom: 'Poulailler Est B',
      souche: 'Lohmann Brown',
      ageSemaines: 24,
      phaseLabel: 'Entrée en ponte',
      phaseColor: AppTheme.infoBlue,
      effectifPresent: 1462,
      aliment: 'Pondeuse Phase 1',
      rationConseilleeKg: 165,
      passagesFaits: {},
      alveolesJour: 0,
      consigneSanitaire: null,
    ),
    _AgentLotCardData(
      codeLot: 'LOT-2026-03',
      batimentCode: 'BAT-C',
      batimentNom: 'Poussinière C',
      souche: 'ISA Brown',
      ageSemaines: 12,
      phaseLabel: 'Démarrage',
      phaseColor: AppTheme.accentAmber,
      effectifPresent: 900,
      aliment: 'Aliment Démarrage',
      rationConseilleeKg: 65,
      passagesFaits: {'Matin'},
      alveolesJour: 0,
      consigneSanitaire: 'Surveiller la température ambiante entre 12h et 15h.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final totalSujets = _lots.fold<int>(0, (acc, l) => acc + l.effectifPresent);
    final totalPassages = _lots.fold<int>(0, (acc, l) => acc + l.passagesFaits.length);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        // Bandeau tournée du jour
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
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.assignment_turned_in_rounded, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Ma tournée du jour',
                      style: TextStyle(color: Colors.white70, fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_lots.length} poulaillers • $totalSujets sujets',
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$totalPassages passage(s) enregistré(s) aujourd\'hui',
                      style: const TextStyle(color: Color(0xFFB9F6CA), fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        for (final lot in _lots) _buildLotCard(lot),
      ],
    );
  }

  Widget _buildLotCard(_AgentLotCardData lot) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête bâtiment & phase
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: lot.phaseColor.withValues(alpha: 0.14),
                  child: Text(
                    lot.batimentCode.replaceAll('BAT-', ''),
                    style: TextStyle(color: lot.phaseColor, fontWeight: FontWeight.w900, fontSize: 16),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${lot.batimentCode} • ${lot.batimentNom}',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${lot.codeLot} • ${lot.souche} (${lot.ageSemaines} sem.)',
                        style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: lot.phaseColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    lot.phaseLabel,
                    style: TextStyle(color: lot.phaseColor, fontWeight: FontWeight.w800, fontSize: 11),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Repères terrain (Effectif + Aliment conseillé)
            Row(
              children: [
                Expanded(
                  child: _InfoTile(
                    icon: Icons.pets_rounded,
                    label: 'Effectif présent',
                    value: '${lot.effectifPresent} sujets',
                    color: AppTheme.primaryGreen,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _InfoTile(
                    icon: Icons.grain_rounded,
                    label: lot.aliment,
                    value: '~${lot.rationConseilleeKg} kg / jour',
                    color: AppTheme.accentAmber,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Passages du jour (Matin / Midi / Soir)
            Row(
              children: [
                for (final p in const ['Matin', 'Midi', 'Soir'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _PassageBadge(label: p, done: lot.passagesFaits.contains(p)),
                  ),
                const Spacer(),
                if (lot.alveolesJour > 0)
                  Text(
                    '${lot.alveolesJour} alv. récoltées',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
              ],
            ),

            // Consigne sanitaire du jour si présente
            if (lot.consigneSanitaire != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFFCA28)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded, color: AppTheme.accentAmber, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        lot.consigneSanitaire!,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF5D4037)),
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
                  flex: 3,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.primaryGreen,
                      minimumSize: const Size(0, 44),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: widget.onGoToReleve,
                    icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                    label: const Text('Saisir un passage', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      foregroundColor: AppTheme.dangerRed,
                      side: const BorderSide(color: AppTheme.dangerRed, width: 1.3),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: () => _openIncidentSheet(lot),
                    icon: const Icon(Icons.report_problem_outlined, size: 17),
                    label: const Text('Incident', style: TextStyle(fontSize: 13)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openIncidentSheet(_AgentLotCardData lot) {
    String selectedType = 'Poules malades / abattues';
    final noteCtrl = TextEditingController();
    const types = [
      'Poules malades / abattues',
      'Picage inhabituel',
      'Panne abreuvoir / eau',
      'Chaleur excessive / ventilation',
      'Autre incident terrain',
    ];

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
              Text(
                'Signaler un incident • ${lot.batimentCode}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'Une alerte sera transmise immédiatement au Chef d\'Élevage.',
                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: types.map((t) {
                  final sel = selectedType == t;
                  return ChoiceChip(
                    label: Text(t),
                    selected: sel,
                    selectedColor: AppTheme.dangerRed,
                    labelStyle: TextStyle(
                      color: sel ? Colors.white : Colors.grey.shade800,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                    onSelected: (_) => setModalState(() => selectedType = t),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: noteCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Détail rapide (optionnel)',
                  hintText: 'Ex: Une dizaine de sujets abattus au fond du bâtiment',
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerRed),
                onPressed: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Alerte "$selectedType" envoyée pour ${lot.codeLot} !'),
                      backgroundColor: AppTheme.dangerRed,
                    ),
                  );
                },
                icon: const Icon(Icons.send_rounded),
                label: const Text('Envoyer l\'alerte au Chef d\'Élevage'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade700), overflow: TextOverflow.ellipsis),
                Text(value, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: color), overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PassageBadge extends StatelessWidget {
  const _PassageBadge({required this.label, required this.done});
  final String label;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: done ? AppTheme.surfaceTint : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: done ? AppTheme.primaryGreen.withValues(alpha: 0.4) : Colors.grey.shade300,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            done ? Icons.check_rounded : Icons.schedule_rounded,
            size: 13,
            color: done ? AppTheme.primaryGreen : Colors.grey.shade600,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: done ? AppTheme.primaryGreen : Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }
}

class _AgentLotCardData {
  _AgentLotCardData({
    required this.codeLot,
    required this.batimentCode,
    required this.batimentNom,
    required this.souche,
    required this.ageSemaines,
    required this.phaseLabel,
    required this.phaseColor,
    required this.effectifPresent,
    required this.aliment,
    required this.rationConseilleeKg,
    required this.passagesFaits,
    required this.alveolesJour,
    required this.consigneSanitaire,
  });

  final String codeLot;
  final String batimentCode;
  final String batimentNom;
  final String souche;
  final int ageSemaines;
  final String phaseLabel;
  final Color phaseColor;
  final int effectifPresent;
  final String aliment;
  final int rationConseilleeKg;
  final Set<String> passagesFaits;
  final int alveolesJour;
  final String? consigneSanitaire;
}
