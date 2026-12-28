// Modèles du domaine Santé (Prophylaxie / Alertes) et Stocks (Aliments / Mélanges / Œufs).

class ProphylaxieModel {
  const ProphylaxieModel({
    required this.id,
    required this.fermeId,
    required this.lotId,
    required this.codeLot,
    required this.type,
    required this.produit,
    this.dosage,
    required this.datePrevue,
    this.dateExecution,
    this.cout,
    this.intervenant,
    required this.statut,
    this.notes,
  });

  final int id;
  final int fermeId;
  final int lotId;
  final String codeLot;
  final String type; // VACCIN | VERMIFUGE | ANTI_STRESS | TRAITEMENT
  final String produit;
  final String? dosage;
  final String datePrevue; // YYYY-MM-DD
  final String? dateExecution;
  final double? cout;
  final String? intervenant;
  final String statut; // PLANIFIE | RAPPEL_J2_ENVOYE | RAPPEL_JJ_ENVOYE | EXECUTE | ANNULE
  final String? notes;

  bool get isPlanifie =>
      statut == 'PLANIFIE' || statut == 'RAPPEL_J2_ENVOYE' || statut == 'RAPPEL_JJ_ENVOYE';

  factory ProphylaxieModel.fromJson(Map<String, dynamic> json) {
    return ProphylaxieModel(
      id: (json['id'] as num).toInt(),
      fermeId: (json['fermeId'] as num).toInt(),
      lotId: (json['lotId'] as num).toInt(),
      codeLot: json['codeLot']?.toString() ?? '',
      type: json['type']?.toString() ?? 'VACCIN',
      produit: json['produit']?.toString() ?? '',
      dosage: json['dosage']?.toString(),
      datePrevue: json['datePrevue']?.toString() ?? '',
      dateExecution: json['dateExecution']?.toString(),
      cout: (json['cout'] as num?)?.toDouble(),
      intervenant: json['intervenant']?.toString(),
      statut: json['statut']?.toString() ?? 'PLANIFIE',
      notes: json['notes']?.toString(),
    );
  }
}

class AlerteModel {
  const AlerteModel({
    required this.id,
    required this.fermeId,
    required this.type,
    required this.titre,
    required this.message,
    required this.severite,
    required this.lue,
    this.dateCreation,
  });

  final int id;
  final int fermeId;
  final String type; // RAPPEL_VACCIN | STOCK_CRITIQUE | MORTALITE_ANORMALE | CREANCE_ECHUE | SURPEUPLEMENT_LOT
  final String titre;
  final String message;
  final String severite; // INFO | WARNING | CRITICAL
  final bool lue;
  final String? dateCreation;

  factory AlerteModel.fromJson(Map<String, dynamic> json) {
    return AlerteModel(
      id: (json['id'] as num).toInt(),
      fermeId: (json['fermeId'] as num).toInt(),
      type: json['type']?.toString() ?? 'RAPPEL_VACCIN',
      titre: json['titre']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      severite: json['severite']?.toString() ?? 'WARNING',
      lue: json['lue'] == true,
      dateCreation: json['dateCreation']?.toString(),
    );
  }
}

class StockAlimentModel {
  const StockAlimentModel({
    required this.id,
    required this.fermeId,
    required this.typeAliment,
    required this.quantiteActuelleKg,
    required this.seuilCritiqueKg,
    required this.prixUnitaireKg,
    required this.estMatierePremiere,
    required this.stockCritique,
  });

  final int id;
  final int fermeId;
  final String typeAliment;
  final double quantiteActuelleKg;
  final double seuilCritiqueKg;
  final double prixUnitaireKg;
  final bool estMatierePremiere;
  final bool stockCritique;

  factory StockAlimentModel.fromJson(Map<String, dynamic> json) {
    return StockAlimentModel(
      id: (json['id'] as num).toInt(),
      fermeId: (json['fermeId'] as num).toInt(),
      typeAliment: json['typeAliment']?.toString() ?? '',
      quantiteActuelleKg: (json['quantiteActuelleKg'] as num?)?.toDouble() ?? 0.0,
      seuilCritiqueKg: (json['seuilCritiqueKg'] as num?)?.toDouble() ?? 0.0,
      prixUnitaireKg: (json['prixUnitaireKg'] as num?)?.toDouble() ?? 0.0,
      estMatierePremiere: json['estMatierePremiere'] == true,
      stockCritique: json['stockCritique'] == true,
    );
  }
}

class MouvementAlimentModel {
  const MouvementAlimentModel({
    required this.id,
    required this.stockAlimentId,
    required this.typeAliment,
    required this.type,
    required this.quantiteKg,
    this.coutTotal,
    this.auteurNom,
    this.motif,
    this.dateMouvement,
  });

  final int id;
  final int stockAlimentId;
  final String typeAliment;
  final String type; // ENTREE_ACHAT | SORTIE_CONSOMMATION | AJUSTEMENT_INVENTAIRE | SORTIE_MELANGE | ENTREE_MELANGE
  final double quantiteKg;
  final double? coutTotal;
  final String? auteurNom;
  final String? motif;
  final String? dateMouvement;

  bool get isEntree =>
      type == 'ENTREE_ACHAT' ||
      type == 'ENTREE_MELANGE' ||
      (type == 'AJUSTEMENT_INVENTAIRE' && quantiteKg >= 0);

