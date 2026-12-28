// Modèles du domaine Ventes, Clients, Paiements, Créances et Charges d'exploitation.

class ClientModel {
  const ClientModel({
    required this.id,
    required this.fermeId,
    required this.nom,
    this.telephone,
    this.adresse,
    required this.typeClient,
    required this.encoursCredit,
    required this.actif,
    this.dateCreation,
  });

  final int id;
  final int fermeId;
  final String nom;
  final String? telephone;
  final String? adresse;
  final String typeClient; // GROSSISTE | REVENDEUR | PARTICULIER
  final double encoursCredit;
  final bool actif;
  final String? dateCreation;

  factory ClientModel.fromJson(Map<String, dynamic> json) {
    return ClientModel(
      id: (json['id'] as num).toInt(),
      fermeId: (json['fermeId'] as num).toInt(),
      nom: json['nom']?.toString() ?? '',
      telephone: json['telephone']?.toString(),
      adresse: json['adresse']?.toString(),
      typeClient: json['typeClient']?.toString() ?? 'REVENDEUR',
      encoursCredit: (json['encoursCredit'] as num?)?.toDouble() ?? 0.0,
      actif: json['actif'] != false,
      dateCreation: json['dateCreation']?.toString(),
    );
  }
}

class LigneVenteModel {
  const LigneVenteModel({
    required this.id,
    required this.categorieOeuf,
    required this.format,
    required this.quantiteFormat,
    required this.equivalentUnites,
    required this.prixUnitaire,
    required this.sousTotal,
  });

  final int id;
  final String categorieOeuf;
  final String format; // UNITE | ALVEOLE_30 | CARTON
  final int quantiteFormat;
  final int equivalentUnites;
  final double prixUnitaire;
  final double sousTotal;

