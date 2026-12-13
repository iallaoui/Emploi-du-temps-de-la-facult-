enum AcademicPeriod { autumn, exams, spring, summerExams }

abstract final class AcademicCalendar {
  static AcademicPeriod periodFor(DateTime date) {
    if (date.month >= 9 && date.month <= 12) return AcademicPeriod.autumn;
    if (date.month == 1) return AcademicPeriod.exams;
    if (date.month >= 2 && date.month <= 5) return AcademicPeriod.spring;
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
}
