import 'package:emploi_du_temps_frontend/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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

  testWidgets('ouvre le générateur et affiche les séances calculées', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FrontendApp());
    await tester.tap(find.text('Emploi du temps').last);
    await tester.pumpAndSettle();

    expect(find.text('Génération du planning'), findsOneWidget);
    await tester.tap(find.text('Générer le planning'));
    await tester.pumpAndSettle();

    expect(find.text('Planning généré'), findsOneWidget);
    expect(find.textContaining('séances · INFO-G1'), findsOneWidget);
    expect(find.text('Développement mobile'), findsWidgets);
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
}