  factory LigneVenteModel.fromJson(Map<String, dynamic> json) {
    return LigneVenteModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      categorieOeuf: json['categorieOeuf']?.toString() ?? 'COMMERCIALISABLE',
      format: json['format']?.toString() ?? 'ALVEOLE_30',
      quantiteFormat: (json['quantiteFormat'] as num?)?.toInt() ?? 0,
      equivalentUnites: (json['equivalentUnites'] as num?)?.toInt() ?? 0,
      prixUnitaire: (json['prixUnitaire'] as num?)?.toDouble() ?? 0.0,
      sousTotal: (json['sousTotal'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class PaiementModel {
  const PaiementModel({
    required this.id,
    required this.venteId,
    required this.numeroFacture,
    required this.montant,
    required this.modePaiement,
    this.referenceTransaction,
    this.enregistreParNom,
    this.datePaiement,
  });

  final int id;
  final int venteId;
  final String numeroFacture;
  final double montant;
  final String modePaiement; // ESPECES | MOBILE_MONEY | VIREMENT | CREDIT
  final String? referenceTransaction;
  final String? enregistreParNom;
  final String? datePaiement;

  factory PaiementModel.fromJson(Map<String, dynamic> json) {
    return PaiementModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      venteId: (json['venteId'] as num?)?.toInt() ?? 0,
      numeroFacture: json['numeroFacture']?.toString() ?? '',
      montant: (json['montant'] as num?)?.toDouble() ?? 0.0,
      modePaiement: json['modePaiement']?.toString() ?? 'ESPECES',
      referenceTransaction: json['referenceTransaction']?.toString(),
      enregistreParNom: json['enregistreParNom']?.toString(),
      datePaiement: json['datePaiement']?.toString(),
    );
  }
}

class VenteModel {
  const VenteModel({
    required this.id,
    required this.fermeId,
    required this.numeroFacture,
    required this.clientId,
    required this.clientNom,
    required this.commercialId,
    required this.commercialNom,
    this.dateVente,
    required this.montantBrut,
    required this.remise,
    required this.montantNet,
    required this.montantPaye,
    required this.resteAPayer,
    required this.statut,
    required this.lignes,
    required this.paiements,
  });

  final int id;
  final int fermeId;
  final String numeroFacture;
  final int clientId;
  final String clientNom;
  final int commercialId;
  final String commercialNom;
  final String? dateVente;
  final double montantBrut;
  final double remise;
  final double montantNet;
  final double montantPaye;
  final double resteAPayer;
  final String statut; // PAYEE | PARTIELLE | CREDIT | ANNULEE
  final List<LigneVenteModel> lignes;
  final List<PaiementModel> paiements;

  int get totalAlveoles {
    final totalUnites = lignes.fold<int>(0, (acc, l) => acc + l.equivalentUnites);
    return (totalUnites / 30).round();
  }

  String get lastModePaiement {
    if (paiements.isNotEmpty) return paiements.last.modePaiement;
    return statut == 'CREDIT' ? 'CREDIT' : 'ESPECES';
  }

  String get resumeLignes {
    if (lignes.isEmpty) return 'Œufs commercialisables';
    return '$totalAlveoles alvéole(s) • Œufs commercialisables';
  }

  factory VenteModel.fromJson(Map<String, dynamic> json) {
    final lignesRaw = (json['lignes'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(LigneVenteModel.fromJson)
        .toList();
    final paiementsRaw = (json['paiements'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(PaiementModel.fromJson)
        .toList();

    return VenteModel(
      id: (json['id'] as num).toInt(),
      fermeId: (json['fermeId'] as num).toInt(),
      numeroFacture: json['numeroFacture']?.toString() ?? '',
      clientId: (json['clientId'] as num?)?.toInt() ?? 0,
      clientNom: json['clientNom']?.toString() ?? '',
      commercialId: (json['commercialId'] as num?)?.toInt() ?? 0,
      commercialNom: json['commercialNom']?.toString() ?? '',
      dateVente: json['dateVente']?.toString(),
      montantBrut: (json['montantBrut'] as num?)?.toDouble() ?? 0.0,
      remise: (json['remise'] as num?)?.toDouble() ?? 0.0,
      montantNet: (json['montantNet'] as num?)?.toDouble() ?? 0.0,
      montantPaye: (json['montantPaye'] as num?)?.toDouble() ?? 0.0,
      resteAPayer: (json['resteAPayer'] as num?)?.toDouble() ?? 0.0,
      statut: json['statut']?.toString() ?? 'PAYEE',
      lignes: lignesRaw,
      paiements: paiementsRaw,
    );
  }
}

class CreancesSummaryModel {
  const CreancesSummaryModel({
    required this.totalCreances,
    required this.nombreClientsDebiteurs,
    required this.clientsDebiteurs,
  });

  final double totalCreances;
  final int nombreClientsDebiteurs;
  final List<ClientModel> clientsDebiteurs;

  factory CreancesSummaryModel.fromJson(Map<String, dynamic> json) {
    final list = (json['clientsDebiteurs'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ClientModel.fromJson)
        .toList();
    return CreancesSummaryModel(
      totalCreances: (json['totalCreances'] as num?)?.toDouble() ?? 0.0,
      nombreClientsDebiteurs: (json['nombreClientsDebiteurs'] as num?)?.toInt() ?? list.length,
      clientsDebiteurs: list,
    );
  }
}

class ChargeModel {
  const ChargeModel({
    required this.id,
    required this.fermeId,
    this.lotId,
    this.codeLot,
    required this.categorie,
    this.categoriePersonnalisee,
    String? categorieLibelle,
    required this.libelle,
    required this.montant,
    required this.dateDepense,
    this.auteurNom,
  }) : categorieLibelle = categorieLibelle ?? categoriePersonnalisee ?? categorie;

  final int id;
  final int fermeId;
  final int? lotId;
  final String? codeLot;
  final String categorie; // ALIMENT | ENERGIE | SALAIRE | SOINS_VETERINAIRES | AUTRE
  final String? categoriePersonnalisee;
  final String categorieLibelle;
  final String libelle;
  final double montant;
  final String dateDepense; // YYYY-MM-DD
  final String? auteurNom;

  String get displayCategorie {
    if (categoriePersonnalisee != null && categoriePersonnalisee!.trim().isNotEmpty) {
      return categoriePersonnalisee!.trim();
    }
    return switch (categorie) {
      'ALIMENT' => 'Aliment',
      'ENERGIE' => 'Énergie / Eau',
      'SALAIRE' => 'Salaires',
      'SOINS_VETERINAIRES' => 'Soins vétérinaires',
      'AUTRE' => 'Autre dépense',
      _ => categorieLibelle,
    };
  }

  factory ChargeModel.fromJson(Map<String, dynamic> json) {
    final cat = json['categorie']?.toString() ?? 'AUTRE';
    final perso = json['categoriePersonnalisee']?.toString();
    final lib = json['categorieLibelle']?.toString();
    return ChargeModel(
      id: (json['id'] as num).toInt(),
      fermeId: (json['fermeId'] as num).toInt(),
      lotId: (json['lotId'] as num?)?.toInt(),
      codeLot: json['codeLot']?.toString(),
      categorie: cat,
      categoriePersonnalisee: perso,
      categorieLibelle: lib,
      libelle: json['libelle']?.toString() ?? '',
      montant: (json['montant'] as num?)?.toDouble() ?? 0.0,
      dateDepense: json['dateDepense']?.toString() ?? '',
      auteurNom: json['auteurNom']?.toString(),
    );
  }
}
