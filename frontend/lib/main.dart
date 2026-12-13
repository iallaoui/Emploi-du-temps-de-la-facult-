import 'package:flutter/material.dart';

import 'presentation/pages/announcements_page.dart';
import 'presentation/pages/campus_dashboard_page.dart';
import 'presentation/pages/login_page.dart';
import 'presentation/pages/my_timetable_page.dart';
import 'presentation/pages/professor_agenda_page.dart';
import 'presentation/pages/professor_dashboard_page.dart';
import 'presentation/pages/student_group_settings_page.dart';
import 'presentation/pages/timetable_generator_page.dart';
import 'data/supabase_client.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeSupabase();
  runApp(const FrontendApp());
}

class FrontendApp extends StatelessWidget {
  const FrontendApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Emploi du temps - UMP Oujda',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF32170C)),
      ),
      // Main Service entry point: every user starts through the identity gate.
      initialRoute: '/login',
      routes: {
        '/': (_) => const CampusDashboardPage(),
        '/dashboard': (_) => const CampusDashboardPage(),
        '/professor-dashboard': (_) => const ProfessorDashboardPage(),
        '/professor-agenda': (_) => const ProfessorAgendaPage(),
        '/login': (_) => const LoginPage(),
        '/generator': (_) => const TimetableGeneratorPage(),
        '/my-timetable': (_) => const MyTimetablePage(),
        '/announcements': (_) => const AnnouncementsPage(),
        '/student-settings': (_) => const StudentGroupSettingsPage(),
      },
    );
  }
}
