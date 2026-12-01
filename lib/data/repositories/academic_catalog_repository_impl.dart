import '../../domain/entities/filiere.dart';
import '../../domain/entities/groupe.dart';
import '../../domain/entities/semestre.dart';
import '../../domain/repositories/academic_catalog_repository.dart';
import '../datasources/academic_catalog_firestore_data_source.dart';

class AcademicCatalogRepositoryImpl implements AcademicCatalogRepository {
  const AcademicCatalogRepositoryImpl(this._dataSource);

  final AcademicCatalogFirestoreDataSource _dataSource;

  @override
  Stream<List<Filiere>> watchActiveFilieres() {
    return _dataSource.watchActiveFilieres().map(
      (filieres) => filieres.cast<Filiere>(),
    );
  }

  @override
  Stream<List<Semestre>> watchActiveSemestres(String filiereId) {
    return _dataSource
        .watchActiveSemestres(filiereId)
        .map((semestres) => semestres.cast<Semestre>());
  }

  @override
  Stream<List<Groupe>> watchActiveGroupes({
    required String filiereId,
    required String semestreId,
  }) {
    return _dataSource
        .watchActiveGroupes(filiereId: filiereId, semestreId: semestreId)
        .map((groupes) => groupes.cast<Groupe>());
  }
}
