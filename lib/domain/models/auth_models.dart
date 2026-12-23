enum UserRole {
  superAdmin('SUPER_ADMIN', 'Super Admin'),
  proprietaire('PROPRIETAIRE', 'Propriétaire'),
  chefElevage('CHEF_ELEVAGE', 'Chef d\'Élevage'),
  agentTerrain('AGENT_TERRAIN', 'Agent Terrain'),
  commercial('COMMERCIAL', 'Commercial');

  const UserRole(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static UserRole fromApi(String raw) {
    return UserRole.values.firstWhere(
      (r) => r.apiValue.toUpperCase() == raw.toUpperCase(),
      orElse: () => UserRole.agentTerrain,
    );
  }
}

class FermeResume {
  const FermeResume({
    required this.id,
    required this.nom,
    this.localisation,
    required this.statut,
  });

  final int id;
  final String nom;
  final String? localisation;
  final String statut;

  factory FermeResume.fromJson(Map<String, dynamic> json) {
    return FermeResume(
      id: (json['id'] as num).toInt(),
      nom: json['nom'] as String? ?? '',
      localisation: json['localisation'] as String?,
      statut: json['statut'] as String? ?? 'ACTIF',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nom': nom,
        'localisation': localisation,
        'statut': statut,
      };
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.email,
    this.telephone,
    required this.role,
    required this.actif,
    required this.fermes,
  });

  final int id;
  final String nom;
  final String prenom;
  final String email;
  final String? telephone;
  final UserRole role;
  final bool actif;
  final List<FermeResume> fermes;

  String get nomComplet => '$prenom $nom'.trim();

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final fermesRaw = json['fermes'] as List<dynamic>? ?? const [];
    return UserProfile(
      id: (json['id'] as num).toInt(),
      nom: json['nom'] as String? ?? '',
      prenom: json['prenom'] as String? ?? '',
      email: json['email'] as String? ?? '',
      telephone: json['telephone'] as String?,
      role: UserRole.fromApi(json['role'] as String? ?? ''),
      actif: json['actif'] as bool? ?? true,
      fermes: fermesRaw
          .map((e) => FermeResume.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nom': nom,
        'prenom': prenom,
        'email': email,
        'telephone': telephone,
        'role': role.apiValue,
        'actif': actif,
        'fermes': fermes.map((f) => f.toJson()).toList(),
      };
}
