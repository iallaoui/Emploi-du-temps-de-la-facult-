import 'package:emploi_du_temps_frontend/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('ouvre directement le tableau de bord', (tester) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FrontendApp());

    expect(find.text('Mes services'), findsOneWidget);
    expect(find.text('SCOLARITÉ'), findsOneWidget);
    expect(find.text('Emploi du temps'), findsNWidgets(2));
    expect(find.text('Annonces'), findsNWidgets(2));
    expect(find.text('Filière & Groupe'), findsNWidgets(2));
  });

  testWidgets('consulte le planning et ouvre le générateur séparément', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FrontendApp());
    await tester.tap(find.text('Emploi du temps').last);
    await tester.pumpAndSettle();

    expect(find.text('Mon planning'), findsOneWidget);
    expect(find.textContaining('séances · INFO-G1'), findsOneWidget);
    expect(find.text('Développement mobile'), findsWidgets);

    await tester.tap(find.text('Générer un planning'));
    await tester.pumpAndSettle();

    expect(find.text('Génération du planning'), findsOneWidget);
    await tester.tap(find.text('Générer le planning'));
    await tester.pumpAndSettle();

    expect(find.text('Planning généré'), findsOneWidget);
    expect(find.textContaining('séances · INFO-G1'), findsOneWidget);
    expect(find.text('Développement mobile'), findsWidgets);

    await tester.tap(find.widgetWithText(FilterChip, 'TP'));
    await tester.pumpAndSettle();

    expect(find.textContaining('TP ·'), findsWidgets);
    expect(find.textContaining('Cours ·'), findsNothing);
    expect(find.textContaining('TD ·'), findsNothing);
  });

  testWidgets('charge le planning du groupe enregistré', (tester) async {
    SharedPreferences.setMockInitialValues({'student_group_code': 'SMA-G2'});
    tester.view.physicalSize = const Size(1366, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FrontendApp());
    await tester.tap(find.text('Emploi du temps').last);
    await tester.pumpAndSettle();

    expect(find.text('Filière SMA · Groupe SMA-G2'), findsOneWidget);
    expect(find.textContaining('séances · SMA-G2'), findsOneWidget);
  });

  testWidgets('le bouton Aujourd’hui affiche le jour courant', (tester) async {
    tester.view.physicalSize = const Size(1366, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FrontendApp());
    await tester.tap(find.text('Emploi du temps').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aujourd’hui'));
    await tester.pumpAndSettle();

    final today = DateTime.now();
    expect(
      tester
          .widget<SegmentedButton<bool>>(find.byType(SegmentedButton<bool>))
          .selected,
      {false},
    );
    if (today.weekday <= DateTime.friday) {
      final weekdayNames = ['Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi'];
      expect(
        find.text(weekdayNames[today.weekday - DateTime.monday]),
        findsOneWidget,
      );
    } else {
      expect(find.text('Aucune séance prévue aujourd’hui.'), findsOneWidget);
    }
  });

  testWidgets('ouvre les annonces et filtre les changements de salle', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FrontendApp());
    await tester.tap(find.text('Annonces').last);
    await tester.pumpAndSettle();

    expect(
      find.text('Changement de salle - TP Développement mobile'),
      findsOneWidget,
    );
    expect(find.text('Rappel du contrôle continu'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'Salles'));
    await tester.pumpAndSettle();

    expect(
      find.text('Changement de salle - TP Développement mobile'),
      findsOneWidget,
    );
    expect(find.text('Rappel du contrôle continu'), findsNothing);
  });

  testWidgets('filtre les annonces selon le groupe enregistré', (tester) async {
    SharedPreferences.setMockInitialValues({'student_group_code': 'SMA-G2'});
    tester.view.physicalSize = const Size(1366, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FrontendApp());
    await tester.tap(find.text('Annonces').last);
    await tester.pumpAndSettle();

    expect(find.text('Mon groupe · SMA-G2'), findsOneWidget);
    expect(
      find.text('Fermeture exceptionnelle de la bibliothèque'),
      findsOneWidget,
    );
    expect(find.text('Rappel du contrôle continu'), findsNothing);

    await tester.tap(find.widgetWithText(FilterChip, 'Toutes les annonces'));
    await tester.pumpAndSettle();

    expect(find.text('Rappel du contrôle continu'), findsOneWidget);
  });

  testWidgets('enregistre le groupe et le précharge dans le générateur', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FrontendApp());
    await tester.tap(find.text('Filière & Groupe').last);
    await tester.pumpAndSettle();

    expect(find.text('Mon groupe'), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<String>), findsNWidgets(2));

    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mathématiques et applications').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('SMA-G2').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer mon groupe'));
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('student_group_code'), 'SMA-G2');

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Emploi du temps').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('séances · SMA-G2'), findsOneWidget);
    await tester.tap(find.text('Générer un planning'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Générer le planning'));
    await tester.pumpAndSettle();

    expect(find.textContaining('séances · SMA-G2'), findsOneWidget);
  });

  testWidgets('navigation relie la connexion et le tableau de bord', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FrontendApp());

    await tester.tap(find.text('Déconnexion'));
    await tester.pumpAndSettle();

    expect(find.text('Connexion'), findsOneWidget);
    expect(find.text('CODE DE SÉCURITÉ'), findsNothing);
    expect(find.text('DEPUIS 1978'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'etudiant@ump.ac.ma',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'motdepasse');
    await tester.tap(find.text('SE CONNECTER'));
    await tester.pumpAndSettle();

    expect(find.text('Mes services'), findsOneWidget);
  });

  testWidgets('le mode professeur ouvre un accueil distinct', (tester) async {
    tester.view.physicalSize = const Size(1366, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FrontendApp());
    await tester.tap(find.text('Déconnexion'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Professeur'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'professeur@ump.ac.ma',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'motdepasse');
    await tester.tap(find.text('SE CONNECTER'));
    await tester.pumpAndSettle();

    expect(find.text('Espace professeur'), findsOneWidget);
    expect(find.text('Bienvenue dans votre espace enseignant'), findsOneWidget);
    expect(find.text('Mes services'), findsNothing);
  });

  testWidgets('consulte et filtre les séances par professeur', (tester) async {
    tester.view.physicalSize = const Size(1366, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FrontendApp());
    await tester.tap(find.text('Déconnexion'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Professeur'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'professeur@ump.ac.ma',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'motdepasse');
    await tester.tap(find.text('SE CONNECTER'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mon agenda'));
    await tester.pumpAndSettle();

    expect(find.text('Mon agenda professeur'), findsOneWidget);
    expect(find.text('Développement mobile'), findsWidgets);
    expect(find.text('Bases de données'), findsWidgets);
    expect(find.text('Réseaux'), findsNothing);

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Professeur démo 2').last);
    await tester.pumpAndSettle();

    expect(find.text('Réseaux'), findsWidgets);
    expect(find.text('Bases de données'), findsNothing);
  });
}
