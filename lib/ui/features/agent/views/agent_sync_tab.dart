import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/success_popup.dart';
import '../../../../data/repositories/elevage_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../../domain/models/elevage_models.dart';
import '../../auth/view_models/auth_view_model.dart';

/// Page 3 de l'Agent de Terrain : Mes Envois (zéro jargon technique).
/// Montre simplement ce qui est gardé sur le téléphone ("À envoyer") et ce qui est
/// déjà arrivé au bureau ("Bien envoyé ✓"), avec un seul gros bouton pour tout envoyer.
class AgentSyncTab extends StatefulWidget {
  const AgentSyncTab({
    super.key,
    required this.isOnline,
    required this.onSyncCompleted,
    required this.onGoToReleve,
  });

  final bool isOnline;
  final VoidCallback onSyncCompleted;
  final VoidCallback onGoToReleve;

  @override
  State<AgentSyncTab> createState() => _AgentSyncTabState();
}

class _AgentSyncTabState extends State<AgentSyncTab> {
  bool _isLoading = false;
  bool _isSending = false;

  final List<_EnvoiItem> _items = [
    const _EnvoiItem(
      id: '1',
      poulailler: 'Poulailler Nord A',
      moment: 'Midi',
      heure: 'Aujourd\'hui • 13:12',
      alveoles: 18,
      alimentKg: 50,
      mortes: 0,
      envoye: false,
    ),
    const _EnvoiItem(
      id: '2',
      poulailler: 'Poulailler Est B',
      moment: 'Matin',
      heure: 'Aujourd\'hui • 08:42',
      alveoles: 20,
      alimentKg: 100,
      mortes: 1,
      envoye: false,
    ),
    const _EnvoiItem(
      id: '3',
      poulailler: 'Poulailler Nord A',
      moment: 'Matin',
      heure: 'Aujourd\'hui • 07:55',
      alveoles: 24,
      alimentKg: 100,
      mortes: 1,
      envoye: true,
    ),
    const _EnvoiItem(
      id: '4',
      poulailler: 'Poussinière C',
      moment: 'Matin',
      heure: 'Aujourd\'hui • 08:04',
      alveoles: 0,
      alimentKg: 50,
      mortes: 0,
      envoye: true,
    ),
  ];

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadRealRecords);
  }

  Future<void> _loadRealRecords() async {
    final authVm = context.read<AuthViewModel>();
    if (authVm.isPreviewMode) return;
    final fermeId = authVm.activeFerme?.id;
    if (fermeId == null) return;

    setState(() => _isLoading = true);
    final records = await context.read<ElevageRepository>().getLocalReleves(fermeId);
    if (!mounted) return;
    setState(() {
      _items
        ..clear()
        ..addAll(records.map(_fromRecord));
      _isLoading = false;
    });
  }

  _EnvoiItem _fromRecord(OfflineReleveRecord r) {
    String heure = formatIsoDateFr(r.dateReleve);
    final parsed = DateTime.tryParse(r.dateSaisieLocale)?.toLocal();
    if (parsed != null) {
      final hh = parsed.hour.toString().padLeft(2, '0');
      final mm = parsed.minute.toString().padLeft(2, '0');
      final isToday = r.dateReleve == todayIsoDate();
      heure = '${isToday ? "Aujourd'hui" : formatIsoDateFr(r.dateReleve)} • $hh:$mm';
    }
    return _EnvoiItem(
      id: r.clientUuid,
      poulailler: r.codeLot,
      moment: r.passageLabel,
      heure: heure,
      alveoles: r.alveolesCommercialisables,
      alimentKg: r.quantiteAlimentKg.round(),
      mortes: r.nbMorts,
      envoye: r.isSynced,
      erreur: r.erreurSync,
    );
  }

  int get _pendingCount => _items.where((e) => !e.envoye).length;

  Future<void> _sendAllNow() async {
    if (!widget.isOnline || _pendingCount == 0 || _isSending) return;
    final authVm = context.read<AuthViewModel>();

    if (authVm.isPreviewMode) {
      setState(() => _isSending = true);
      await Future<void>.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;

      final count = _pendingCount;
      setState(() {
        for (var i = 0; i < _items.length; i++) {
          if (!_items[i].envoye) {
            _items[i] = _items[i].copyWith(envoye: true);
          }
        }
        _isSending = false;
      });
      widget.onSyncCompleted();

      showSuccessPopup(
        context,
        title: 'Envoi réussi !',
        subtitle: 'Tous tes ramassages sont arrivés au bureau.',
        highlight: '$count ramassage(s) envoyé(s)',
        icon: Icons.cloud_done_rounded,
      );
      return;
    }

    final fermeId = authVm.activeFerme?.id;
    if (fermeId == null) return;
    setState(() => _isSending = true);
    try {
      final result = await context.read<ElevageRepository>().syncPendingReleves(fermeId);
      await _loadRealRecords();
      widget.onSyncCompleted();
      if (!mounted) return;

      final okCount = result.synchronises + result.dejaExistants;
      showSuccessPopup(
        context,
        title: result.erreurs == 0 ? 'Envoi réussi !' : 'Envoi partiel',
        subtitle: result.erreurs == 0
            ? 'Tous tes ramassages sont arrivés au bureau.'
            : '${result.erreurs} ramassage(s) n\'ont pas pu être envoyés (voir le détail).',
        highlight: '$okCount ramassage(s) envoyé(s)',
        icon: Icons.cloud_done_rounded,
        color: result.erreurs == 0 ? AppTheme.primaryGreen : AppTheme.accentAmber,
      );
    } on ApiFailure catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppTheme.dangerRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _deleteLocal(_EnvoiItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer ce ramassage ?'),
        content: Text('Voulez-vous effacer ${item.poulailler} (${item.moment}) ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Non')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.dangerRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Oui, supprimer'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      final authVm = context.read<AuthViewModel>();
      if (!authVm.isPreviewMode) {
        await context.read<ElevageRepository>().deleteLocalReleve(item.id);
      }
      if (!mounted) return;
      setState(() => _items.removeWhere((e) => e.id == item.id));
      widget.onSyncCompleted();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final pending = _pendingCount;
    final online = widget.isOnline;

    return RefreshIndicator(
      onRefresh: _loadRealRecords,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
        // Grosse carte simple d'état d'envoi
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: pending == 0
                  ? [AppTheme.primaryGreen, AppTheme.primaryLight]
                  : online
                      ? [AppTheme.primaryGreen, AppTheme.primaryLight]
                      : [const Color(0xFFB45309), AppTheme.accentAmber],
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      pending == 0
                          ? Icons.cloud_done_rounded
                          : (online ? Icons.cloud_upload_rounded : Icons.wifi_off_rounded),
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pending == 0
                              ? 'Tout est bien envoyé !'
                              : '$pending ramassage(s) à envoyer',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          online
                              ? 'Internet disponible'
                              : 'Pas d\'internet — gardé en sécurité ici',
                          style: const TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppTheme.primaryGreen,
                    disabledBackgroundColor: Colors.white.withValues(alpha: 0.35),
                    disabledForegroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: (online && pending > 0 && !_isSending) ? _sendAllNow : null,
                  icon: _isSending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        )
                      : Icon(pending == 0 ? Icons.check_circle_rounded : Icons.send_rounded),
                  label: Text(
                    _isSending
                        ? 'Envoi en cours...'
                        : pending == 0
                            ? 'Tout est à jour ✓'
                            : online
                                ? 'Envoyer maintenant ($pending)'
                                : 'En attente d\'internet',
                    style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        const Text(
          'Mes derniers ramassages',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),

        if (_items.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(Icons.inbox_outlined, size: 42, color: Colors.grey.shade400),
                  const SizedBox(height: 8),
                  const Text(
                    'Aucun ramassage enregistré ici',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: widget.onGoToReleve,
                    icon: const Icon(Icons.add_circle_outline_rounded),
                    label: const Text('Faire un ramassage'),
                  ),
                ],
              ),
            ),
          ),

        for (final item in _items) ...[
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        item.envoye ? Icons.check_circle_rounded : Icons.schedule_rounded,
                        color: item.envoye ? AppTheme.primaryGreen : AppTheme.accentAmber,
                        size: 24,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${item.poulailler} • ${item.moment}',
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                            ),
                            Text(
                              item.heure,
                              style: TextStyle(fontSize: 12.2, color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: (item.envoye ? AppTheme.primaryGreen : AppTheme.accentAmber)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(
                          item.envoye ? 'Envoyé ✓' : 'À envoyer',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: item.envoye ? AppTheme.primaryGreen : AppTheme.accentAmber,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (item.erreur != null && item.erreur!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        item.erreur!,
                        style: const TextStyle(fontSize: 12, color: AppTheme.dangerRed),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _MiniTag(
                        icon: Icons.egg_outlined,
                        label: '${item.alveoles} alv.',
                        color: AppTheme.primaryGreen,
                      ),
                      const SizedBox(width: 8),
                      _MiniTag(
                        icon: Icons.grain_rounded,
                        label: '${item.alimentKg} kg',
                        color: AppTheme.infoBlue,
                      ),
                      if (item.mortes > 0) ...[
                        const SizedBox(width: 8),
                        _MiniTag(
                          icon: Icons.warning_amber_rounded,
                          label: '${item.mortes} morte(s)',
                          color: AppTheme.dangerRed,
                        ),
                      ],
                      const Spacer(),
                      if (!item.envoye)
                        IconButton(
                          tooltip: 'Supprimer',
                          onPressed: () => _deleteLocal(item),
                          icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.dangerRed),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  const _MiniTag({required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 12.2, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }
}

class _EnvoiItem {
  const _EnvoiItem({
    required this.id,
    required this.poulailler,
    required this.moment,
    required this.heure,
    required this.alveoles,
    required this.alimentKg,
    required this.mortes,
    required this.envoye,
    this.erreur,
  });

  final String id;
  final String poulailler;
  final String moment;
  final String heure;
  final int alveoles;
  final int alimentKg;
  final int mortes;
  final bool envoye;
  final String? erreur;

  _EnvoiItem copyWith({bool? envoye, String? erreur}) {
    return _EnvoiItem(
      id: id,
      poulailler: poulailler,
      moment: moment,
      heure: heure,
      alveoles: alveoles,
      alimentKg: alimentKg,
      mortes: mortes,
      envoye: envoye ?? this.envoye,
      erreur: erreur ?? this.erreur,
    );
  }
}
