// Modèles du domaine Élevage & Relevés Quotidiens (alignés sur les DTOs Spring Boot).

class SoucheModel {
  const SoucheModel({
    required this.id,
    required this.nom,
    this.description,
  });

  final int id;
  final String nom;
  final String? description;

  factory SoucheModel.fromJson(Map<String, dynamic> json) {
    return SoucheModel(
      id: (json['id'] as num).toInt(),
      nom: json['nom']?.toString() ?? '',
      description: json['description']?.toString(),
    );
  }
}

class BatimentModel {
  const BatimentModel({
    required this.id,
    required this.fermeId,
    required this.code,
    required this.nom,
    required this.capaciteMax,
    required this.statut,
  });

  final int id;
  final int fermeId;
  final String code;
  final String nom;
  final int capaciteMax;
  final String statut; // LIBRE | OCCUPE | MAINTENANCE

  factory BatimentModel.fromJson(Map<String, dynamic> json) {
    return BatimentModel(
      id: (json['id'] as num).toInt(),
      fermeId: (json['fermeId'] as num).toInt(),
      code: json['code']?.toString() ?? '',
      nom: json['nom']?.toString() ?? '',
      capaciteMax: (json['capaciteMax'] as num?)?.toInt() ?? 0,
      statut: json['statut']?.toString() ?? 'LIBRE',
    );
  }

  BatimentModel copyWith({String? statut}) {
    return BatimentModel(
      id: id,
      fermeId: fermeId,
      code: code,
      nom: nom,
      capaciteMax: capaciteMax,
      statut: statut ?? this.statut,
    );
  }
}

class LotModel {
  const LotModel({
    required this.id,
    required this.fermeId,
    required this.batimentId,
    required this.batimentCode,
    required this.batimentNom,
    this.batimentCapaciteAdulte = 0,
    this.capaciteAutoriseeActuelle = 0,
    this.alerteCapacite = false,
    this.messageCapacite,
    required this.soucheId,
    required this.soucheNom,
    required this.codeLot,
    required this.dateArrivee,
    required this.effectifInitial,
    required this.effectifPresent,
    required this.ageInitialSemaines,
    required this.ageActuelSemaines,
    int? ageInitialJours,
    int? ageActuelJours,
    this.fournisseur,
    this.coutAchat,
    required this.phase,
    this.dateCloture,
  })  : ageInitialJours = ageInitialJours ?? ageInitialSemaines * 7,
        ageActuelJours = ageActuelJours ?? ageActuelSemaines * 7;

  final int id;
  final int fermeId;
  final int batimentId;
  final String batimentCode;
  final String batimentNom;
  final int batimentCapaciteAdulte;
  final int capaciteAutoriseeActuelle;
  final bool alerteCapacite;
  final String? messageCapacite;
  final int soucheId;
  final String soucheNom;
  final String codeLot;
  final String dateArrivee; // YYYY-MM-DD
  final int effectifInitial;
  final int effectifPresent;
  final int ageInitialSemaines;
  final int ageActuelSemaines;
  final int ageInitialJours;
  final int ageActuelJours;
  final String? fournisseur;
  final double? coutAchat;
  final String phase; // DEMARRAGE | ENTREE_PONTE | PIC_PONTE | REFORME | CLOTURE
  final String? dateCloture;

  bool get isActif => phase != 'CLOTURE';
  bool get isEnPonte => phase == 'ENTREE_PONTE' || phase == 'PIC_PONTE' || phase == 'REFORME';

