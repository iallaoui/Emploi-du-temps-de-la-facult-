import 'package:emploi_du_temps_frontend/main.dart';
import 'package:emploi_du_temps_frontend/data/auth/demo_auth_repository.dart';
import 'package:emploi_du_temps_frontend/presentation/pages/announcements_page.dart';
import 'package:emploi_du_temps_frontend/presentation/pages/campus_dashboard_page.dart';
import 'package:emploi_du_temps_frontend/presentation/pages/login_page.dart';
import 'package:emploi_du_temps_frontend/presentation/widgets/service_tile.dart';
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
    DemoRole.professor: '/professor-agenda',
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

  for (final width in [320.0, 1024.0]) {
    testWidgets('Agenda et demandes à $width pixels', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 700);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      var opened = false;
      Widget home({bool admin = false, int count = 0}) => MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            appBar: homeAppBar(
              context,
              admin ? 'Génération du planning' : 'Mon agenda professeur',
              pendingCount: count,
              onRequests: admin ? () => opened = true : null,
            ),
          ),
        ),
      );
      await tester.pumpWidget(home());
      expect(find.byType(LogoutButton), findsOneWidget);
      expect(find.byType(BackButton), findsNothing);
      expect(find.byIcon(Icons.fact_check_outlined), findsNothing);
      expect(find.text('Annonces'), findsNothing);
      await tester.pumpWidget(home(admin: true, count: 3));
      expect(find.text('3'), findsOneWidget);
      await tester.tap(
        width < 520 ? find.byTooltip('Demandes') : find.text('Demandes'),
      );
      expect(opened, isTrue);
      await tester.pumpWidget(home(admin: true));
      await tester.pumpAndSettle();
      expect(find.text('0'), findsNothing);
      expect(find.text('3'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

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

  testWidgets('Connexion puis redimensionnement avec la cloche étudiante', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(1299, 961));
    await tester.pumpWidget(
      MaterialApp(
        home: const LoginPage(),
        routes: {
          '/dashboard': (_) => const CampusDashboardPage(),
          '/announcements': (_) => const AnnouncementsPage(),
        },
        builder: (context, child) => NoticeInbox(
          rows: const [],
          unread: 2,
          markRead: () {},
          refresh: () {},
          failed: false,
          child: child!,
        ),
      ),
    );
    expect(find.byType(StudentBell), findsNothing);
    Navigator.of(
      tester.element(find.byType(LoginPage)),
    ).pushNamedAndRemoveUntil('/dashboard', (_) => false);
    await tester.pumpAndSettle();
    for (final width in [1299.0, 375.0, 1299.0, 320.0]) {
      await tester.binding.setSurfaceSize(Size(width, 872));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(ErrorWidget), findsNothing);
      expect(find.byType(StudentBell), findsOneWidget);
    }
    expect(find.text('2'), findsOneWidget);
    await tester.tap(find.byTooltip('Annonces'));
    await tester.pumpAndSettle();
    expect(find.byType(AnnouncementsPage), findsOneWidget);
    expect(find.byTooltip('Actualiser les annonces'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final bell in [true, false]) {
    testWidgets('Compteur après ouverture par ${bell ? "cloche" : "menu"}', (
      tester,
    ) async {
      final count = ValueNotifier(2);
      addTearDown(count.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: const CampusDashboardPage(),
          routes: {'/announcements': (_) => const AnnouncementsPage()},
          builder: (_, child) => ValueListenableBuilder<int>(
            valueListenable: count,
            child: child,
            builder: (_, unread, child) => NoticeInbox(
              rows: const [],
              unread: unread,
              markRead: () => count.value = 0,
              refresh: () {},
              failed: false,
              child: child!,
            ),
          ),
        ),
      );
      expect(find.text('2'), findsOneWidget);
      await tester.tap(
        bell ? find.byTooltip('Annonces') : find.text('Annonces').last,
      );
      await tester.pumpAndSettle();
      expect(find.byType(AnnouncementsPage), findsOneWidget);
      expect(count.value, 0);
      expect(find.text('2'), findsNothing);
      count.value = 1;
      await tester.pumpAndSettle();
      expect(count.value, 0);
      Navigator.pop(tester.element(find.byType(AnnouncementsPage)));
      await tester.pumpAndSettle();
      count.value = 1;
      await tester.pumpAndSettle();
      expect(find.text('1'), findsOneWidget);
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
    expect(calls, 1);
    await tester.tap(find.text('Tout'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.text('Algèbre'), findsOneWidget);
  });
}