  factory MouvementAlimentModel.fromJson(Map<String, dynamic> json) {
    return MouvementAlimentModel(
      id: (json['id'] as num).toInt(),
      stockAlimentId: (json['stockAlimentId'] as num?)?.toInt() ?? 0,
      typeAliment: json['typeAliment']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      quantiteKg: (json['quantiteKg'] as num?)?.toDouble() ?? 0.0,
      coutTotal: (json['coutTotal'] as num?)?.toDouble(),
      auteurNom: json['auteurNom']?.toString(),
      motif: json['motif']?.toString(),
      dateMouvement: json['dateMouvement']?.toString(),
    );
  }
}

class StockOeufModel {
  const StockOeufModel({
    required this.id,
    required this.fermeId,
    required this.categorie,
    required this.quantiteUnites,
    required this.equivalentAlveoles30,
    required this.resteUnites,
    required this.equivalentCartons,
    required this.prixUnite,
    required this.prixAlveole30,
    required this.prixCarton,
  });

  final int id;
  final int fermeId;
  final String categorie; // COMMERCIALISABLE | FELE_CASSE | SALE | PETIT_HORS_CALIBRE
  final int quantiteUnites;
  final int equivalentAlveoles30;
  final int resteUnites;
  final int equivalentCartons;
  final double prixUnite;
  final double prixAlveole30;
  final double prixCarton;

  factory StockOeufModel.fromJson(Map<String, dynamic> json) {
    return StockOeufModel(
      id: (json['id'] as num).toInt(),
      fermeId: (json['fermeId'] as num).toInt(),
      categorie: json['categorie']?.toString() ?? 'COMMERCIALISABLE',
      quantiteUnites: (json['quantiteUnites'] as num?)?.toInt() ?? 0,
      equivalentAlveoles30: (json['equivalentAlveoles30'] as num?)?.toInt() ?? 0,
      resteUnites: (json['resteUnites'] as num?)?.toInt() ?? 0,
      equivalentCartons: (json['equivalentCartons'] as num?)?.toInt() ?? 0,
      prixUnite: (json['prixUnite'] as num?)?.toDouble() ?? 0.0,
      prixAlveole30: (json['prixAlveole30'] as num?)?.toDouble() ?? 0.0,
      prixCarton: (json['prixCarton'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class MouvementOeufModel {
  const MouvementOeufModel({
    required this.id,
    required this.stockOeufId,
    required this.categorie,
    required this.type,
    required this.quantiteUnites,
    this.auteurNom,
    this.motif,
    this.dateMouvement,
  });

  final int id;
  final int stockOeufId;
  final String categorie;
  final String type; // ENTREE_RECOLTE | SORTIE_VENTE | AJUSTEMENT_CASSE | ANNULATION_VENTE
  final int quantiteUnites;
  final String? auteurNom;
  final String? motif;
  final String? dateMouvement;

  bool get isEntree =>
      type == 'ENTREE_RECOLTE' ||
      type == 'ANNULATION_VENTE' ||
      (type == 'AJUSTEMENT_CASSE' && quantiteUnites >= 0);

  factory MouvementOeufModel.fromJson(Map<String, dynamic> json) {
    return MouvementOeufModel(
      id: (json['id'] as num).toInt(),
      stockOeufId: (json['stockOeufId'] as num?)?.toInt() ?? 0,
      categorie: json['categorie']?.toString() ?? 'COMMERCIALISABLE',
      type: json['type']?.toString() ?? '',
      quantiteUnites: (json['quantiteUnites'] as num?)?.toInt() ?? 0,
      auteurNom: json['auteurNom']?.toString(),
      motif: json['motif']?.toString(),
      dateMouvement: json['dateMouvement']?.toString(),
    );
  }
}

class MelangeIngredientStock {
  const MelangeIngredientStock({
    required this.alimentId,
    required this.quantiteKg,
  });

  final int alimentId;
  final double quantiteKg;

  Map<String, dynamic> toJson() => {
        'alimentId': alimentId,
        'quantiteKg': quantiteKg,
      };
}

class MelangeIngredientExtra {
  const MelangeIngredientExtra({
    required this.nom,
    required this.quantiteKg,
  });

  final String nom;
  final double quantiteKg;

  Map<String, dynamic> toJson() => {
        'nom': nom,
        'quantiteKg': quantiteKg,
      };
}

/// Convertit une date saisie `DD/MM/YYYY` ou `YYYY-MM-DD` vers `YYYY-MM-DD` (ISO).
String normalizeDateToIso(String raw, {String? fallbackIso}) {
  final trimmed = raw.trim();
  if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(trimmed)) return trimmed;
  final fr = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$').firstMatch(trimmed);
  if (fr != null) {
    final d = fr.group(1)!.padLeft(2, '0');
    final m = fr.group(2)!.padLeft(2, '0');
    final y = fr.group(3)!;
    return '$y-$m-$d';
  }
  final now = DateTime.now();
  return fallbackIso ??
      '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
}

/// Formate un Instant ISO UTC en libellé court lisible (`Aujourd'hui • HH:MM` ou `DD/MM • HH:MM`).
String formatInstantShortFr(String? isoInstant) {
  if (isoInstant == null || isoInstant.isEmpty) return '';
  final dt = DateTime.tryParse(isoInstant)?.toLocal();
  if (dt == null) return '';
  final now = DateTime.now();
  final hh = dt.hour.toString().padLeft(2, '0');
  final mm = dt.minute.toString().padLeft(2, '0');
  final isSameDay = dt.year == now.year && dt.month == now.month && dt.day == now.day;
  if (isSameDay) return 'Aujourd\'hui • $hh:$mm';
  final dd = dt.day.toString().padLeft(2, '0');
  final mo = dt.month.toString().padLeft(2, '0');
  return '$dd/$mo • $hh:$mm';
}
