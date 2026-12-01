import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:emploi_du_temps_de_la_faculte/data/datasources/academic_profile_local_data_source.dart';
import 'package:emploi_du_temps_de_la_faculte/domain/entities/academic_profile.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AcademicProfileLocalDataSource dataSource;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    dataSource = AcademicProfileLocalDataSource();
  });

  test('Returns null when no academic profile has been saved', () async {
    expect(await dataSource.getSelectedProfile(), isNull);
  });

  test('Persists and clears the selected academic profile', () async {
    const profile = AcademicProfile(
      filiereId: 'smi',
      semestreId: 's5',
      groupeId: 'g1',
    );

    await dataSource.saveSelectedProfile(profile);
    expect(await dataSource.getSelectedProfile(), isA<AcademicProfile>());
    expect((await dataSource.getSelectedProfile())?.groupeId, 'g1');

    await dataSource.clearSelectedProfile();
    expect(await dataSource.getSelectedProfile(), isNull);
  });

  test('Rejects a corrupted saved academic profile', () async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('academic_profile', '{"filiereId":"smi"}');

    await expectLater(dataSource.getSelectedProfile(), throwsFormatException);
  });
}
