import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../view_models/auth_view_model.dart';

class FarmSelectionScreen extends StatelessWidget {
  const FarmSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authVm = context.watch<AuthViewModel>();
    final user = authVm.user;
    final fermes = user?.fermes ?? const [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Choisir une ferme'),
        actions: [
          IconButton(
            tooltip: 'Se déconnecter',
            icon: const Icon(Icons.logout),
            onPressed: () => authVm.logout(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Bonjour ${user?.nomComplet ?? ""}',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'Sélectionnez la ferme sur laquelle vous souhaitez travailler :',
            style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
          ),
          const SizedBox(height: 20),
          for (final ferme in fermes)
            Card(
              margin: const EdgeInsets.only(bottom: 14),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                leading: CircleAvatar(
                  radius: 24,
                  backgroundColor: AppTheme.surfaceTint,
                  child: const Icon(Icons.agriculture, color: AppTheme.primaryGreen, size: 26),
                ),
                title: Text(
                  ferme.nom,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                subtitle: Text(ferme.localisation ?? 'Ferme active'),
                trailing: const Icon(Icons.chevron_right, color: AppTheme.primaryGreen),
                onTap: () => authVm.selectFerme(ferme),
              ),
            ),
        ],
      ),
    );
  }
}
