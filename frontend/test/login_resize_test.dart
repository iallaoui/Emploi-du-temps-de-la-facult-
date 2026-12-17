import 'package:flutter/foundation.dart';
import 'package:emploi_du_temps_frontend/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('La connexion reste utilisable après redimensionnement', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    await tester.pumpWidget(const FrontendApp());
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '26000001');
    for (final width in [839.0, 375.0, 320.0, 850.0, 375.0]) {
      await tester.binding.setSurfaceSize(Size(width, 872));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Annonces'), findsNothing);
      expect(tester.takeException(), isNull);
      expect(find.byType(ErrorWidget), findsNothing);
      expect(find.text('26000001'), findsOneWidget);
    }
  });
}
