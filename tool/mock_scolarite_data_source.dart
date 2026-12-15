import 'package:emploi_du_temps_frontend/domain/entities/weekly_timetable.dart';

export 'package:emploi_du_temps_frontend/domain/entities/weekly_timetable.dart'
    show CampusRoom, HourBlock, RoomKind, SessionKind, TeachingAssignment;

enum CampusRole { student, teacher, admin }

typedef CampusProfile = ({String name, CampusRole role, String? group});
typedef CampusModule = ({String code, String title});
typedef CampusProgram = ({String code, String name, List<String> groups});

/// Simulates the identities and academic records supplied by campus services.
/// The account ID selects a demo fixture. It is not a login credential.
class MockScolariteDataSource {
  static const List<CampusProgram> programs = [
    (code: 'INFO', name: 'Informatique', groups: ['INFO-G1', 'INFO-G2']),
    (
      code: 'SMA',
      name: 'Mathématiques et applications',
      groups: ['SMA-G1', 'SMA-G2'],
    ),
  ];

  static final groupsByProgram = Map<String, List<String>>.unmodifiable({
    for (final program in programs) program.code: program.groups,
  });

  static const _studentsPerProgram = 10;

  static final Map<String, CampusProfile> _profiles = {
    for (final (programIndex, program) in programs.indexed)
      for (var index = 0; index < _studentsPerProgram; index++)
        'demo-etudiant-${programIndex * _studentsPerProgram + index + 1}': (
          name:
              'Étudiant démo ${programIndex * _studentsPerProgram + index + 1}',
          role: CampusRole.student,
          group: program
              .groups[index * program.groups.length ~/ _studentsPerProgram],
        ),
    for (var number = 1; number <= 13; number++)
      'demo-prof-$number': (
        name: 'Professeur démo $number',
        role: CampusRole.teacher,
        group: null,
      ),
    'demo-admin': (
      name: 'Administration démo',
      role: CampusRole.admin,
      group: null,
    ),
  };

  static const Map<String, CampusModule> catalog = {
    'MOB': (code: 'MOB', title: 'Développement mobile'),
    'BDD': (code: 'BDD', title: 'Bases de données'),
    'RES': (code: 'RES', title: 'Réseaux'),
    'ALG': (code: 'ALG', title: 'Algorithmique'),
    'SYS': (code: 'SYS', title: 'Systèmes d’exploitation'),
    'STA': (code: 'STA', title: 'Statistiques'),
    'ANA': (code: 'ANA', title: 'Analyse'),
    'ALB': (code: 'ALB', title: 'Algèbre'),
    'PRO': (code: 'PRO', title: 'Probabilités'),
    'NUM': (code: 'NUM', title: 'Analyse numérique'),
  };

  static const _course = [SessionKind.lecture];
  static const _courseAndLab = [SessionKind.lecture, SessionKind.practical];
  static const _courseAndTutorial = [SessionKind.lecture, SessionKind.tutorial];

  /// A repeated type adds another two-hour session per week for its audience.
  static const List<TeachingAssignment> assignments = [
    (
      program: 'INFO',
      moduleTitle: null,
      semester: 6,
      moduleCode: 'MOB',
      teacherId: 'demo-prof-1',
      sessions: [
        SessionKind.lecture,
        SessionKind.practical,
        SessionKind.practical,
      ],
    ),
    (
      program: 'INFO',
      moduleTitle: null,
      semester: 5,
      moduleCode: 'BDD',
      teacherId: 'demo-prof-1',
      sessions: _courseAndTutorial,
    ),
    (
      program: 'INFO',
      moduleTitle: null,
      semester: 5,
      moduleCode: 'RES',
      teacherId: 'demo-prof-2',
      sessions: _courseAndLab,
    ),
    (
      program: 'INFO',
      moduleTitle: null,
      semester: 3,
      moduleCode: 'ALG',
      teacherId: 'demo-prof-3',
      sessions: _courseAndTutorial,
    ),
    (
      program: 'INFO',
      moduleTitle: null,
      semester: 4,
      moduleCode: 'SYS',
      teacherId: 'demo-prof-4',
      sessions: _courseAndLab,
    ),
    (
      program: 'INFO',
      moduleTitle: null,
      semester: 1,
      moduleCode: 'STA',
      teacherId: 'demo-prof-5',
      sessions: _course,
    ),
    (
      program: 'SMA',
      moduleTitle: null,
      semester: 1,
      moduleCode: 'STA',
      teacherId: 'demo-prof-5',
      sessions: _course,
    ),
    (
      program: 'SMA',
      moduleTitle: null,
      semester: 1,
      moduleCode: 'ANA',
      teacherId: 'demo-prof-6',
      sessions: _courseAndTutorial,
    ),
    (
      program: 'SMA',
      moduleTitle: null,
      semester: 2,
      moduleCode: 'ALB',
      teacherId: 'demo-prof-7',
      sessions: _course,
    ),
    (
      program: 'SMA',
      moduleTitle: null,
      semester: 3,
      moduleCode: 'PRO',
      teacherId: 'demo-prof-8',
      sessions: _course,
    ),
    (
      program: 'SMA',
      moduleTitle: null,
      semester: 4,
      moduleCode: 'NUM',
      teacherId: 'demo-prof-9',
      sessions: _courseAndLab,
    ),
  ];

  static final rooms = List<CampusRoom>.unmodifiable([
    for (var number = 1; number <= 3; number++)
      (code: 'AMPHI-$number', kind: RoomKind.amphitheater),
    for (var number = 1; number <= 4; number++)
      (code: 'SALLE-$number', kind: RoomKind.classroom),
    for (var number = 1; number <= 4; number++)
      (code: 'TP-$number', kind: RoomKind.lab),
    for (var number = 1; number <= 4; number++)
      (code: 'TD-$number', kind: RoomKind.tutorialRoom),
  ]);

  static const dailyBlocks = campusHourBlocks;

  static bool roomSupports(RoomKind room, SessionKind session) =>
      roomSupportsSession(room, session);

  List<String> get demoAccountIds => List.unmodifiable(_profiles.keys);

  CampusProfile? profileFor(String accountId) => _profiles[accountId];

  List<CampusModule> modulesFor(String accountId) {
    final profile = profileFor(accountId);
    if (profile == null) return const [];

    final codes = switch (profile.role) {
      CampusRole.student =>
        assignments
            .where(
              (assignment) =>
                  groupsByProgram[assignment.program]!.contains(profile.group),
            )
            .map((assignment) => assignment.moduleCode),
      CampusRole.teacher =>
        assignments
            .where((assignment) => assignment.teacherId == accountId)
            .map((assignment) => assignment.moduleCode),
      CampusRole.admin => catalog.keys,
    };

    return [for (final code in codes.toSet()) catalog[code]!];
  }
}
