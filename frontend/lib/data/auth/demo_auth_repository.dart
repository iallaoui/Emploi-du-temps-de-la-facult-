import '../datasources/mock_scolarite_data_source.dart';

enum DemoRole { student, professor, generator }

class DemoAuthProfile {
  const DemoAuthProfile({
    required this.accountId,
    required this.role,
    required this.name,
    this.group,
  });

  final String accountId;
  final DemoRole role;
  final String name;
  final String? group;

  bool get isStudent => role == DemoRole.student;
  bool get isProfessor => role == DemoRole.professor;
  bool get isGenerator => role == DemoRole.generator;
}

/// Main Service identity fixture consumed by the timetable subservice.
class DemoAuthRepository {
  static final instance = DemoAuthRepository();

  DemoAuthProfile? currentProfile;

  DemoAuthProfile? signIn({
    required String identifier,
    required String password,
    required DemoRole role,
  }) {
    final value = identifier.trim().toLowerCase();
    final data = MockScolariteDataSource();
    String? accountId;

    if (role == DemoRole.student) {
      final match = RegExp(r'^260000(\d{2})$').firstMatch(value);
      if (match != null)
        accountId = 'demo-etudiant-${int.parse(match.group(1)!)}';
      if (value.contains('@etudiant.faculte.demo')) {
        accountId =
            'demo-etudiant-${int.tryParse(value.split('@').first.substring(6)) ?? -1}';
      }
      final number = int.tryParse(accountId?.split('-').last ?? '');
      if (number == null ||
          number < 1 ||
          number > 20 ||
          password.isEmpty || password != const String.fromEnvironment('DEMO_STUDENT_PASSWORD'))
        return null;
    } else if (role == DemoRole.professor) {
      final match = RegExp(r'enseignant(\d+)@faculte\.demo').firstMatch(value);
      final number = int.tryParse(match?.group(1) ?? '');
      if (number == null ||
          number < 1 ||
          number > 13 ||
          password.isEmpty || password != const String.fromEnvironment('DEMO_PROFESSOR_PASSWORD'))
        return null;
      accountId = 'demo-prof-$number';
    } else {
      if (value != 'admin@faculte.demo' || password.isEmpty || password != const String.fromEnvironment('DEMO_ADMIN_PASSWORD')) {
        return null;
      }
      accountId = 'demo-admin';
    }

    final id = accountId;
    if (id == null) return null;
    final profile = data.profileFor(id);
    if (profile == null) return null;
    return currentProfile = DemoAuthProfile(
      accountId: id,
      role: role,
      name: profile.name,
      group: profile.group,
    );
  }

  void signOut() => currentProfile = null;
}
