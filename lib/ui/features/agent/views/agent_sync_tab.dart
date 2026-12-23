import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';

/// Page 3 de l'Agent Terrain : File de synchronisation & Historique Hors-Ligne.
/// Permet de visualiser les passages enregistrés localement en attente d'envoi (EN_ATTENTE),
/// de lancer la synchronisation vers le serveur dès le retour du réseau, et de consulter
/// l'historique des relevés déjà synchronisés (SYNCHRONISE).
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

enum _SyncItemStatus { enAttente, synchronise }

class _AgentSyncTabState extends State<AgentSyncTab> {
  bool _simulateOffline = false;
  bool _isSyncing = false;
  String _selectedFilter = 'TOUS'; // TOUS | EN_ATTENTE | SYNCHRONISE
  String _lastSyncLabel = 'Aujourd\'hui à 08:15';

  final List<_SyncReleveItem> _items = [
    _SyncReleveItem(
      clientUuid: '9f4a2e18-8c21-4b90-a11d-3c8e210a4412',
      lotCode: 'LOT-2026-01',
      batiment: 'BAT-A • Nord A',
      passage: 'Midi',
      dateHeure: 'Aujourd\'hui • 13:12',
      alveoles: 18,
      unitesExtra: 6,
      felesCasses: 2,
      sales: 1,
      petits: 2,
      alimentKg: 80,
      morts: 0,
      motifMortalite: null,
      status: _SyncItemStatus.enAttente,
    ),
    _SyncReleveItem(
      clientUuid: '3d7b90c4-1e04-46c2-98f1-7a6209bc109f',
      lotCode: 'LOT-2026-02',
      batiment: 'BAT-B • Est B',
      passage: 'Matin',
      dateHeure: 'Aujourd\'hui • 08:42',
      alveoles: 20,
      unitesExtra: 0,
      felesCasses: 1,
      sales: 2,
      petits: 1,
      alimentKg: 85,
      morts: 1,
      motifMortalite: 'CHALEUR',
      status: _SyncItemStatus.enAttente,
    ),
    _SyncReleveItem(
      clientUuid: 'a12c6b77-5f10-4a33-8e92-0b4d12ef9831',
      lotCode: 'LOT-2026-01',
      batiment: 'BAT-A • Nord A',
      passage: 'Matin',
      dateHeure: 'Aujourd\'hui • 07:55',
      alveoles: 24,
      unitesExtra: 0,
      felesCasses: 2,
      sales: 1,
      petits: 3,
      alimentKg: 90,
      morts: 1,
      motifMortalite: 'NATURELLE',
      status: _SyncItemStatus.synchronise,
      syncedAt: '08:15',
    ),
    _SyncReleveItem(
      clientUuid: 'c78e41f0-22b9-4d88-b45a-119c87a3d204',
      lotCode: 'LOT-2026-03',
      batiment: 'BAT-C • Poussinière',
      passage: 'Matin',
      dateHeure: 'Aujourd\'hui • 08:04',
      alveoles: 0,
      unitesExtra: 0,
      felesCasses: 0,
      sales: 0,
      petits: 0,
      alimentKg: 65,
      morts: 0,
      motifMortalite: null,
      status: _SyncItemStatus.synchronise,
      syncedAt: '08:15',
    ),
    _SyncReleveItem(
      clientUuid: 'f05d88a2-99e1-4c71-801b-5e44c92a77b8',
      lotCode: 'LOT-2026-01',
      batiment: 'BAT-A • Nord A',
      passage: 'Soir',
      dateHeure: 'Hier • 17:40',
      alveoles: 14,
      unitesExtra: 12,
      felesCasses: 1,
      sales: 0,
      petits: 1,
      alimentKg: 0,
      morts: 0,
      motifMortalite: null,
      status: _SyncItemStatus.synchronise,
      syncedAt: 'Hier 17:42',
    ),
  ];

  bool get _effectiveOnline => widget.isOnline && !_simulateOffline;

  List<_SyncReleveItem> get _pendingItems =>
      _items.where((e) => e.status == _SyncItemStatus.enAttente).toList();

  List<_SyncReleveItem> get _syncedItems =>
      _items.where((e) => e.status == _SyncItemStatus.synchronise).toList();

  List<_SyncReleveItem> get _filteredItems {
    return switch (_selectedFilter) {
      'EN_ATTENTE' => _pendingItems,
      'SYNCHRONISE' => _syncedItems,
      _ => _items,
    };
  }

