class Semestre {
  const Semestre({
    required this.id,
    required this.filiereId,
    required this.code,
    required this.nom,
    required this.anneeUniversitaire,
    required this.active,
  });

  final String id;
  final String filiereId;
  final String code;
  final String nom;
  final String anneeUniversitaire;
  final bool active;
}
