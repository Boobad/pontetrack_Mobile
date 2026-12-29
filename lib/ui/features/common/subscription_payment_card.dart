import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/models/auth_models.dart';

/// Coordonnées officielles de paiement & support PonteTrack (Mali).
class PonteTrackSupportConfig {
  const PonteTrackSupportConfig._();

  static const String displayPhone = '+223 74 30 95 64';
  static const String copyNumber = '74309564';
  static const String whatsappDigits = '22374309564';

  static String formatFcfa(double amount) {
    final s = amount.round().toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final pos = s.length - i;
      buf.write(s[i]);
      if (pos > 1 && pos % 3 == 1) buf.write(' ');
    }
    return '${buf.toString()} FCFA';
  }

  static Future<void> copyPaymentNumber(BuildContext context) async {
    await Clipboard.setData(const ClipboardData(text: copyNumber));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Numéro 74 30 95 64 copié !'),
        backgroundColor: AppTheme.primaryGreen,
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
  }

  static Future<void> openWhatsAppProof(BuildContext context, FermeResume ferme) async {
    final montant = formatFcfa(ferme.montantMensuelAbonnement);
    final msg = 'Bonjour PonteTrack, je viens d\'effectuer le paiement pour renouveler '
        'l\'abonnement de la ferme "${ferme.nom}" ($montant / mois). '
        'Voici ma capture / référence de transaction :';
    final uri = Uri.parse(
      'https://wa.me/$whatsappDigits?text=${Uri.encodeComponent(msg)}',
    );
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible d\'ouvrir WhatsApp. Envoyez votre preuve au +223 74 30 95 64.'),
          backgroundColor: AppTheme.dangerRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}

/// Carte compacte affichant le numéro Orange Money / Wave avec boutons Copier & WhatsApp.
class SubscriptionPaymentChannelsCard extends StatelessWidget {
  const SubscriptionPaymentChannelsCard({
    super.key,
    required this.ferme,
  });

  final FermeResume ferme;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.primaryGreen.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Orange Money',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFE65100),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F7FA),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Wave',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF00838F),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Numéro de paiement',
                      style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      PonteTrackSupportConfig.displayPhone,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.3,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.surfaceTint,
                  foregroundColor: AppTheme.primaryGreen,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  minimumSize: Size.zero,
                ),
                onPressed: () => PonteTrackSupportConfig.copyPaymentNumber(context),
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: const Text('Copier', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF25D366),
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 46),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () => PonteTrackSupportConfig.openWhatsAppProof(context, ferme),
            icon: const Icon(Icons.chat_rounded, size: 19),
            label: const Text(
              'Envoyer la preuve sur WhatsApp',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet d'aide au renouvellement ouverte lorsqu'on touche le bandeau J-5 / Grâce.
Future<void> showSubscriptionPaymentSheet(BuildContext context, FermeResume ferme) {
  final montant = PonteTrackSupportConfig.formatFcfa(ferme.montantMensuelAbonnement);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFFF6F9F6),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
            const Text(
              'Renouveler mon abonnement',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            Text(
              '${ferme.nom} • $montant / mois',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryGreen,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              '1. Envoyez le montant sur notre numéro Orange Money ou Wave ci-dessous.\n'
              '2. Appuyez sur « Envoyer la preuve sur WhatsApp » pour activer immédiatement votre mois.',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade800, height: 1.45),
            ),
            const SizedBox(height: 16),
            SubscriptionPaymentChannelsCard(ferme: ferme),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Fermer'),
            ),
          ],
        ),
      ),
    ),
  );
}
