import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../lib/presentation/pages/campus_dashboard_page.dart';
import '../../lib/presentation/pages/login_page.dart';

void main() {
  testWidgets('LoginPage displays UMP branding and form fields', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: LoginPage()),
    );

    expect(find.text('Connexion'), findsOneWidget);
    expect(find.text('EMAIL OU IDENTIFIANT'), findsOneWidget);
    expect(find.text('MOT DE PASSE'), findsOneWidget);
    expect(find.text('CODE DE SÉCURITÉ'), findsOneWidget);
    expect(find.text('SE CONNECTER'), findsOneWidget);
  });

  testWidgets('CampusDashboardPage displays sidebar and services', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: CampusDashboardPage()),
    );

    expect(find.text('SUITE CAMPUS'), findsWidgets);
    expect(find.text('Mes services'), findsOneWidget);
    expect(find.text('DEMANDES'), findsOneWidget);
    expect(find.text('Emploi du temps'), findsOneWidget);
  });
}
