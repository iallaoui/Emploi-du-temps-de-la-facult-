import '../../domain/entities/academic_profile.dart';
import '../../domain/repositories/academic_profile_repository.dart';
import '../datasources/academic_profile_local_data_source.dart';

class AcademicProfileRepositoryImpl implements AcademicProfileRepository {
  const AcademicProfileRepositoryImpl(this._dataSource);

  final AcademicProfileLocalDataSource _dataSource;

  @override
  Future<AcademicProfile?> getSelectedProfile() {
    return _dataSource.getSelectedProfile();
  }

  @override
  Future<void> saveSelectedProfile(AcademicProfile profile) {
    return _dataSource.saveSelectedProfile(profile);
  }

  @override
  Future<void> clearSelectedProfile() {
    return _dataSource.clearSelectedProfile();
  }
}
