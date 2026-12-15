import 'package:emploi_du_temps_frontend/main.dart';
import 'package:emploi_du_temps_frontend/data/auth/demo_auth_repository.dart';
import 'package:emploi_du_temps_frontend/presentation/pages/announcements_page.dart';
import 'package:emploi_du_temps_frontend/presentation/pages/campus_dashboard_page.dart';
import 'package:emploi_du_temps_frontend/presentation/pages/professor_dashboard_page.dart';
import 'package:emploi_du_temps_frontend/presentation/widgets/student_notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('La connexion ne propose ni rôle ni annonces', (tester) async {
    await tester.pumpWidget(const FrontendApp());
    expect(find.text('Connexion'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(find.byTooltip('Annonces'), findsNothing);
    expect(find.text('Professeur'), findsNothing);
  });

  testWidgets('Les champs vides sont refusés avant la connexion', (
    tester,
  ) async {
    await tester.pumpWidget(const FrontendApp());
    await tester.ensureVisible(find.text('SE CONNECTER'));
    await tester.tap(find.text('SE CONNECTER'));
    await tester.pumpAndSettle();
    expect(find.text('Veuillez saisir votre mot de passe'), findsOneWidget);
  });

  for (final entry in {
    DemoRole.student: '/dashboard',
    DemoRole.professor: '/professor-dashboard',
    DemoRole.generator: '/generator',
  }.entries) {
    test('Accueil de ${entry.key.name}', () {
      expect(
        DemoAuthProfile(
          accountId: '1',
          role: entry.key,
          name: 'Test',
        ).homeRoute,
        entry.value,
      );
    });
  }

  testWidgets('Le professeur dispose de son agenda sans annonces', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ProfessorDashboardPage()));
    expect(find.text('Mon agenda'), findsOneWidget);
    expect(find.text('Annonces'), findsNothing);
  });

  for (final width in [360, 1280]) {
    testWidgets('Services étudiants à $width pixels', (tester) async {
      await tester.binding.setSurfaceSize(Size(width.toDouble(), 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const MaterialApp(home: CampusDashboardPage()));
      expect(find.text('Emploi du temps'), findsWidgets);
      expect(find.text('Annonces'), findsWidgets);
      expect(find.text('Filière & Groupe'), findsNothing);
      expect(find.text('Générer le planning'), findsNothing);
    });
  }

  Widget inbox({VoidCallback? markRead}) => NoticeInbox(
    rows: const [
      {
        'id': '1',
        'title': 'Algèbre',
        'scope': 'weekly',
        'message': 'Salle TD-3',
      },
      {
        'id': '2',
        'title': 'Analyse',
        'scope': 'permanent',
        'message': 'Amphi 2',
      },
      {
        'id': '3',
        'title': 'Séance annulée',
        'scope': 'weekly',
        'message': 'Physique',
      },
    ],
    unread: 3,
    markRead: markRead ?? () {},
    refresh: () {},
    failed: false,
    child: const MaterialApp(home: AnnouncementsPage()),
  );
  testWidgets('Les filtres et la recherche utilisent les annonces reçues', (
    tester,
  ) async {
    await tester.pumpWidget(inbox());
    await tester.tap(find.text('Définitif').first);
    await tester.pumpAndSettle();
    expect(find.text('Analyse'), findsOneWidget);
    expect(find.text('Algèbre'), findsNothing);
    await tester.tap(find.text('Tout'));
    await tester.enterText(find.byType(TextField), 'td-3');
    await tester.pumpAndSettle();
    expect(find.text('Algèbre'), findsOneWidget);
    expect(find.text('Analyse'), findsNothing);
  });
  testWidgets('La lecture conserve les annonces', (tester) async {
    var calls = 0;
    await tester.pumpWidget(inbox(markRead: () => calls++));
    await tester.tap(find.text('Marquer toutes comme lues'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.text('Algèbre'), findsOneWidget);
  });
}
