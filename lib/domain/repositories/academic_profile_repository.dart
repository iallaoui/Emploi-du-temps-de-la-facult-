import '../entities/academic_profile.dart';

abstract interface class AcademicProfileRepository {
  Future<AcademicProfile?> getSelectedProfile();

  Future<void> saveSelectedProfile(AcademicProfile profile);

  Future<void> clearSelectedProfile();
}
