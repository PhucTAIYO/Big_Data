/// Thống kê theo từng học phần (tương ứng `/api/courses`).
class CourseStat {
  const CourseStat({
    required this.course,
    required this.n,
    required this.gpa,
    this.att = 0.0,
    required this.failPct,
    required this.relearnPct,
  });

  final String course;
  final int n;
  final double gpa;
  final double att;
  final double failPct;
  final double relearnPct;

  factory CourseStat.fromJson(Map<String, dynamic> json) {
    return CourseStat(
      course: (json['course'] ?? json['course_code'] ?? '').toString(),
      n: (json['n'] as num?)?.toInt() ?? 0,
      gpa: (json['gpa'] as num?)?.toDouble() ?? 0.0,
      att: (json['att'] as num?)?.toDouble() ?? 0.0,
      failPct: (json['fail_pct'] as num?)?.toDouble() ?? 0.0,
      relearnPct: (json['relearn_pct'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

/// Thống kê theo từng học kỳ (tương ứng `/api/semesters`).
class SemesterStat {
  const SemesterStat({
    required this.semester,
    required this.n,
    required this.gpa,
    required this.att,
    required this.failPct,
    required this.relearnPct,
  });

  final String semester;
  final int n;
  final double gpa;
  final double att;
  final double failPct;
  final double relearnPct;

  factory SemesterStat.fromJson(Map<String, dynamic> json) {
    return SemesterStat(
      semester: (json['semester'] ?? '').toString(),
      n: (json['n'] as num?)?.toInt() ?? 0,
      gpa: (json['gpa'] as num?)?.toDouble() ?? 0.0,
      att: (json['att'] as num?)?.toDouble() ?? 0.0,
      failPct: (json['fail_pct'] as num?)?.toDouble() ?? 0.0,
      relearnPct: (json['relearn_pct'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
