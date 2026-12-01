import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/academic_reference_models.dart';

class AcademicCatalogFirestoreDataSource {
  AcademicCatalogFirestoreDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  Stream<List<FiliereModel>> watchActiveFilieres() {
    return _firestore
        .collection('filieres')
        .where('actif', isEqualTo: true)
        .orderBy('code')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (document) => FiliereModel.fromFirestore(
                  id: document.id,
                  data: document.data(),
                ),
              )
              .toList(growable: false),
        );
  }

  Stream<List<SemestreModel>> watchActiveSemestres(String filiereId) {
    return _firestore
        .collection('semestres')
        .where('filiereId', isEqualTo: filiereId)
        .where('actif', isEqualTo: true)
        .orderBy('code')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (document) => SemestreModel.fromFirestore(
                  id: document.id,
                  data: document.data(),
                ),
              )
              .toList(growable: false),
        );
  }

  Stream<List<GroupeModel>> watchActiveGroupes({
    required String filiereId,
    required String semestreId,
  }) {
    return _firestore
        .collection('groupes')
        .where('filiereId', isEqualTo: filiereId)
        .where('semestreId', isEqualTo: semestreId)
        .where('actif', isEqualTo: true)
        .orderBy('code')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (document) => GroupeModel.fromFirestore(
                  id: document.id,
                  data: document.data(),
                ),
              )
              .toList(growable: false),
        );
  }
}
