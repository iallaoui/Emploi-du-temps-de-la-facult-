import '../entities/filiere.dart';
import '../entities/groupe.dart';
import '../entities/semestre.dart';

abstract interface class AcademicCatalogRepository {
  Stream<List<Filiere>> watchActiveFilieres();

  Stream<List<Semestre>> watchActiveSemestres(String filiereId);

  Stream<List<Groupe>> watchActiveGroupes({
    required String filiereId,
    required String semestreId,
  });
}