  factory LotModel.fromJson(Map<String, dynamic> json) {
    final capAdulte = (json['batimentCapaciteAdulte'] as num?)?.toInt() ?? 0;
    final ageActuel = (json['ageActuelSemaines'] as num?)?.toInt() ?? 0;
    final capActuelle = (json['capaciteAutoriseeActuelle'] as num?)?.toInt() ??
        capaciteAutoriseeParAge(capAdulte, ageActuel);
    return LotModel(
      id: (json['id'] as num).toInt(),
      fermeId: (json['fermeId'] as num).toInt(),
      batimentId: (json['batimentId'] as num?)?.toInt() ?? 0,
      batimentCode: json['batimentCode']?.toString() ?? '',
      batimentNom: json['batimentNom']?.toString() ?? '',
      batimentCapaciteAdulte: capAdulte,
      capaciteAutoriseeActuelle: capActuelle,
      alerteCapacite: json['alerteCapacite'] == true,
      messageCapacite: json['messageCapacite']?.toString(),
      soucheId: (json['soucheId'] as num?)?.toInt() ?? 0,
      soucheNom: json['soucheNom']?.toString() ?? '',
      codeLot: json['codeLot']?.toString() ?? '',
      dateArrivee: json['dateArrivee']?.toString() ?? '',
      effectifInitial: (json['effectifInitial'] as num?)?.toInt() ?? 0,
      effectifPresent: (json['effectifPresent'] as num?)?.toInt() ?? 0,
      ageInitialSemaines: (json['ageInitialSemaines'] as num?)?.toInt() ?? 0,
      ageActuelSemaines: ageActuel,
      ageInitialJours: (json['ageInitialJours'] as num?)?.toInt(),
      ageActuelJours: (json['ageActuelJours'] as num?)?.toInt(),
      fournisseur: json['fournisseur']?.toString(),
      coutAchat: (json['coutAchat'] as num?)?.toDouble(),
      phase: json['phase']?.toString() ?? 'DEMARRAGE',
      dateCloture: json['dateCloture']?.toString(),
    );
  }

  /// Construit un LotModel minimal depuis le cache SQLite `lots_cache` (mode hors-ligne).
  factory LotModel.fromCacheMap(Map<String, Object?> map) {
    final eff = (map['effectif_present'] as num?)?.toInt() ?? 0;
    return LotModel(
      id: (map['id'] as num).toInt(),
      fermeId: (map['ferme_id'] as num).toInt(),
      batimentId: 0,
      batimentCode: map['batiment_code']?.toString() ?? '',
      batimentNom: map['batiment_nom']?.toString() ?? '',
      soucheId: 0,
      soucheNom: map['souche_nom']?.toString() ?? '',
      codeLot: map['code_lot']?.toString() ?? '',
      dateArrivee: '',
      effectifInitial: eff,
      effectifPresent: eff,
      ageInitialSemaines: 0,
      ageActuelSemaines: 0,
      phase: map['phase']?.toString() ?? 'PIC_PONTE',
    );
  }

  Map<String, Object?> toCacheMap() {
    return {
      'id': id,
      'ferme_id': fermeId,
      'code_lot': codeLot,
      'batiment_code': batimentCode,
      'batiment_nom': batimentNom,
      'souche_nom': soucheNom,
      'effectif_present': effectifPresent,
      'phase': phase,
    };
  }
}

class ReleveModel {
  const ReleveModel({
    required this.id,
    required this.clientUuid,
    required this.fermeId,
    required this.lotId,
    required this.codeLot,
    required this.auteurId,
    required this.auteurNom,
    required this.dateReleve,
    required this.nbMorts,
    this.motifMortalite,
    required this.nbReformes,
    required this.effectifPresentApresReleve,
    required this.quantiteAlimentKg,
    this.typeAliment,
    required this.oeufsCommercialisables,
    required this.oeufsFelesCasses,
    required this.oeufsSales,
    required this.oeufsPetits,
    required this.totalOeufsJour,
    required this.tauxPontePct,
    required this.tauxMortalitePct,
    required this.consoParSujetG,
    this.commentaire,
    required this.syncStatut,
    this.dateSaisieLocale,
    this.dateSynchronisation,
  });

  final int id;
  final String clientUuid;
  final int fermeId;
  final int lotId;
  final String codeLot;
  final int auteurId;
  final String auteurNom;
  final String dateReleve; // YYYY-MM-DD
  final int nbMorts;
  final String? motifMortalite;
  final int nbReformes;
  final int effectifPresentApresReleve;
  final double quantiteAlimentKg;
  final String? typeAliment;
  final int oeufsCommercialisables;
  final int oeufsFelesCasses;
  final int oeufsSales;
  final int oeufsPetits;
  final int totalOeufsJour;
  final double tauxPontePct;
  final double tauxMortalitePct;
  final double consoParSujetG;
  final String? commentaire;
  final String syncStatut;
  final String? dateSaisieLocale;
  final String? dateSynchronisation;

  int get alveolesComm => oeufsCommercialisables ~/ 30;
  int get resteUnitesComm => oeufsCommercialisables % 30;

