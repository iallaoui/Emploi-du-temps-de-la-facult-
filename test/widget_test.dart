import 'package:flutter_test/flutter_test.dart';
import 'package:emploi_du_temps_de_la_faculte/app/app.dart';

void main() {
  testWidgets('Displays the application home page', (tester) async {
    await tester.pumpWidget(const EmploiDuTempsApp());

    expect(find.text('Emploi du temps'), findsOneWidget);
    expect(find.text('Bienvenue'), findsOneWidget);
    expect(find.text('Initialisation du projet terminée.'), findsOneWidget);
  });
}
