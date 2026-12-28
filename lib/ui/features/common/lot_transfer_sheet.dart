import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/models/elevage_models.dart';

/// Modèle léger de bâtiment passé aux composants partagés de capacité / transfert.
class TransferBatimentOption {
  const TransferBatimentOption({
    required this.id,
    required this.code,
    required this.nom,
    required this.capaciteAdulte,
    required this.occupantsActuels,
    required this.statut,
  });

  final int id;
  final String code;
  final String nom;
  final int capaciteAdulte;
  final int occupantsActuels;
  final String statut;
}

/// Résultat validé par la modale de transfert avant exécution (API ou mode aperçu).
class TransferFormSubmission {
  const TransferFormSubmission({
    required this.batimentDestination,
    required this.quantite,
    required this.nouveauCodeLot,
  });

  final TransferBatimentOption batimentDestination;
  final int quantite;
  final String? nouveauCodeLot;
}

/// Sélecteur simple d'unité d'âge ("Jours" / "Semaines") lors de la création d'un lot.
class LotAgeUnitToggle extends StatelessWidget {
  const LotAgeUnitToggle({
    super.key,
    required this.isJours,
    required this.onChanged,
  });

  final bool isJours;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF4EE),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.primaryGreen.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => onChanged(true),
              borderRadius: BorderRadius.circular(11),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 11),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isJours ? AppTheme.primaryGreen : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  'Jours',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: isJours ? Colors.white : AppTheme.primaryGreen,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: () => onChanged(false),
              borderRadius: BorderRadius.circular(11),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 11),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: !isJours ? AppTheme.primaryGreen : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  'Semaines',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: !isJours ? Colors.white : AppTheme.primaryGreen,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Encadré temps réel affiché lors de la création d'un lot :
/// explique la capacité autorisée selon l'âge (<1 mois ×4, 1-2 mois ×2, 2 mois+ ×1)
/// et signale immédiatement en rouge si l'effectif saisi dépasse la limite.
class LotCapacityHintBanner extends StatelessWidget {
  const LotCapacityHintBanner({
    super.key,
    required this.batimentCode,
    required this.capaciteAdulte,
    required this.occupantsActuels,
    required this.effectifDemande,
    required this.ageSemaines,
  });

  final String batimentCode;
  final int capaciteAdulte;
  final int occupantsActuels;
  final int effectifDemande;
  final int ageSemaines;

  int get capaciteAutorisee => capaciteAutoriseeParAge(capaciteAdulte, ageSemaines);
  int get placesRestantes => (capaciteAutorisee - occupantsActuels).clamp(0, 999999);
  bool get isOverCapacity => effectifDemande > placesRestantes;

