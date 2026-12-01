class Groupe {
  const Groupe({
    required this.id,
    required this.filiereId,
    required this.semestreId,
    required this.code,
    required this.nom,
    required this.active,
  });

  final String id;
  final String filiereId;
  final String semestreId;
  final String code;
  final String nom;
  final bool active;
}
