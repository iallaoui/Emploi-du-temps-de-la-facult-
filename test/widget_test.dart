import 'package:flutter_test/flutter_test.dart';
import 'package:emploi_du_temps_frontend/main.dart';

void main() {
  testWidgets('Une session absente ouvre la connexion', (tester) async {
    await tester.pumpWidget(const FrontendApp());
    expect(find.text('Connexion'), findsOneWidget);
    expect(find.text('Mes services'), findsNothing);
    expect(find.byTooltip('Annonces'), findsNothing);
  });
}
