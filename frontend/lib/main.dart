import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'presentation/pages/announcements_page.dart';
import 'presentation/pages/campus_dashboard_page.dart';
import 'presentation/pages/login_page.dart';
import 'presentation/pages/my_timetable_page.dart';
import 'presentation/pages/professor_agenda_page.dart';
import 'presentation/pages/professor_dashboard_page.dart';
import 'presentation/pages/timetable_generator_page.dart';
import 'presentation/pages/admin_changes_page.dart';
import 'data/supabase_client.dart';
import 'data/auth/demo_auth_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR');
  await initializeSupabase();
  // Restore the Main Service identity before Flutter chooses the first route.
  // This prevents a browser refresh from briefly/incorrectly sending an
  // already authenticated user back to the login page.
  final profile = await DemoAuthRepository.instance.restoreSession();
  runApp(FrontendApp(initialProfile: profile));
}

class FrontendApp extends StatelessWidget {
  const FrontendApp({super.key, this.initialProfile});

  final DemoAuthProfile? initialProfile;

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
      initialRoute: _initialRoute(initialProfile),
      routes: {'/login': (_) => const LoginPage()},
      onGenerateRoute: _guardedRoute,
    );
  }

  static String _initialRoute(DemoAuthProfile? profile) => switch (profile?.role) {
    DemoRole.student => '/dashboard',
    DemoRole.professor => '/professor-dashboard',
    DemoRole.generator => '/generator',
    null => '/login',
  };
}

Route<dynamic>? _guardedRoute(RouteSettings settings) {
  final profile = DemoAuthRepository.instance.currentProfile;
  final path = settings.name ?? '/login';
  final page = switch (path) {
    '/' ||
    '/dashboard' when profile?.isStudent == true => const CampusDashboardPage(),
    '/professor-dashboard' when profile?.isProfessor == true =>
      const ProfessorDashboardPage(),
    '/professor-agenda' when profile?.isProfessor == true =>
      const ProfessorAgendaPage(),
    '/generator' when profile?.isGenerator == true =>
      const TimetableGeneratorPage(),
    '/admin/changes' when profile?.isGenerator == true =>
        const AdminChangesPage(),
    '/my-timetable' when profile?.isStudent == true => const MyTimetablePage(),
    '/announcements' when profile != null => const AnnouncementsPage(),
    _ => const LoginPage(),
  };
  return MaterialPageRoute(builder: (_) => page, settings: settings);
}
