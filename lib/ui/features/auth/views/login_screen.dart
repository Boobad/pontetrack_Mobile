import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../data/services/connectivity_service.dart';
import '../../../../domain/models/auth_models.dart';
import '../view_models/auth_view_model.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await context.read<AuthViewModel>().login(
          email: _emailController.text.trim(),
          motDePasse: _passwordController.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final authVm = context.watch<AuthViewModel>();
    final isOnline = context.watch<ConnectivityService>().isOnline;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: IconButton.filledTonal(
                        tooltip: 'Adresse du serveur API',
                        style: IconButton.styleFrom(
                          backgroundColor: AppTheme.surfaceTint,
                          foregroundColor: AppTheme.primaryGreen,
                        ),
                        onPressed: () => _showServerConfigDialog(context, authVm),
                        icon: const Icon(Icons.settings_ethernet_rounded, size: 20),
                      ),
                    ),
                    Center(
                      child: Container(
                        width: 112,
                        height: 112,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(26),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primaryGreen.withValues(alpha: 0.14),
                              blurRadius: 18,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Image.asset(
                          'assets/images/logo_pontetrack_icon.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    RichText(
                      textAlign: TextAlign.center,
                      text: const TextSpan(
                        style: TextStyle(
                          fontSize: 29,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.4,
                        ),
                        children: [
                          TextSpan(
                            text: 'Ponte',
                            style: TextStyle(color: AppTheme.primaryGreen),
                          ),
                          TextSpan(
                            text: 'Track',
                            style: TextStyle(color: Color(0xFF18A922)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Gestion d\'élevage avicole & commercialisation d\'œufs',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (!isOnline)
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.orange.shade300),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.wifi_off, color: AppTheme.accentAmber),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Mode hors-ligne détecté. Une connexion est requise pour la première connexion.',
                                style: TextStyle(fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (authVm.errorMessage != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.red.shade300),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline, color: AppTheme.dangerRed),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                authVm.errorMessage!,
                                style: const TextStyle(
                                  color: AppTheme.dangerRed,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autocorrect: false,
                              onChanged: (_) => authVm.clearError(),
                              decoration: const InputDecoration(
                                labelText: 'Adresse email',
                                hintText: 'exemple@maferme.com',
                                prefixIcon: Icon(Icons.email_outlined),
                              ),
                              validator: (val) {
                                final v = val?.trim() ?? '';
                                if (v.isEmpty) return 'Veuillez saisir votre email.';
                                if (!v.contains('@')) return 'Format d\'email invalide.';
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _submit(),
                              onChanged: (_) => authVm.clearError(),
                              decoration: InputDecoration(
                                labelText: 'Mot de passe',
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  onPressed: () =>
                                      setState(() => _obscurePassword = !_obscurePassword),
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                ),
                              ),
                              validator: (val) {
                                if (val == null || val.isEmpty) {
                                  return 'Veuillez saisir votre mot de passe.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 24),
                            ElevatedButton(
                              onPressed: authVm.isLoading ? null : _submit,
                              child: authVm.isLoading
                                  ? const SizedBox(
                                      height: 22,
                                      width: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text('Se connecter'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Application terrain réservée aux équipes de ferme\n(Propriétaire, Chef d\'Élevage, Agent Terrain, Commercial)',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => _showRolePreviewSheet(context, authVm),
                      icon: const Icon(Icons.visibility_rounded, size: 19),
                      label: const Text('Aperçu UI par rôle (sans serveur)'),
                    ),
                    const SizedBox(height: 6),
                    TextButton.icon(
                      onPressed: () => authVm.replayOnboarding(),
                      icon: const Icon(Icons.auto_stories_outlined, size: 17),
                      label: const Text('Revoir la présentation'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.primaryGreen,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showRolePreviewSheet(BuildContext context, AuthViewModel authVm) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Choisir un espace à prévisualiser',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              _rolePreviewTile(
                ctx,
                authVm,
                UserRole.proprietaire,
                Icons.dashboard_rounded,
                AppTheme.primaryGreen,
                'Accueil, Poulaillers, Stocks, Ventes, Équipe',
              ),
              _rolePreviewTile(
                ctx,
                authVm,
                UserRole.agentTerrain,
                Icons.edit_note_rounded,
                AppTheme.accentAmber,
                'Ramassage guidé 3 étapes, Poulaillers, Envois',
              ),
              _rolePreviewTile(
                ctx,
                authVm,
                UserRole.chefElevage,
                Icons.vaccines_rounded,
                AppTheme.infoBlue,
                'Accueil, Bandes, Ramassages, Vaccins, Stocks & Mélanges',
              ),
              _rolePreviewTile(
                ctx,
                authVm,
                UserRole.commercial,
                Icons.point_of_sale_rounded,
                AppTheme.purpleCommercial,
                'Ventes alvéoles, Clients, Impayés, Stock Œufs',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showServerConfigDialog(BuildContext context, AuthViewModel authVm) async {
    final currentUrl = await authVm.getServerUrl();
    if (!context.mounted) return;
    final ctrl = TextEditingController(text: currentUrl);

    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Adresse du serveur API'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Émulateur Android : http://10.0.2.2:8080\nTéléphone Wi-Fi : http://192.168.x.x:8080',
              style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'URL du serveur Spring Boot',
                hintText: 'http://10.0.2.2:8080',
                prefixIcon: Icon(Icons.dns_outlined),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );

    if (saved != null && saved.isNotEmpty && context.mounted) {
      await authVm.updateServerUrl(saved);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Serveur API configuré : $saved'),
          backgroundColor: AppTheme.primaryGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _rolePreviewTile(
    BuildContext ctx,
    AuthViewModel authVm,
    UserRole role,
    IconData icon,
    Color color,
    String subtitle,
  ) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.14),
        child: Icon(icon, color: color),
      ),
      title: Text(role.label, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12.5)),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () {
        Navigator.pop(ctx);
        authVm.enterUiPreviewMode(role);
      },
    );
  }
}
