import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'app/app.dart';
import 'data/datasources/academic_catalog_firestore_data_source.dart';
import 'data/datasources/academic_profile_local_data_source.dart';
import 'data/datasources/timetable_firestore_data_source.dart';
import 'data/repositories/academic_catalog_repository_impl.dart';
import 'data/repositories/academic_profile_repository_impl.dart';
import 'data/repositories/timetable_repository_impl.dart';
import 'domain/repositories/academic_catalog_repository.dart';
import 'domain/repositories/academic_profile_repository.dart';
import 'domain/repositories/timetable_repository.dart';
// À décommenter après `flutterfire configure` :
// import 'firebase_options.dart';

const _useFirebase = bool.fromEnvironment(
  'USE_FIREBASE',
  defaultValue: false,
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Dates et calendrier en français.
  await initializeDateFormatting('fr_FR');
  Intl.defaultLocale = 'fr_FR';

  if (!_useFirebase) {
    runApp(const EmploiDuTempsApp());
    return;
  }

  try {
    await Firebase.initializeApp(
      // options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (error) {
    runApp(_StartupErrorApp(error: error));
    return;
  }

  final firestore = FirebaseFirestore.instance;
  // Cache local : permet de consulter le planning sans connexion.
  firestore.settings = const Settings(persistenceEnabled: true);

  runApp(
    MultiProvider(
      providers: [
        Provider<AcademicCatalogRepository>(
          create: (_) => AcademicCatalogRepositoryImpl(
            AcademicCatalogFirestoreDataSource(firestore),
          ),
        ),
        Provider<AcademicProfileRepository>(
          create: (_) => AcademicProfileRepositoryImpl(
            AcademicProfileLocalDataSource(),
          ),
        ),
        Provider<TimetableRepository>(
          create: (_) => TimetableRepositoryImpl(
            TimetableFirestoreDataSource(firestore),
          ),
        ),
        // Nous ajouterons ici ChangeNotifierProvider<TimetableController> à l'étape suivante.
      ],
      child: const EmploiDuTempsApp(),
    ),
  );
}

class _StartupErrorApp extends StatelessWidget {
  const _StartupErrorApp({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Impossible de démarrer Firebase.\n\n$error',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