  Future<void> _runSyncNow() async {
    if (!_effectiveOnline || _pendingItems.isEmpty || _isSyncing) return;

    setState(() => _isSyncing = true);
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;

    final now = TimeOfDay.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    final syncedCount = _pendingItems.length;

    setState(() {
      for (var i = 0; i < _items.length; i++) {
        if (_items[i].status == _SyncItemStatus.enAttente) {
          _items[i] = _items[i].copyWith(
            status: _SyncItemStatus.synchronise,
            syncedAt: '$hh:$mm',
          );
        }
      }
      _lastSyncLabel = 'À l\'instant ($hh:$mm)';
      _isSyncing = false;
    });

    widget.onSyncCompleted();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$syncedCount passage(s) synchronisé(s) avec succès (sans doublon).'),
        backgroundColor: AppTheme.primaryGreen,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _confirmDeletePending(_SyncReleveItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer ce passage local ?'),
        content: Text(
          'Le passage ${item.passage} (${item.lotCode}) n\'a pas encore été envoyé au serveur. '
          'Voulez-vous le retirer définitivement de la file locale ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.dangerRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() {
        _items.removeWhere((e) => e.clientUuid == item.clientUuid);
      });
      if (_pendingItems.isEmpty) {
        widget.onSyncCompleted();
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Passage retiré de la file locale.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _openItemDetails(_SyncReleveItem item) {
    final isPending = item.status == _SyncItemStatus.enAttente;
    final totalOeufs = item.alveoles * 30 + item.unitesExtra;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${item.lotCode} • Passage ${item.passage}',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${item.batiment} • ${item.dateHeure}',
                          style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                        ),
                      ],
                    ),
                  ),
                  _StatusBadge(status: item.status),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F8F5),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    _DetailRow(
                      label: 'Œufs commercialisables',
                      value: '${item.alveoles} alv. + ${item.unitesExtra} u ($totalOeufs œufs)',
                    ),
                    const Divider(height: 16),
                    _DetailRow(
                      label: 'Tri (Fêlés / Sales / Petits)',
                      value: '${item.felesCasses} / ${item.sales} / ${item.petits}',
                    ),
                    const Divider(height: 16),
                    _DetailRow(
                      label: 'Aliment distribué',
                      value: '${item.alimentKg.toStringAsFixed(0)} kg',
                    ),
                    const Divider(height: 16),
                    _DetailRow(
                      label: 'Mortalité',
                      value: item.morts == 0
                          ? '0 sujet'
                          : '${item.morts} sujet(s) (${item.motifMortalite ?? "Autre"})',
                      valueColor: item.morts > 0 ? AppTheme.dangerRed : null,
                    ),
                    const Divider(height: 16),
                    _DetailRow(
                      label: 'Identifiant anti-doublon',
                      value: item.shortUuid,
                      isMonospace: true,
                    ),
                    if (!isPending && item.syncedAt != null) ...[
                      const Divider(height: 16),
                      _DetailRow(
                        label: 'Synchronisé à',
                        value: item.syncedAt!,
                        valueColor: AppTheme.primaryGreen,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  if (isPending) ...[
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.dangerRed,
                          side: const BorderSide(color: AppTheme.dangerRed),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _confirmDeletePending(item);
                        },
                        icon: const Icon(Icons.delete_outline_rounded, size: 18),
                        label: const Text('Supprimer'),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Fermer'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = _pendingItems.length;
    final syncedCount = _syncedItems.length;
    final online = _effectiveOnline;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        // Carte principale d'état réseau & synchronisation
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: online
                  ? [AppTheme.primaryGreen, AppTheme.primaryLight]
                  : [const Color(0xFF9A5B00), AppTheme.accentAmber],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: (online ? AppTheme.primaryGreen : AppTheme.accentAmber)
                    .withValues(alpha: 0.28),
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
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      online ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          online ? 'Connexion active' : 'Mode Hors-Ligne',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          online
                              ? 'Dernière synchro : $_lastSyncLabel'
                              : 'Vos passages sont enregistrés en sécurité sur ce téléphone',
                          style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _HeroStatBox(
                      label: 'En attente',
                      value: '$pendingCount',
                      icon: Icons.schedule_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _HeroStatBox(
                      label: 'Synchronisés',
                      value: '$syncedCount',
                      icon: Icons.check_circle_outline_rounded,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (_isSyncing) ...[
                const ClipRRect(
                  borderRadius: BorderRadius.all(Radius.circular(8)),
                  child: LinearProgressIndicator(
                    minHeight: 6,
                    backgroundColor: Colors.white24,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: online ? AppTheme.primaryGreen : AppTheme.accentAmber,
                    disabledBackgroundColor: Colors.white.withValues(alpha: 0.35),
                    disabledForegroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: (online && pendingCount > 0 && !_isSyncing) ? _runSyncNow : null,
                  icon: _isSyncing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        )
                      : Icon(
                          pendingCount == 0
                              ? Icons.verified_rounded
                              : (online ? Icons.sync_rounded : Icons.wifi_off_rounded),
                        ),
                  label: Text(
                    _isSyncing
                        ? 'Envoi sécurisé en cours...'
                        : pendingCount == 0
                            ? 'Tout est à jour'
                            : online
                                ? 'Synchroniser maintenant ($pendingCount)'
                                : 'En attente du retour réseau ($pendingCount)',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Interrupteur de démonstration UI (permet de tester l'état hors-ligne en 1 clic)
        Card(
          margin: EdgeInsets.zero,
          child: SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            secondary: Icon(
              _simulateOffline ? Icons.signal_wifi_off_rounded : Icons.wifi_rounded,
              color: _simulateOffline ? AppTheme.accentAmber : AppTheme.primaryGreen,
            ),
            title: const Text(
              'Simuler une coupure réseau (Aperçu UI)',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              _simulateOffline
                  ? 'Réseau simulé coupé : les relevés restent en file locale.'
                  : 'Activez pour visualiser le comportement en zone blanche.',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            activeThumbColor: AppTheme.accentAmber,
            activeTrackColor: AppTheme.accentAmber.withValues(alpha: 0.35),
            value: _simulateOffline,
            onChanged: (v) => setState(() => _simulateOffline = v),
          ),
        ),

        const SizedBox(height: 16),

        // Filtres rapides
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterChip(
                label: 'Tous (${_items.length})',
                selected: _selectedFilter == 'TOUS',
                onTap: () => setState(() => _selectedFilter = 'TOUS'),
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: 'En attente ($pendingCount)',
                selected: _selectedFilter == 'EN_ATTENTE',
                accentColor: AppTheme.accentAmber,
                onTap: () => setState(() => _selectedFilter = 'EN_ATTENTE'),
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: 'Synchronisés ($syncedCount)',
                selected: _selectedFilter == 'SYNCHRONISE',
                accentColor: AppTheme.primaryGreen,
                onTap: () => setState(() => _selectedFilter = 'SYNCHRONISE'),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        if (_filteredItems.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppTheme.surfaceTint,
                    child: const Icon(
                      Icons.cloud_done_rounded,
                      color: AppTheme.primaryGreen,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Aucun passage en attente',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tous vos relevés de récolte ont déjà été transmis au serveur.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: widget.onGoToReleve,
                    icon: const Icon(Icons.add_circle_outline_rounded),
                    label: const Text('Nouveau passage'),
                  ),
                ],
              ),
            ),
          )
        else
          for (final item in _filteredItems) ...[
            _SyncItemCard(
              item: item,
              onTap: () => _openItemDetails(item),
              onDelete: item.status == _SyncItemStatus.enAttente
                  ? () => _confirmDeletePending(item)
                  : null,
            ),
            const SizedBox(height: 10),
          ],

        const SizedBox(height: 8),

        // Encadré pédagogique Anti-doublon Offline-First
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.surfaceTint,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.primaryGreen.withValues(alpha: 0.2)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.verified_user_outlined, color: AppTheme.primaryGreen, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Protection anti-doublon garantie',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Chaque passage reçoit un identifiant unique (UUID) sur le téléphone. '
                      'Même si la connexion coupe pendant l\'envoi, vos alvéoles ne seront jamais comptées en double.',
                      style: TextStyle(fontSize: 12.2, color: Colors.grey.shade800, height: 1.35),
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
}

class _HeroStatBox extends StatelessWidget {
  const _HeroStatBox({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 22),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  height: 1.05,
                ),
              ),
              Text(
                label,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.accentColor = AppTheme.primaryGreen,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? accentColor : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected ? accentColor : Colors.grey.shade300,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : Colors.grey.shade800,
          ),
        ),
      ),
    );
  }
}

