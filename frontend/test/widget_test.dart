import 'package:emploi_du_temps_frontend/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('ouvre directement le tableau de bord', (tester) async {
    await tester.pumpWidget(const FrontendApp());

    expect(find.text('Mes services'), findsOneWidget);
    expect(find.text('DEMANDES'), findsOneWidget);
    expect(find.text('Emploi du temps'), findsOneWidget);
  });
}
