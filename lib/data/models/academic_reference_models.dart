import '../../domain/entities/filiere.dart';
import '../../domain/entities/groupe.dart';
import '../../domain/entities/semestre.dart';

class FiliereModel extends Filiere {
  const FiliereModel({
    required super.id,
    required super.code,
    required super.nom,
    required super.active,
  });

  factory FiliereModel.fromFirestore({
    required String id,
    required Map<String, dynamic> data,
  }) {
    return FiliereModel(
      id: id,
      code: _requiredString(data, 'code'),
      nom: _requiredString(data, 'nom'),
      active: _requiredBool(data, 'actif'),
    );
  }
}

class SemestreModel extends Semestre {
  const SemestreModel({
    required super.id,
    required super.filiereId,
    required super.code,
    required super.nom,
    required super.anneeUniversitaire,
    required super.active,
  });

  factory SemestreModel.fromFirestore({
    required String id,
    required Map<String, dynamic> data,
  }) {
    return SemestreModel(
      id: id,
      filiereId: _requiredString(data, 'filiereId'),
      code: _requiredString(data, 'code'),
      nom: _requiredString(data, 'nom'),
      anneeUniversitaire: _requiredString(data, 'anneeUniversitaire'),
      active: _requiredBool(data, 'actif'),
    );
  }
}

class GroupeModel extends Groupe {
  const GroupeModel({
    required super.id,
    required super.filiereId,
    required super.semestreId,
    required super.code,
    required super.nom,
    required super.active,
  });

  factory GroupeModel.fromFirestore({
    required String id,
    required Map<String, dynamic> data,
  }) {
    return GroupeModel(
      id: id,
      filiereId: _requiredString(data, 'filiereId'),
      semestreId: _requiredString(data, 'semestreId'),
      code: _requiredString(data, 'code'),
      nom: _requiredString(data, 'nom'),
      active: _requiredBool(data, 'actif'),
    );
  }
}

String _requiredString(Map<String, dynamic> data, String field) {
  final value = data[field];
  if (value is String) return value;
  throw FormatException('Champ Firestore "$field" invalide.');
}

bool _requiredBool(Map<String, dynamic> data, String field) {
  final value = data[field];
  if (value is bool) return value;
  throw FormatException('Champ Firestore "$field" invalide.');
}
