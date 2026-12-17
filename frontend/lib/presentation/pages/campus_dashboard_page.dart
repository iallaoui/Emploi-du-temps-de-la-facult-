import '../widgets/student_notifications.dart';
import 'package:material_ui/material_ui.dart';
import '../widgets/ump_logo.dart';
import '../widgets/service_tile.dart';
import '../widgets/campus_card.dart';

class CampusDashboardPage extends StatelessWidget {
  const CampusDashboardPage({super.key});

  static const services = [
    ServiceTile(
      title: 'Emploi du temps',
      description: 'Consulter les séances et salles de la semaine',
      icon: Icons.calendar_month_outlined,
      route: '/my-timetable',
    ),
    ServiceTile(
      title: 'Annonces',
      description: 'Changements de salle et avis de scolarité',
      icon: Icons.campaign_outlined,
      route: '/announcements',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final menu = ColoredBox(
      color: UmpCampusColors.darkBrown,
      child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const ListTile(
                    leading: Icon(Icons.school_outlined, color: Colors.white),
                    title: Text(
                      'Faculté des Sciences Oujda',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                  if (wide)
                    const Align(
                      alignment: Alignment.centerRight,
                      child: StudentBell(),
                    ),
                  const Divider(),
                  for (final service in services)
                    ListTile(
                      leading: Icon(service.icon, color: Colors.white),
                      title: Text(
                        service.title,
                        style: const TextStyle(color: Colors.white),
                      ),
                      onTap: () {
                        if (!wide) Navigator.pop(context);
                        Navigator.pushNamed(context, service.route);
                      },
                    ),
                ],
              ),
            ),
            const LogoutButton(),
          ],
        ),
      ),
    );
    return Scaffold(
      backgroundColor: UmpCampusColors.pageBackground,
      appBar: wide
          ? null
          : AppBar(
              title: const Text('SUITE CAMPUS'),
              actions: const [StudentBell()],
              backgroundColor: UmpCampusColors.darkBrown,
              foregroundColor: Colors.white,
            ),
      drawer: wide ? null : Drawer(child: menu),
      body: Row(
        children: [
          if (wide) SizedBox(width: 260, child: menu),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: const CampusCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Mes services',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 22,
                          ),
                        ),
                        SizedBox(height: 12),
                        Text('MON ESPACE ÉTUDIANT'),
                        SizedBox(height: 12),
                        ...services,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
