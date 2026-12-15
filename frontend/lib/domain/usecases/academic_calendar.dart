abstract final class AcademicCalendar {
  static DateTime schoolYearStart(DateTime date) {
    final year = date.month >= 9 ? date.year : date.year - 1;
    return DateTime(year, 9, 1);
  }

  static DateTime schoolYearEnd(DateTime date) {
    final year = date.month >= 9 ? date.year + 1 : date.year;
    return DateTime(year, 7, 31);
  }

  static String schoolYearLabel(DateTime date) {
    final start = schoolYearStart(date).year;
    return '$start-${start + 1}';
  }

  static int studyYear(int semester) => (semester + 1) ~/ 2;

  // Aucune séance pendant les examens et les vacances.
  static int? semesterForYear(int year, DateTime date) {
    if (date.month >= 9) return year * 2 - 1;
    if (date.month >= 2 && date.month <= 6) return year * 2;
    return null;
  }

  static bool semesterIsActive(int semester, DateTime date) =>
      semesterForYear(studyYear(semester), date) == semester;
}