  @override
  Widget build(BuildContext context) {
    final over = isOverCapacity;
    final bg = over ? Colors.red.shade50 : AppTheme.surfaceTint;
    final border = over
        ? AppTheme.dangerRed.withValues(alpha: 0.45)
        : AppTheme.primaryGreen.withValues(alpha: 0.3);
    final fg = over ? AppTheme.dangerRed : AppTheme.primaryGreen;
    final animal = ageSemaines < 8 ? 'poussins' : 'poules';

    final String title;
    final String body;
    if (over) {
      title = 'Trop de $animal pour $batimentCode';
      body = occupantsActuels > 0
          ? 'Il reste seulement $placesRestantes places disponibles dans ce poulailler à cet âge. Réduisez le nombre ou choisissez un autre poulailler.'
          : 'À cet âge, ce poulailler peut accueillir au maximum $placesRestantes $animal. Réduisez le nombre ou utilisez un autre poulailler.';
    } else {
      title = 'Place disponible : $placesRestantes $animal';
      if (ageSemaines < 4) {
        body = 'Poussins de moins d\'1 mois. Pensez à les séparer dans un autre poulailler dès qu\'ils auront 1 mois.';
      } else if (ageSemaines < 8) {
        body = 'Entre 1 et 2 mois. À partir de 2 mois, ce poulailler ne devra pas dépasser $capaciteAdulte poules.';
      } else {
        body = 'Capacité normale du poulailler pour les poules adultes.';
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            over ? Icons.error_outline_rounded : Icons.info_outline_rounded,
            color: fg,
            size: 20,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: fg,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  body,
                  style: TextStyle(
                    fontSize: 12,
                    color: over ? AppTheme.dangerRed : Colors.grey.shade800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bandeau d'alerte affiché sur une carte de lot lorsqu'une séparation / un transfert est recommandé.
class LotSeparationAlertBanner extends StatelessWidget {
  const LotSeparationAlertBanner({
    super.key,
    required this.message,
    required this.isUrgent,
    required this.onTransferTap,
  });

  final String message;
  final bool isUrgent;
  final VoidCallback onTransferTap;

  @override
  Widget build(BuildContext context) {
    final color = isUrgent ? AppTheme.dangerRed : AppTheme.accentAmber;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(
            isUrgent ? Icons.warning_amber_rounded : Icons.schedule_rounded,
            color: color,
            size: 19,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 6),
          TextButton(
            onPressed: onTransferTap,
            style: TextButton.styleFrom(
              foregroundColor: color,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Transférer',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ouvre la modale de transfert de sujets (partiel ou total) vers un autre bâtiment.
Future<void> showLotTransferSheet({
  required BuildContext context,
  required String lotCode,
  required int sourceBatimentId,
  required String sourceBatimentCode,
  required int effectifPresent,
  required int ageSemaines,
  int? ageJours,
  required List<TransferBatimentOption> batiments,
  required Future<String?> Function(TransferFormSubmission submission) onSubmit,
}) async {
  final effectiveAgeJours = ageJours ?? (ageSemaines * 7);
  final destinations = batiments
      .where((b) => b.id != sourceBatimentId && b.statut != 'MAINTENANCE')
      .toList();

  if (destinations.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Aucun autre bâtiment disponible pour le transfert. Créez d\'abord un autre poulailler.',
        ),
        backgroundColor: AppTheme.accentAmber,
        behavior: SnackBarBehavior.floating,
      ),
    );
    return;
  }

  // Préférence au premier bâtiment LIBRE
  final freeBats = destinations.where((b) => b.statut == 'LIBRE').toList();
  TransferBatimentOption selectedDest = freeBats.isNotEmpty ? freeBats.first : destinations.first;

  final halfQty = (effectifPresent / 2).ceil().clamp(1, effectifPresent);
  final qtyCtrl = TextEditingController(text: '$halfQty');
  final codeCtrl = TextEditingController(text: '$lotCode-T1');
  bool saving = false;
  String? errorMsg;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        final qte = int.tryParse(qtyCtrl.text.trim()) ?? 0;
        final isFullTransfer = qte >= effectifPresent && effectifPresent > 0;
        final capDest = capaciteAutoriseeParAge(selectedDest.capaciteAdulte, ageSemaines);
        final placesDest = (capDest - selectedDest.occupantsActuels).clamp(0, 999999);
        final overDest = qte > placesDest;
        final invalidQty = qte < 1 || qte > effectifPresent;

        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              14,
              20,
              MediaQuery.viewInsetsOf(ctx).bottom + 24,
            ),
            child: SingleChildScrollView(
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
                    'Transférer des sujets • $lotCode',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Actuellement $effectifPresent sujet(s) dans $sourceBatimentCode • Âge : ${formatAgeLotCourt(effectiveAgeJours)}',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 14),

                  DropdownButtonFormField<int>(
                    initialValue: selectedDest.id,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Bâtiment de destination',
                      prefixIcon: Icon(Icons.home_work_outlined),
                    ),
                    items: destinations.map((b) {
                      final maxAtAge = capaciteAutoriseeParAge(b.capaciteAdulte, ageSemaines);
                      final rest = (maxAtAge - b.occupantsActuels).clamp(0, 999999);
                      return DropdownMenuItem(
                        value: b.id,
                        child: Text(
                          '${b.code} • ${b.nom} (reste $rest pl.)',
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      );
                    }).toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setModalState(() {
                        selectedDest = destinations.firstWhere((b) => b.id == v);
                        errorMsg = null;
                      });
                    },
                  ),
                  const SizedBox(height: 12),

                  // Boutons rapides : Moitié / Tout
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ActionChip(
                        avatar: const Icon(Icons.call_split_rounded, size: 16, color: AppTheme.primaryGreen),
                        label: Text('Séparer en 2 ($halfQty)'),
                        backgroundColor: AppTheme.surfaceTint,
                        onPressed: () {
                          qtyCtrl.text = '$halfQty';
                          setModalState(() => errorMsg = null);
                        },
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.drive_file_move_outlined, size: 16, color: AppTheme.infoBlue),
                        label: Text('Tout transférer ($effectifPresent)'),
                        backgroundColor: Colors.blue.shade50,
                        onPressed: () {
                          qtyCtrl.text = '$effectifPresent';
                          setModalState(() => errorMsg = null);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: qtyCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Nombre de sujets à transférer',
                      helperText: isFullTransfer
                          ? 'Transfert total : le lot entier sera déplacé vers ${selectedDest.code}.'
                          : 'Restera ${(effectifPresent - qte).clamp(0, effectifPresent)} sujet(s) dans $sourceBatimentCode.',
                      prefixIcon: const Icon(Icons.groups_outlined),
                    ),
                    onChanged: (_) => setModalState(() => errorMsg = null),
                  ),

                  if (!isFullTransfer) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: codeCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Code du nouveau lot (optionnel)',
                        hintText: 'Ex : LOT-2026-01-T1',
                        prefixIcon: Icon(Icons.tag_rounded),
                      ),
                    ),
                  ],

                  const SizedBox(height: 12),
                  LotCapacityHintBanner(
                    batimentCode: selectedDest.code,
                    capaciteAdulte: selectedDest.capaciteAdulte,
                    occupantsActuels: selectedDest.occupantsActuels,
                    effectifDemande: qte,
                    ageSemaines: ageSemaines,
                  ),

                  if (errorMsg != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        errorMsg!,
                        style: const TextStyle(
                          color: AppTheme.dangerRed,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: (saving || overDest || invalidQty)
                          ? null
                          : () async {
                              setModalState(() {
                                saving = true;
                                errorMsg = null;
                              });
                              final err = await onSubmit(
                                TransferFormSubmission(
                                  batimentDestination: selectedDest,
                                  quantite: qte,
                                  nouveauCodeLot: isFullTransfer ? null : codeCtrl.text.trim(),
                                ),
                              );
                              if (!ctx.mounted) return;
                              if (err != null) {
                                setModalState(() {
                                  saving = false;
                                  errorMsg = err;
                                });
                              } else {
                                Navigator.pop(ctx);
                              }
                            },
                      icon: const Icon(Icons.swap_horiz_rounded),
                      label: Text(
                        saving
                            ? 'Transfert en cours...'
                            : isFullTransfer
                                ? 'Déplacer tout le lot vers ${selectedDest.code}'
                                : 'Transférer $qte sujet(s) vers ${selectedDest.code}',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
