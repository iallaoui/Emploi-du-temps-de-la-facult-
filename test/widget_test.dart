import 'package:flutter_test/flutter_test.dart';
import 'package:emploi_du_temps_de_la_faculte/main.dart' as app;

void main() {
  testWidgets('Displays the shared student dashboard', (tester) async {
    app.main();
    await tester.pumpAndSettle();

    expect(find.text('Mes services'), findsOneWidget);
    expect(find.text('Emploi du temps'), findsWidgets);
  });
}
