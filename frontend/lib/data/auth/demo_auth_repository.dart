import 'package:supabase_flutter/supabase_flutter.dart';
import '../supabase_client.dart';

enum DemoRole { student, professor, generator }

class DemoAuthProfile {
  const DemoAuthProfile({
    required this.accountId,
    required this.role,
    required this.name,
    this.group,
    this.semester,
    this.studyYear,
  });
  final String accountId;
  final DemoRole role;
  final String name;
  final String? group;
  final int? semester;
  final int? studyYear;
  bool get isStudent => role == DemoRole.student;
  bool get isProfessor => role == DemoRole.professor;
  bool get isGenerator => role == DemoRole.generator;
}

class DemoAuthRepository {
  static final instance = DemoAuthRepository();
  DemoAuthProfile? currentProfile;

  Future<DemoAuthProfile?> restoreSession() async {
    if (supabase.auth.currentSession == null) return null;
    try {
      final identity = await supabase.rpc('resolve_current_identity');
      return currentProfile = _profileFromIdentity(identity);
    } on PostgrestException {
      return null;
    }
  }

  Future<DemoAuthProfile?> signIn({
    required String identifier,
    required String password,
  }) async {
    final value = identifier.trim().toLowerCase();
    final email = value.contains('@') ? value : '$value@etudiant.faculte.demo';
    try {
      await supabase.auth.signInWithPassword(email: email, password: password);
      return currentProfile = _profileFromIdentity(
        await supabase.rpc('resolve_current_identity'),
      );
    } on AuthException {
      return null;
    } on PostgrestException {
      return null;
    }
  }

  DemoAuthProfile? _profileFromIdentity(dynamic identity) {
    if (identity is! Map) return null;
    final role = switch (identity['role']) {
      'student' => DemoRole.student,
      'professor' => DemoRole.professor,
      'generator' => DemoRole.generator,
      _ => null,
    };
    if (role == null) return null;
    return DemoAuthProfile(
      accountId: identity['account_id'] as String,
      role: role,
      name: identity['name'] as String,
      group: identity['group_code'] as String?,
      semester: (identity['semester_number'] as num?)?.toInt(),
      studyYear: (identity['study_year'] as num?)?.toInt(),
    );
  }

  Future<void> signOut() async {
    currentProfile = null;
    await supabase.auth.signOut();
  }
}
