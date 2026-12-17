import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../notification_repository.dart';
import '../offline_store.dart';
import '../supabase_client.dart';
import '../supabase_timetable_repository.dart';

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
  bool offlineReady = false;

  Future<DemoAuthProfile?> restoreSession() async {
    final uid = supabase.auth.currentSession?.user.id;
    if (uid == null) return currentProfile = null;
    final rows = await OfflineStore.instance.tryLoad('profile_$uid');
    try {
      final saved = _profileFromIdentity(rows?.singleOrNull);
      if (saved != null &&
          !saved.isGenerator &&
          supabase.auth.currentUser?.id == uid) {
        return currentProfile = saved;
      }
    } catch (_) {
      // Un ancien profil illisible doit être resynchronisé.
    }
    try {
      return currentProfile = await _loadProfile(uid);
    } catch (_) {
      return currentProfile = null;
    }
  }

  Future<void> refreshRestoredProfile(DemoAuthProfile saved) async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null || saved.isGenerator || currentProfile != saved) return;
    try {
      final fresh = await _loadProfile(uid);
      if (currentProfile != saved || supabase.auth.currentUser?.id != uid) {
        return;
      }
      currentProfile = fresh;
      if (fresh != null && !fresh.isGenerator) {
        unawaited(_syncCalendar());
      }
    } catch (error) {
      // Une interruption du réseau ne ferme pas la session locale.
      if (currentProfile == saved &&
          (supabase.auth.currentSession == null ||
              error is AuthException && !isConnectionError(error) ||
              error is PostgrestException && error.code == 'PGRST301')) {
        currentProfile = null;
      }
    }
  }

  Future<DemoAuthProfile?> signIn({
    required String identifier,
    required String password,
  }) async {
    offlineReady = false;
    final value = identifier.trim().toLowerCase();
    final email = value.contains('@') ? value : '$value@etudiant.faculte.demo';
    try {
      final response = await supabase.auth
          .signInWithPassword(email: email, password: password)
          .timeout(const Duration(seconds: 20));
      final uid = response.user?.id;
      if (uid == null) return null;
      final profile = await _loadProfile(uid);
      if (profile != null && !profile.isGenerator) {
        final results = await Future.wait([
          _syncCalendar(),
          if (profile.isStudent) _syncInbox(profile.accountId),
        ]);
        offlineReady = _profileSaved && results.every((saved) => saved);
      }
      if (supabase.auth.currentUser?.id != uid) return null;
      return currentProfile = profile;
    } on AuthRetryableFetchException {
      rethrow;
    } on AuthException {
      return null;
    }
  }

  Future<bool> _syncCalendar() async {
    try {
      final planning = SupabaseTimetableRepository();
      await planning.sessions();
      return planning.calendarSaved;
    } catch (error) {
      debugPrint(
        'Synchronisation du planning indisponible (${error.runtimeType})',
      );
      return false;
    }
  }

  Future<bool> _syncInbox(String account) async {
    try {
      await NotificationRepository.current(
        account,
      ).refresh(requireOnline: true);
      return true;
    } catch (error) {
      debugPrint(
        'Synchronisation des annonces indisponible (${error.runtimeType})',
      );
      return false;
    }
  }

  bool _profileSaved = false;

  Future<DemoAuthProfile?> _loadProfile(String uid) async {
    final identity = await supabase
        .rpc('resolve_current_identity')
        .timeout(const Duration(seconds: 10));
    if (supabase.auth.currentUser?.id != uid) return null;
    final profile = _profileFromIdentity(identity);
    if (profile == null) {
      await OfflineStore.instance.remove('profile_$uid');
      return null;
    }
    _profileSaved = await OfflineStore.instance.trySave('profile_$uid', [
      identity,
    ]);
    return profile;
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
    final key = 'profile_${supabase.auth.currentUser?.id}';
    try {
      await supabase.auth.signOut().timeout(const Duration(seconds: 5));
    } catch (error) {
      if (supabase.auth.currentSession != null || !isConnectionError(error)) {
        rethrow;
      }
    }
    currentProfile = null;
    offlineReady = false;
    await OfflineStore.instance.remove(key);
  }
}
