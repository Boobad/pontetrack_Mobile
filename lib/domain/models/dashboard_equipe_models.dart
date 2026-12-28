// Modèles du domaine Tableaux de Bord, Courbe de Ponte, Équipe & Journal d'Audit.

class DashboardResumeModel {
  const DashboardResumeModel({
    required this.fermeId,
    required this.fermeNom,
    this.dateReference,
    required this.nombreLotsActifs,
    required this.effectifTotalActif,
    required this.tauxPonteMoyenPct,
    required this.tauxMortaliteMoyen7jPct,
    required this.consoMoyenneParSujetG,
    required this.stockOeufsCommercialisablesUnites,
    required this.stockOeufsCommercialisablesAlveoles,
    required this.stocksAlimentsCritiquesCount,
    required this.alertesNonLuesCount,
    required this.chiffreAffairesMois,
    required this.encaissementsMois,
    required this.totalCreancesClients,
    required this.chargesMois,
    required this.margeNetteMois,
  });

  final int fermeId;
  final String fermeNom;
  final String? dateReference;
  final int nombreLotsActifs;
  final int effectifTotalActif;
  final double tauxPonteMoyenPct;
  final double tauxMortaliteMoyen7jPct;
  final double consoMoyenneParSujetG;
  final int stockOeufsCommercialisablesUnites;
  final int stockOeufsCommercialisablesAlveoles;
  final int stocksAlimentsCritiquesCount;
  final int alertesNonLuesCount;
  final double chiffreAffairesMois;
  final double encaissementsMois;
  final double totalCreancesClients;
  final double chargesMois;
  final double margeNetteMois;

