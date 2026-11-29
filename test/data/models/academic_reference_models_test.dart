import 'package:flutter_test/flutter_test.dart';
import 'package:emploi_du_temps_de_la_faculte/data/models/academic_reference_models.dart';

void main() {
  test('Maps active academic references from Firestore fields', () {
    final filiere = FiliereModel.fromFirestore(
      id: 'smi',
      data: {
        'code': 'SMI',
        'nom': 'Sciences mathématiques et informatique',
        'actif': true,
      },
    );
    final semestre = SemestreModel.fromFirestore(
      id: 's5',
      data: {
        'filiereId': 'smi',
        'code': 'S5',
        'nom': 'Semestre 5',
        'anneeUniversitaire': '2026-2027',
        'actif': true,
      },
    );
    final groupe = GroupeModel.fromFirestore(
      id: 'g1',
      data: {
        'filiereId': 'smi',
        'semestreId': 's5',
        'code': 'G1',
        'nom': 'Groupe 1',
        'actif': true,
      },
    );

    expect(filiere.id, 'smi');
    expect(filiere.active, isTrue);
    expect(semestre.anneeUniversitaire, '2026-2027');
    expect(groupe.semestreId, 's5');
  });

  test('Rejects an invalid Firestore active flag', () {
    expect(
      () => FiliereModel.fromFirestore(
        id: 'smi',
        data: {'code': 'SMI', 'nom': 'Filière SMI', 'actif': 'true'},
      ),
      throwsFormatException,
    );
  });
}
