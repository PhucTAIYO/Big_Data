/// Bản ghi chi tiết từng học phần của sinh viên (collection `ket_qua_hoc_tap`).
class CourseEnrollment {
  const CourseEnrollment({
    required this.recordId,
    required this.studentId,
    required this.courseCode,
    required this.semester,
    required this.attendanceRate,
    required this.assignmentScore,
    required this.midtermScore,
    required this.finalScore,
    required this.studyHoursWeek,
    required this.logins,
    required this.result,
    required this.gpa10,
  });

  final int recordId;
  final String studentId;
  final String courseCode;
  final String semester;
  final double attendanceRate;
  final double assignmentScore;
  final double midtermScore;
  final double finalScore;
  final int studyHoursWeek;
  final int logins;
  final String result;
  final double gpa10;

  String get resultLabel {
    switch (result) {
      case 'Dat':
        return 'Đạt';
      case 'Hoc_lai':
        return 'Học lại';
      case 'Khong_dat':
        return 'Không đạt';
      default:
        return result;
    }
  }

  factory CourseEnrollment.fromJson(Map<String, dynamic> json) {
    return CourseEnrollment(
      recordId: (json['record_id'] as num?)?.toInt() ?? 0,
      studentId: (json['student_id'] ?? '').toString(),
      courseCode: (json['course_code'] ?? '').toString(),
      semester: (json['semester'] ?? '').toString(),
      attendanceRate: (json['attendance_rate'] as num?)?.toDouble() ?? 0.0,
      assignmentScore: (json['assignment_score'] as num?)?.toDouble() ?? 0.0,
      midtermScore: (json['midterm_score'] as num?)?.toDouble() ?? 0.0,
      finalScore: (json['final_score'] as num?)?.toDouble() ?? 0.0,
      studyHoursWeek: (json['study_hours_week'] as num?)?.toInt() ?? 0,
      logins: (json['learning_platform_logins'] as num?)?.toInt() ?? 0,
      result: (json['result'] ?? '').toString(),
      gpa10: (json['gpa10'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
