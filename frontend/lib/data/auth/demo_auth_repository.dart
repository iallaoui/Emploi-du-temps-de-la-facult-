import 'package:supabase_flutter/supabase_flutter.dart';
import '../supabase_client.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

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
      final profile = _profileFromIdentity(identity);
      if (profile != null) await _cacheProfile(profile);
      return currentProfile = profile;
    } on PostgrestException {
      return currentProfile = await _readCachedProfile();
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
      final profile = _profileFromIdentity(await supabase.rpc('resolve_current_identity'));
      if (profile != null) await _cacheProfile(profile);
      return currentProfile = profile;
    } on AuthException {
      return null;
    } on PostgrestException {
      return null;
    }
  }

  Future<void> _cacheProfile(DemoAuthProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('cached_auth_profile', jsonEncode({
      'accountId': profile.accountId, 'role': profile.role.name,
      'name': profile.name, 'group': profile.group,
      'semester': profile.semester, 'studyYear': profile.studyYear,
    }));
  }

  Future<DemoAuthProfile?> _readCachedProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('cached_auth_profile');
    if (raw == null) return null;
    final data = jsonDecode(raw) as Map;
    final role = DemoRole.values.firstWhere((r) => r.name == data['role']);
    return DemoAuthProfile(
      accountId: data['accountId'] as String, role: role,
      name: data['name'] as String, group: data['group'] as String?,
      semester: (data['semester'] as num?)?.toInt(),
      studyYear: (data['studyYear'] as num?)?.toInt(),
    );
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
