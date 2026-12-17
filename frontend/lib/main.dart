import 'presentation/widgets/student_notifications.dart';
import 'package:material_ui/material_ui.dart';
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
  final auth = DemoAuthRepository.instance;
  final profile = await auth.restoreSession();
  runApp(FrontendApp(initialProfile: profile));
  if (profile != null && !profile.isGenerator) {
    await auth.refreshRestoredProfile(profile);
    final fresh = auth.currentProfile;
    if (fresh?.role != profile.role ||
        fresh?.accountId != profile.accountId ||
        fresh?.group != profile.group ||
        fresh?.studyYear != profile.studyYear ||
        fresh?.semester != profile.semester) {
      campusNavigator.currentState?.pushNamedAndRemoveUntil(
        fresh?.homeRoute ?? '/login',
        (_) => false,
      );
    }
  }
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
      navigatorKey: campusNavigator,
      initialRoute: initialProfile?.homeRoute ?? '/login',
      onGenerateInitialRoutes: (route) => [
        _guardedRoute(RouteSettings(name: route)),
      ],
      onGenerateRoute: _guardedRoute,
      builder: (context, child) => ValueListenableBuilder(
        valueListenable: DemoAuthRepository.instance.profileChanges,
        child: child,
        builder: (context, profile, child) => StudentNotifications(
          account: profile?.isStudent == true ? profile!.accountId : null,
          child: child!,
        ),
      ),
    );
  }
}

Route<dynamic> _guardedRoute(RouteSettings settings) {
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
    '/announcements' when profile?.isStudent == true =>
      const AnnouncementsPage(),
    _ => const LoginPage(),
  };
  return MaterialPageRoute(builder: (_) => page, settings: settings);
}
