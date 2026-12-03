import 'package:emploi_du_temps_de_la_faculte/data/datasources/mock_scolarite_data_source.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef StudentGroupSelection = ({String programCode, String groupCode});

class StudentGroupPreferences {
  static const _groupCodeKey = 'student_group_code';

  Future<StudentGroupSelection> load() async {
    final preferences = await SharedPreferences.getInstance();
    final savedGroupCode = preferences.getString(_groupCodeKey);

    for (final program in MockScolariteDataSource.programs) {
      if (program.groups.contains(savedGroupCode)) {
        return (programCode: program.code, groupCode: savedGroupCode!);
      }
    }

    final defaultProgram = MockScolariteDataSource.programs.first;
    return (
      programCode: defaultProgram.code,
      groupCode: defaultProgram.groups.first,
    );
  }

  Future<bool> save(String programCode, String groupCode) async {
    final program = MockScolariteDataSource.programs.firstWhere(
      (candidate) => candidate.code == programCode,
    );
    if (!program.groups.contains(groupCode)) {
      throw ArgumentError.value(
        groupCode,
        'groupCode',
        'The group must belong to the selected program.',
      );
    }

    final preferences = await SharedPreferences.getInstance();
    return preferences.setString(_groupCodeKey, groupCode);
  }
}
