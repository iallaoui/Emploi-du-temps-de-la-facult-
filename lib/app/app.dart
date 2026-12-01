import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../presentation/pages/home_page.dart';

class EmploiDuTempsApp extends StatelessWidget {
  const EmploiDuTempsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Emploi du temps',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const HomePage(),
    );
  }
}