class _SyncItemCard extends StatelessWidget {
  const _SyncItemCard({
    required this.item,
    required this.onTap,
    this.onDelete,
  });

  final _SyncReleveItem item;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final isPending = item.status == _SyncItemStatus.enAttente;

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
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
                      color: isPending
                          ? AppTheme.accentAmber.withValues(alpha: 0.14)
                          : AppTheme.primaryGreen.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      isPending ? Icons.cloud_upload_outlined : Icons.cloud_done_outlined,
                      color: isPending ? AppTheme.accentAmber : AppTheme.primaryGreen,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              item.lotCode,
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                item.passage,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.grey.shade800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${item.batiment} • ${item.dateHeure}',
                          style: TextStyle(fontSize: 12.2, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                  _StatusBadge(status: item.status),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _MiniMetricPill(
                    icon: Icons.egg_outlined,
                    label: item.unitesExtra > 0
                        ? '${item.alveoles} alv. + ${item.unitesExtra} u'
                        : '${item.alveoles} alvéoles',
                    color: AppTheme.primaryGreen,
                  ),
                  _MiniMetricPill(
                    icon: Icons.grain_rounded,
                    label: '${item.alimentKg.toStringAsFixed(0)} kg aliment',
                    color: AppTheme.infoBlue,
                  ),
                  if (item.morts > 0)
                    _MiniMetricPill(
                      icon: Icons.warning_amber_rounded,
                      label: '${item.morts} mort(s)',
                      color: AppTheme.dangerRed,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(Icons.fingerprint_rounded, size: 14, color: Colors.grey.shade500),
                  const SizedBox(width: 4),
                  Text(
                    'UUID: ${item.shortUuid}',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Colors.grey.shade600,
                      fontFamily: 'monospace',
                    ),
                  ),
                  const Spacer(),
                  if (onDelete != null)
                    InkWell(
                      onTap: onDelete,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        child: Row(
                          children: const [
                            Icon(Icons.delete_outline_rounded, size: 16, color: AppTheme.dangerRed),
                            SizedBox(width: 3),
                            Text(
                              'Retirer',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.dangerRed,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else if (item.syncedAt != null)
                    Text(
                      'Envoyé ${item.syncedAt}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade600,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final _SyncItemStatus status;

  @override
  Widget build(BuildContext context) {
    final isPending = status == _SyncItemStatus.enAttente;
    final color = isPending ? AppTheme.accentAmber : AppTheme.primaryGreen;
    final label = isPending ? 'En attente' : 'Synchronisé';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _MiniMetricPill extends StatelessWidget {
  const _MiniMetricPill({
    required this.icon,
    required this.label,
    required this.color,
  });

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
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.isMonospace = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool isMonospace;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: valueColor ?? Colors.black87,
            fontFamily: isMonospace ? 'monospace' : null,
          ),
        ),
      ],
    );
  }
}

class _SyncReleveItem {
  const _SyncReleveItem({
    required this.clientUuid,
    required this.lotCode,
    required this.batiment,
    required this.passage,
    required this.dateHeure,
    required this.alveoles,
    required this.unitesExtra,
    required this.felesCasses,
    required this.sales,
    required this.petits,
    required this.alimentKg,
    required this.morts,
    required this.motifMortalite,
    required this.status,
    this.syncedAt,
  });

  final String clientUuid;
  final String lotCode;
  final String batiment;
  final String passage;
  final String dateHeure;
  final int alveoles;
  final int unitesExtra;
  final int felesCasses;
  final int sales;
  final int petits;
  final double alimentKg;
  final int morts;
  final String? motifMortalite;
  final _SyncItemStatus status;
  final String? syncedAt;

  String get shortUuid => '${clientUuid.substring(0, 8)}…${clientUuid.substring(clientUuid.length - 4)}';

  _SyncReleveItem copyWith({
    _SyncItemStatus? status,
    String? syncedAt,
  }) {
    return _SyncReleveItem(
      clientUuid: clientUuid,
      lotCode: lotCode,
      batiment: batiment,
      passage: passage,
      dateHeure: dateHeure,
      alveoles: alveoles,
      unitesExtra: unitesExtra,
      felesCasses: felesCasses,
      sales: sales,
      petits: petits,
      alimentKg: alimentKg,
      morts: morts,
      motifMortalite: motifMortalite,
      status: status ?? this.status,
      syncedAt: syncedAt ?? this.syncedAt,
    );
  }
}