  String get passageLabel => extractPassageFromComment(commentaire) ?? 'Passage';

  String? get commentaireNet {
    final c = commentaire?.trim();
    if (c == null || c.isEmpty) return null;
    final cleaned = c.replaceFirst(RegExp(r'^\[(Matin|Midi|Soir)\]\s*'), '').trim();
    return cleaned.isEmpty ? null : cleaned;
  }

  factory ReleveModel.fromJson(Map<String, dynamic> json) {
    return ReleveModel(
      id: (json['id'] as num).toInt(),
      clientUuid: json['clientUuid']?.toString() ?? '',
      fermeId: (json['fermeId'] as num).toInt(),
      lotId: (json['lotId'] as num).toInt(),
      codeLot: json['codeLot']?.toString() ?? '',
      auteurId: (json['auteurId'] as num?)?.toInt() ?? 0,
      auteurNom: json['auteurNom']?.toString() ?? '',
      dateReleve: json['dateReleve']?.toString() ?? '',
      nbMorts: (json['nbMorts'] as num?)?.toInt() ?? 0,
      motifMortalite: json['motifMortalite']?.toString(),
      nbReformes: (json['nbReformes'] as num?)?.toInt() ?? 0,
      effectifPresentApresReleve: (json['effectifPresentApresReleve'] as num?)?.toInt() ?? 0,
      quantiteAlimentKg: (json['quantiteAlimentKg'] as num?)?.toDouble() ?? 0.0,
      typeAliment: json['typeAliment']?.toString(),
      oeufsCommercialisables: (json['oeufsCommercialisables'] as num?)?.toInt() ?? 0,
      oeufsFelesCasses: (json['oeufsFelesCasses'] as num?)?.toInt() ?? 0,
      oeufsSales: (json['oeufsSales'] as num?)?.toInt() ?? 0,
      oeufsPetits: (json['oeufsPetits'] as num?)?.toInt() ?? 0,
      totalOeufsJour: (json['totalOeufsJour'] as num?)?.toInt() ?? 0,
      tauxPontePct: (json['tauxPontePct'] as num?)?.toDouble() ?? 0.0,
      tauxMortalitePct: (json['tauxMortalitePct'] as num?)?.toDouble() ?? 0.0,
      consoParSujetG: (json['consoParSujetG'] as num?)?.toDouble() ?? 0.0,
      commentaire: json['commentaire']?.toString(),
      syncStatut: json['syncStatut']?.toString() ?? 'SYNCHRONISE',
      dateSaisieLocale: json['dateSaisieLocale']?.toString(),
      dateSynchronisation: json['dateSynchronisation']?.toString(),
    );
  }
}

/// Enregistrement stocké localement dans SQLite `releves_offline`.
class OfflineReleveRecord {
  const OfflineReleveRecord({
    this.id,
    required this.clientUuid,
    required this.fermeId,
    required this.lotId,
    required this.codeLot,
    required this.dateReleve,
    required this.nbMorts,
    this.motifMortalite,
    required this.nbReformes,
    required this.quantiteAlimentKg,
    this.typeAliment,
    required this.alveolesCommercialisables,
    required this.oeufsCommercialisables,
    required this.oeufsFelesCasses,
    required this.oeufsSales,
    required this.oeufsPetits,
    this.commentaire,
    required this.syncStatut,
    this.erreurSync,
    required this.dateSaisieLocale,
  });

  final int? id;
  final String clientUuid;
  final int fermeId;
  final int lotId;
  final String codeLot;
  final String dateReleve; // YYYY-MM-DD
  final int nbMorts;
  final String? motifMortalite;
  final int nbReformes;
  final double quantiteAlimentKg;
  final String? typeAliment;
  final int alveolesCommercialisables;
  final int oeufsCommercialisables; // unités en plus (0..29)
  final int oeufsFelesCasses;
  final int oeufsSales;
  final int oeufsPetits;
  final String? commentaire;
  final String syncStatut; // EN_ATTENTE | SYNCHRONISE | ERREUR
  final String? erreurSync;
  final String dateSaisieLocale; // ISO-8601 UTC

  bool get isSynced => syncStatut == 'SYNCHRONISE';
  String get passageLabel => extractPassageFromComment(commentaire) ?? 'Passage';