  factory DashboardResumeModel.fromJson(Map<String, dynamic> json) {
    return DashboardResumeModel(
      fermeId: (json['fermeId'] as num?)?.toInt() ?? 0,
      fermeNom: json['fermeNom']?.toString() ?? '',
      dateReference: json['dateReference']?.toString(),
      nombreLotsActifs: (json['nombreLotsActifs'] as num?)?.toInt() ?? 0,
      effectifTotalActif: (json['effectifTotalActif'] as num?)?.toInt() ?? 0,
      tauxPonteMoyenPct: (json['tauxPonteMoyenPct'] as num?)?.toDouble() ?? 0.0,
      tauxMortaliteMoyen7jPct: (json['tauxMortaliteMoyen7jPct'] as num?)?.toDouble() ?? 0.0,
      consoMoyenneParSujetG: (json['consoMoyenneParSujetG'] as num?)?.toDouble() ?? 0.0,
      stockOeufsCommercialisablesUnites:
          (json['stockOeufsCommercialisablesUnites'] as num?)?.toInt() ?? 0,
      stockOeufsCommercialisablesAlveoles:
          (json['stockOeufsCommercialisablesAlveoles'] as num?)?.toInt() ?? 0,
      stocksAlimentsCritiquesCount:
          (json['stocksAlimentsCritiquesCount'] as num?)?.toInt() ?? 0,
      alertesNonLuesCount: (json['alertesNonLuesCount'] as num?)?.toInt() ?? 0,
      chiffreAffairesMois: (json['chiffreAffairesMois'] as num?)?.toDouble() ?? 0.0,
      encaissementsMois: (json['encaissementsMois'] as num?)?.toDouble() ?? 0.0,
      totalCreancesClients: (json['totalCreancesClients'] as num?)?.toDouble() ?? 0.0,
      chargesMois: (json['chargesMois'] as num?)?.toDouble() ?? 0.0,
      margeNetteMois: (json['margeNetteMois'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class PointCourbeSemaineModel {
  const PointCourbeSemaineModel({
    required this.semaineAge,
    required this.tauxPonteReelPct,
    required this.tauxPonteNormePct,
    required this.ecartPontePct,
    required this.consoReelleG,
    required this.consoNormeG,
    required this.totalOeufsSemaine,
    required this.totalMortsSemaine,
  });

  final int semaineAge;
  final double tauxPonteReelPct;
  final double tauxPonteNormePct;
  final double ecartPontePct;
  final double consoReelleG;
  final double consoNormeG;
  final int totalOeufsSemaine;
  final int totalMortsSemaine;

  factory PointCourbeSemaineModel.fromJson(Map<String, dynamic> json) {
    return PointCourbeSemaineModel(
      semaineAge: (json['semaineAge'] as num?)?.toInt() ?? 0,
      tauxPonteReelPct: (json['tauxPonteReelPct'] as num?)?.toDouble() ?? 0.0,
      tauxPonteNormePct: (json['tauxPonteNormePct'] as num?)?.toDouble() ?? 0.0,
      ecartPontePct: (json['ecartPontePct'] as num?)?.toDouble() ?? 0.0,
      consoReelleG: (json['consoReelleG'] as num?)?.toDouble() ?? 0.0,
      consoNormeG: (json['consoNormeG'] as num?)?.toDouble() ?? 0.0,
      totalOeufsSemaine: (json['totalOeufsSemaine'] as num?)?.toInt() ?? 0,
      totalMortsSemaine: (json['totalMortsSemaine'] as num?)?.toInt() ?? 0,
    );
  }
}

class PointCourbeJourModel {
  const PointCourbeJourModel({
    required this.dateReleve,
    required this.semaineAge,
    required this.tauxPonteReelPct,
    required this.tauxPonteNormePct,
    required this.totalOeufsJour,
    required this.totalMortsJour,
  });

  final String dateReleve; // YYYY-MM-DD
  final int semaineAge;
  final double tauxPonteReelPct;
  final double tauxPonteNormePct;
  final int totalOeufsJour;
  final int totalMortsJour;

  String get shortDateLabel {
    final parts = dateReleve.split('-');
    if (parts.length == 3) return '${parts[2]}/${parts[1]}';
    return dateReleve;
  }

  factory PointCourbeJourModel.fromJson(Map<String, dynamic> json) {
    return PointCourbeJourModel(
      dateReleve: json['dateReleve']?.toString() ?? '',
      semaineAge: (json['semaineAge'] as num?)?.toInt() ?? 0,
      tauxPonteReelPct: (json['tauxPonteReelPct'] as num?)?.toDouble() ?? 0.0,
      tauxPonteNormePct: (json['tauxPonteNormePct'] as num?)?.toDouble() ?? 0.0,
      totalOeufsJour: (json['totalOeufsJour'] as num?)?.toInt() ?? 0,
      totalMortsJour: (json['totalMortsJour'] as num?)?.toInt() ?? 0,
    );
  }
}

class CourbePonteLotModel {
  const CourbePonteLotModel({
    required this.lotId,
    required this.codeLot,
    required this.soucheNom,
    required this.phase,
    required this.effectifInitial,
    required this.effectifPresent,
    required this.mortaliteCumuleePct,
    required this.totalOeufsProduits,
    required this.points,
    this.pointsJours = const [],
  });

  final int lotId;
  final String codeLot;
  final String soucheNom;
  final String phase;
  final int effectifInitial;
  final int effectifPresent;
  final double mortaliteCumuleePct;
  final int totalOeufsProduits;
  final List<PointCourbeSemaineModel> points;
  final List<PointCourbeJourModel> pointsJours;

  factory CourbePonteLotModel.fromJson(Map<String, dynamic> json) {
    final pts = (json['points'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(PointCourbeSemaineModel.fromJson)
        .toList();
    final ptsJours = (json['pointsJours'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(PointCourbeJourModel.fromJson)
        .toList();
    return CourbePonteLotModel(
      lotId: (json['lotId'] as num?)?.toInt() ?? 0,
      codeLot: json['codeLot']?.toString() ?? '',
      soucheNom: json['soucheNom']?.toString() ?? '',
      phase: json['phase']?.toString() ?? '',
      effectifInitial: (json['effectifInitial'] as num?)?.toInt() ?? 0,
      effectifPresent: (json['effectifPresent'] as num?)?.toInt() ?? 0,
      mortaliteCumuleePct: (json['mortaliteCumuleePct'] as num?)?.toDouble() ?? 0.0,
      totalOeufsProduits: (json['totalOeufsProduits'] as num?)?.toInt() ?? 0,
      points: pts,
      pointsJours: ptsJours,
    );
  }
}

class EmployeModel {
  const EmployeModel({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.email,
    this.telephone,
    required this.role,
    required this.actif,
    required this.affectationActive,
    this.dateAffectation,
    this.lastLoginAt,
  });

  final int id;
  final String nom;
  final String prenom;
  final String email;
  final String? telephone;
  final String role; // CHEF_ELEVAGE | AGENT_TERRAIN | COMMERCIAL
  final bool actif;
  final bool affectationActive;
  final String? dateAffectation;
  final String? lastLoginAt;

  factory EmployeModel.fromJson(Map<String, dynamic> json) {
    return EmployeModel(
      id: (json['id'] as num).toInt(),
      nom: json['nom']?.toString() ?? '',
      prenom: json['prenom']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      telephone: json['telephone']?.toString(),
      role: json['role']?.toString() ?? 'AGENT_TERRAIN',
      actif: json['actif'] != false,
      affectationActive: json['affectationActive'] != false,
      dateAffectation: json['dateAffectation']?.toString(),
      lastLoginAt: json['lastLoginAt']?.toString(),
    );
  }
}

class JournalAuditModel {
  const JournalAuditModel({
    required this.id,
    this.fermeId,
    this.utilisateurId,
    this.utilisateurEmail,
    required this.action,
    required this.entite,
    this.entiteId,
    this.ancienneValeur,
    this.nouvelleValeur,
    this.ipAddress,
    this.dateAction,
  });

  final int id;
  final int? fermeId;
  final int? utilisateurId;
  final String? utilisateurEmail;
  final String action;
  final String entite;
  final int? entiteId;
  final String? ancienneValeur;
  final String? nouvelleValeur;
  final String? ipAddress;
  final String? dateAction;

  factory JournalAuditModel.fromJson(Map<String, dynamic> json) {
    return JournalAuditModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      fermeId: (json['fermeId'] as num?)?.toInt(),
      utilisateurId: (json['utilisateurId'] as num?)?.toInt(),
      utilisateurEmail: json['utilisateurEmail']?.toString(),
      action: json['action']?.toString() ?? '',
      entite: json['entite']?.toString() ?? '',
      entiteId: (json['entiteId'] as num?)?.toInt(),
      ancienneValeur: json['ancienneValeur']?.toString(),
      nouvelleValeur: json['nouvelleValeur']?.toString(),
      ipAddress: json['ipAddress']?.toString(),
      dateAction: json['dateAction']?.toString(),
    );
  }
}
