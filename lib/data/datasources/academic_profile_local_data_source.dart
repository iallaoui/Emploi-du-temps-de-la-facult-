import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/academic_profile.dart';

class AcademicProfileLocalDataSource {
  static const _profileKey = 'academic_profile';

  Future<AcademicProfile?> getSelectedProfile() async {
    final preferences = await SharedPreferences.getInstance();
    final serializedProfile = preferences.getString(_profileKey);
    if (serializedProfile == null) return null;

    final decoded = jsonDecode(serializedProfile);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'Le profil académique enregistré est invalide.',
      );
    }

    return AcademicProfile(
      filiereId: _requiredString(decoded, 'filiereId'),
      semestreId: _requiredString(decoded, 'semestreId'),
      groupeId: _requiredString(decoded, 'groupeId'),
    );
  }

  Future<void> saveSelectedProfile(AcademicProfile profile) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _profileKey,
      jsonEncode({
        'filiereId': profile.filiereId,
        'semestreId': profile.semestreId,
        'groupeId': profile.groupeId,
      }),
    );
  }

  Future<void> clearSelectedProfile() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_profileKey);
  }
}

String _requiredString(Map<String, dynamic> data, String field) {
  final value = data[field];
  if (value is String && value.isNotEmpty) return value;
  throw FormatException('Champ du profil "$field" invalide.');
}
