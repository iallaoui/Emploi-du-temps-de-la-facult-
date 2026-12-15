import 'package:material_ui/material_ui.dart';
import '../widgets/ump_logo.dart';
import '../widgets/service_tile.dart';

class ProfessorDashboardPage extends StatelessWidget {
  const ProfessorDashboardPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: UmpCampusColors.pageBackground,
    appBar: AppBar(
      automaticallyImplyLeading: false,
      foregroundColor: Colors.white,
      backgroundColor: UmpCampusColors.darkBrown,
      title: const Text('Espace professeur'),
      actions: [LogoutButton(compact: MediaQuery.sizeOf(context).width < 520)],
    ),
    body: const Align(
      alignment: Alignment.topCenter,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: SizedBox(
          width: 1050,
          child: ServiceTile(
            title: 'Mon agenda',
            description:
                'Consulter les cours, TD et TP qui vous sont attribués.',
            icon: Icons.calendar_month_outlined,
            route: '/professor-agenda',
          ),
        ),
      ),
    ),
  );
}
