import 'dart:io';

import 'package:emploi_du_temps_frontend/data/datasources/mock_scolarite_data_source.dart';

void main() {
  final scolarite = MockScolariteDataSource();
  final profiles = scolarite.demoAccountIds.map(scolarite.profileFor).nonNulls;

  for (final program in MockScolariteDataSource.programs) {
    stdout.writeln(program.name);
    for (final group in program.groups) {
      final students = profiles.where((profile) => profile.group == group);
      stdout.writeln('  $group : ${students.length} étudiants');
    }
  }

  final teachers = profiles.where(
    (profile) => profile.role == CampusRole.teacher,
  );
  stdout.writeln('${teachers.length} professeurs');
  for (final kind in RoomKind.values) {
    final rooms = MockScolariteDataSource.rooms.where(
      (room) => room.kind == kind,
    );
    stdout.writeln('${rooms.length} ${kind.name}');
  }

  final hours = MockScolariteDataSource.dailyBlocks.map(
    (block) => '${block.startHour}h–${block.endHour}h',
  );
  stdout.writeln('Créneaux : ${hours.join(', ')}\n');

  for (final accountId in scolarite.demoAccountIds) {
    final profile = scolarite.profileFor(accountId)!;
    final group = profile.group == null ? '' : ' / ${profile.group}';
    final modules = scolarite.modulesFor(accountId);

    stdout.writeln('${profile.name} (${profile.role.name}$group)');
    stdout.writeln('  ${modules.map((module) => module.title).join(', ')}');
  }
}
