import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../supabase_client.dart';

import '../offline_store.dart';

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
  String get homeRoute => switch (role) {
    DemoRole.student => '/dashboard',
    DemoRole.professor => '/professor-dashboard',
    DemoRole.generator => '/generator',
  };
  bool get isStudent => role == DemoRole.student;
  bool get isProfessor => role == DemoRole.professor;
  bool get isGenerator => role == DemoRole.generator;
}

class DemoAuthRepository {
  static final instance = DemoAuthRepository();
  final profileChanges = ValueNotifier<DemoAuthProfile?>(null);
  DemoAuthProfile? get currentProfile => profileChanges.value;
  set currentProfile(DemoAuthProfile? profile) =>
      profileChanges.value = profile;
  String get _profileKey => 'profile_${supabase.auth.currentUser?.id}';

  Future<DemoAuthProfile?> restoreSession() async {
    if (supabase.auth.currentSession == null) return currentProfile = null;
    try {
      return await _loadProfile();
    } catch (error) {
      if (isConnectionError(error)) {
        return currentProfile = await _readCachedProfile();
      }
      return currentProfile = null;
    }
  }

  Future<DemoAuthProfile?> signIn({
    required String identifier,
    required String password,
  }) async {
    final value = identifier.trim().toLowerCase();
    final email = value.contains('@') ? value : '$value@etudiant.faculte.demo';
    try {
      await supabase.auth
          .signInWithPassword(email: email, password: password)
          .timeout(const Duration(seconds: 20));
      return await _loadProfile();
    } on AuthRetryableFetchException {
      rethrow;
    } on AuthException {
      return null;
    }
  }

  bool profileSaved = false;

  Future<DemoAuthProfile?> _loadProfile() async {
    final key = _profileKey;
    final identity = await supabase
        .rpc('resolve_current_identity')
        .timeout(const Duration(seconds: 10));
    final profile = _profileFromIdentity(identity);
    profileSaved =
        profile != null && await OfflineStore.instance.trySave(key, [identity]);
    return currentProfile = profile;
  }

  Future<DemoAuthProfile?> _readCachedProfile() async {
    final rows = await OfflineStore.instance.tryLoad(_profileKey);
    return _profileFromIdentity(rows?.singleOrNull);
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
      accountId: (identity['account_id'] ?? identity['accountId']) as String,
      role: role,
      name: identity['name'] as String,
      group: (identity['group_code'] ?? identity['group']) as String?,
      semester: ((identity['semester_number'] ?? identity['semester']) as num?)
          ?.toInt(),
      studyYear: ((identity['study_year'] ?? identity['studyYear']) as num?)
          ?.toInt(),
    );
  }

  Future<void> signOut() async {
    final key = _profileKey;
    await supabase.auth.signOut();
    currentProfile = null;
    await OfflineStore.instance.remove(key);
  }
}
