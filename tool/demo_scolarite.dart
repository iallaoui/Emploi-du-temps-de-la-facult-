import '../lib/data/datasources/mock_scolarite_data_source.dart';

void main() {
  final scolarite = MockScolariteDataSource();
  final profiles = scolarite.demoAccountIds.map(scolarite.profileFor).nonNulls;

  for (final program in MockScolariteDataSource.programs) {
    print(program.name);
    for (final group in program.groups) {
      final students = profiles.where((profile) => profile.group == group);
      print('  $group : ${students.length} étudiants');
    }
  }

  final teachers = profiles.where(
    (profile) => profile.role == CampusRole.teacher,
  );
  print('${teachers.length} professeurs');
  for (final kind in RoomKind.values) {
    final rooms = MockScolariteDataSource.rooms.where(
      (room) => room.kind == kind,
    );
    print('${rooms.length} ${kind.name}');
  }

  final hours = MockScolariteDataSource.dailyBlocks.map(
    (block) => '${block.startHour}h–${block.endHour}h',
  );
  print('Créneaux : ${hours.join(', ')}\n');

  for (final accountId in scolarite.demoAccountIds) {
    final profile = scolarite.profileFor(accountId)!;
    final group = profile.group == null ? '' : ' / ${profile.group}';
    final modules = scolarite.modulesFor(accountId);

    print('${profile.name} (${profile.role.name}$group)');
    print('  ${modules.map((module) => module.title).join(', ')}');
  }
}
