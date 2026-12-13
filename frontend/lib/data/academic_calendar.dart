enum AcademicPeriod { autumn, exams, spring, summerExams }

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

  static AcademicPeriod periodFor(DateTime date) {
    if (date.month >= 9 && date.month <= 12) return AcademicPeriod.autumn;
    if (date.month == 1) return AcademicPeriod.exams;
    if (date.month >= 2 && date.month <= 6) return AcademicPeriod.spring;
    return AcademicPeriod.summerExams;
  }

  static String labelFor(DateTime date) => switch (periodFor(date)) {
    AcademicPeriod.autumn => 'Semestres impairs : S1 · S3 · S5',
    AcademicPeriod.exams => 'Période des examens',
    AcademicPeriod.spring => 'Semestres pairs : S2 · S4 · S6',
    AcademicPeriod.summerExams => 'Examens et vacances',
  };

  static bool semesterIsActive(int semester, DateTime date) {
    return switch (periodFor(date)) {
      AcademicPeriod.autumn => semester.isOdd,
      AcademicPeriod.spring => semester.isEven,
      AcademicPeriod.exams || AcademicPeriod.summerExams => false,
    };
  }

  static int displaySemester(int baseSemester, DateTime date) {
    if (periodFor(date) == AcademicPeriod.spring && baseSemester.isOdd) {
      return baseSemester + 1;
    }
    return baseSemester;
  }
}