  Map<String, Object?> toSqlMap() {
    return {
      if (id != null) 'id': id,
      'client_uuid': clientUuid,
      'ferme_id': fermeId,
      'lot_id': lotId,
      'code_lot': codeLot,
      'date_releve': dateReleve,
      'nb_morts': nbMorts,
      'motif_mortalite': motifMortalite,
      'nb_reformes': nbReformes,
      'quantite_aliment_kg': quantiteAlimentKg,
      'type_aliment': typeAliment,
      'alveoles_commercialisables': alveolesCommercialisables,
      'oeufs_commercialisables': oeufsCommercialisables,
      'oeufs_feles_casses': oeufsFelesCasses,
      'oeufs_sales': oeufsSales,
      'oeufs_petits': oeufsPetits,
      'commentaire': commentaire,
      'sync_statut': syncStatut,
      'erreur_sync': erreurSync,
      'date_saisie_locale': dateSaisieLocale,
    };
  }

  factory OfflineReleveRecord.fromSqlMap(Map<String, Object?> map) {
    return OfflineReleveRecord(
      id: (map['id'] as num?)?.toInt(),
      clientUuid: map['client_uuid']?.toString() ?? '',
      fermeId: (map['ferme_id'] as num).toInt(),
      lotId: (map['lot_id'] as num).toInt(),
      codeLot: map['code_lot']?.toString() ?? '',
      dateReleve: map['date_releve']?.toString() ?? '',
      nbMorts: (map['nb_morts'] as num?)?.toInt() ?? 0,
      motifMortalite: map['motif_mortalite']?.toString(),
      nbReformes: (map['nb_reformes'] as num?)?.toInt() ?? 0,
      quantiteAlimentKg: (map['quantite_aliment_kg'] as num?)?.toDouble() ?? 0.0,
      typeAliment: map['type_aliment']?.toString(),
      alveolesCommercialisables: (map['alveoles_commercialisables'] as num?)?.toInt() ?? 0,
      oeufsCommercialisables: (map['oeufs_commercialisables'] as num?)?.toInt() ?? 0,
      oeufsFelesCasses: (map['oeufs_feles_casses'] as num?)?.toInt() ?? 0,
      oeufsSales: (map['oeufs_sales'] as num?)?.toInt() ?? 0,
      oeufsPetits: (map['oeufs_petits'] as num?)?.toInt() ?? 0,
      commentaire: map['commentaire']?.toString(),
      syncStatut: map['sync_statut']?.toString() ?? 'EN_ATTENTE',
      erreurSync: map['erreur_sync']?.toString(),
      dateSaisieLocale: map['date_saisie_locale']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toApiRequestJson() {
    return {
      'clientUuid': clientUuid,
      'lotId': lotId,
      'dateReleve': dateReleve,
      'nbMorts': nbMorts,
      if (nbMorts > 0 && motifMortalite != null) 'motifMortalite': motifMortalite,
      'nbReformes': nbReformes,
      'quantiteAlimentKg': quantiteAlimentKg,
      if (typeAliment != null && typeAliment!.isNotEmpty) 'typeAliment': typeAliment,
      'alveolesCommercialisables': alveolesCommercialisables,
      'oeufsCommercialisables': oeufsCommercialisables,
      'oeufsFelesCasses': oeufsFelesCasses,
      'oeufsSales': oeufsSales,
      'oeufsPetits': oeufsPetits,
      if (commentaire != null && commentaire!.isNotEmpty) 'commentaire': commentaire,
      'dateSaisieLocale': dateSaisieLocale,
    };
  }
}

class SyncBatchResult {
  const SyncBatchResult({
    required this.totalRecus,
    required this.synchronises,
    required this.dejaExistants,
    required this.erreurs,
  });

  final int totalRecus;
  final int synchronises;
  final int dejaExistants;
  final int erreurs;
}

class SaveReleveOutcome {
  const SaveReleveOutcome({
    required this.syncedImmediately,
    required this.record,
    this.serverReleve,
  });

  final bool syncedImmediately;
  final OfflineReleveRecord record;
  final ReleveModel? serverReleve;
}

class TransfertLotResult {
  const TransfertLotResult({
    required this.lotSource,
    required this.lotDestination,
    required this.quantiteTransferee,
    required this.transfertTotal,
    required this.message,
  });

  final LotModel lotSource;
  final LotModel lotDestination;
  final int quantiteTransferee;
  final bool transfertTotal;
  final String message;

  factory TransfertLotResult.fromJson(Map<String, dynamic> json) {
    return TransfertLotResult(
      lotSource: LotModel.fromJson(json['lotSource'] as Map<String, dynamic>),
      lotDestination: LotModel.fromJson(json['lotDestination'] as Map<String, dynamic>),
      quantiteTransferee: (json['quantiteTransferee'] as num?)?.toInt() ?? 0,
      transfertTotal: json['transfertTotal'] == true,
      message: json['message']?.toString() ?? '',
    );
  }
}

/// Règle métier avicole — Capacité maximale d'un bâtiment selon l'âge :
/// - < 4 semaines (< 1 mois)     : 4 × capacité adulte (ex: 8000 pour 2000)
/// - 4 à 7 semaines (1 à 2 mois) : 2 × capacité adulte (ex: 4000 pour 2000)
/// - >= 8 semaines (2 mois et +) : 1 × capacité adulte (ex: 2000 pour 2000)
int capaciteAutoriseeParAge(int capaciteAdulte, int ageSemaines) {
  if (ageSemaines < 4) return capaciteAdulte * 4;
  if (ageSemaines < 8) return capaciteAdulte * 2;
  return capaciteAdulte;
}

String libelleTrancheCapacite(int ageSemaines) {
  if (ageSemaines < 4) return 'Poussins de moins d\'1 mois';
  if (ageSemaines < 8) return 'Poussins entre 1 et 2 mois';
  return 'Poules de 2 mois et plus';
}

/// Formate un âge en jours de manière courte et naturelle :
/// - < 7 jours   : "1 jour", "3 jours", "6 jours"
/// - 1 à 7 sem.  : "2 sem." ou "2 sem. 3j"
/// - >= 8 sem.   : "18 sem."
String formatAgeLotCourt(int ageJours) {
  final j = ageJours < 0 ? 0 : ageJours;
  if (j < 7) {
    return j <= 1 ? '$j jour' : '$j jours';
  }
  final sem = j ~/ 7;
  final reste = j % 7;
  if (sem < 8 && reste > 0) {
    return '$sem sem. ${reste}j';
  }
  return '$sem sem.';
}

/// Formate un âge en jours en texte complet pour les écrans de détail :
/// - < 7 jours   : "1 jour", "4 jours"
/// - 1 à 7 sem.  : "2 semaines et 3 jours"
/// - >= 8 sem.   : "18 semaines"
String formatAgeLotLong(int ageJours) {
  final j = ageJours < 0 ? 0 : ageJours;
  if (j < 7) {
    return j <= 1 ? '$j jour' : '$j jours';
  }
  final sem = j ~/ 7;
  final reste = j % 7;
  final semText = sem == 1 ? '1 semaine' : '$sem semaines';
  if (sem < 8 && reste > 0) {
    final jourText = reste == 1 ? '1 jour' : '$reste jours';
    return '$semText et $jourText';
  }
  return semText;
}

/// Extrait le moment `[Matin]`, `[Midi]` ou `[Soir]` stocké au début du commentaire.
String? extractPassageFromComment(String? commentaire) {
  if (commentaire == null) return null;
  final match = RegExp(r'^\[(Matin|Midi|Soir)\]').firstMatch(commentaire.trim());
  return match?.group(1);
}

/// Formate une date `YYYY-MM-DD` en `DD/MM/YYYY` pour l'affichage.
String formatIsoDateFr(String isoDate) {
  final parts = isoDate.split('-');
  if (parts.length != 3) return isoDate;
  return '${parts[2]}/${parts[1]}/${parts[0]}';
}

/// Retourne la date locale du jour au format `YYYY-MM-DD`.
String todayIsoDate() {
  final now = DateTime.now();
  final y = now.year.toString().padLeft(4, '0');
  final m = now.month.toString().padLeft(2, '0');
  final d = now.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Mappe un motif simple (UI) vers l'enum backend `MotifMortalite`.
String mapMotifMortaliteToApi(String raw) {
  final up = raw.trim().toUpperCase();
  if (up == 'CHALEUR' || up == 'MALADIE' || up == 'PICAGE' || up == 'AUTRE') {
    return up;
  }
  return 'AUTRE';
}
