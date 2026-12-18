import '../models/alert_config.dart';
import '../models/student_record.dart';

class StudentAssessment {
  const StudentAssessment({
    required this.student,
    required this.level,
    required this.reasons,
  });

  final StudentRecord student;
  final RiskLevel level;
  final List<String> reasons;
}

class DistributionBand {
  const DistributionBand({
    required this.index,
    required this.label,
    required this.cao,
    required this.tb,
    required this.thap,
  });

  final int index;
  final String label;
  final int cao;
  final int tb;
  final int thap;

  int get total => cao + tb + thap;
}

class AlertCalculator {
  static const List<String> gpaBandLabels = [
    'Dưới 4 điểm',
    'Từ 4 đến 5',
    'Từ 5 đến 6',
    'Từ 6 đến 7',
    'Từ 7 trở lên',
  ];
  static const List<double> gpaCutoffs = [4, 5, 6, 7];

  static const List<String> attBandLabels = [
    'Dưới 60%',
    '60% đến 70%',
    '70% đến 80%',
    'Từ 80% trở lên',
  ];
  static const List<double> attCutoffs = [60, 70, 80];

  /// Tính mức cảnh báo và danh sách lý do đúng theo logic trên web dashboard.
  static StudentAssessment evaluate(
    StudentRecord s,
    AlertThresholds t,
  ) {
    final reasons = <String>[];
    if (s.gpa < t.highGpa) {
      reasons.add(
        'Điểm tổng kết trung bình ${s.gpa.toStringAsFixed(2)} thấp hơn ${t.highGpa}',
      );
    }
    if (s.nFail >= 3) {
      reasons.add('Có ${s.nFail} lần không đạt');
    }
    if (s.att < 60 && s.nFail >= 1) {
      reasons.add(
        'Chuyên cần ${s.att.toStringAsFixed(1)}% dưới 60% và có ${s.nFail} lần không đạt',
      );
    }
    if (reasons.isNotEmpty) {
      return StudentAssessment(
        student: s,
        level: RiskLevel.cao,
        reasons: reasons,
      );
    }

    if (s.gpa < t.mediumGpa) {
      reasons.add(
        'Điểm tổng kết trung bình ${s.gpa.toStringAsFixed(2)} thấp hơn ${t.mediumGpa}',
      );
    }
    if (s.att < t.mediumAtt) {
      reasons.add(
        'Chuyên cần ${s.att.toStringAsFixed(1)}% dưới ${t.mediumAtt.toStringAsFixed(0)}%',
      );
    }
    if (s.nFail >= 2) {
      reasons.add('Có ${s.nFail} lần không đạt');
    }
    if (reasons.isNotEmpty) {
      return StudentAssessment(
        student: s,
        level: RiskLevel.tb,
        reasons: reasons,
      );
    }

    return StudentAssessment(
      student: s,
      level: RiskLevel.thap,
      reasons: const ['Không vượt ngưỡng nào'],
    );
  }

  static int bandIndex(StudentRecord s, DistributionMode mode) {
    final value = mode == DistributionMode.gpa ? s.gpa : s.att;
    final cutoffs = mode == DistributionMode.gpa ? gpaCutoffs : attCutoffs;
    var i = 0;
    while (i < cutoffs.length && value >= cutoffs[i]) {
      i++;
    }
    return i;
  }

  static List<DistributionBand> buildBands(
    List<StudentAssessment> assessed,
    DistributionMode mode,
  ) {
    final labels = mode == DistributionMode.gpa ? gpaBandLabels : attBandLabels;
    final cao = List<int>.filled(labels.length, 0);
    final tb = List<int>.filled(labels.length, 0);
    final thap = List<int>.filled(labels.length, 0);

    for (final item in assessed) {
      final idx = bandIndex(item.student, mode);
      switch (item.level) {
        case RiskLevel.cao:
          cao[idx]++;
        case RiskLevel.tb:
          tb[idx]++;
        case RiskLevel.thap:
          thap[idx]++;
      }
    }

    return List.generate(
      labels.length,
      (i) => DistributionBand(
        index: i,
        label: labels[i],
        cao: cao[i],
        tb: tb[i],
        thap: thap[i],
      ),
    );
  }

  static List<StudentAssessment> filterAndSort({
    required List<StudentAssessment> assessed,
    required String query,
    required RiskLevel? levelFilter,
    ContactStatus? contactFilter,
    required DistributionMode mode,
    required int? selectedBand,
    required StudentSortBy sortBy,
  }) {
    final q = query.trim().toUpperCase();
    final filtered = assessed.where((item) {
      if (levelFilter != null && item.level != levelFilter) return false;
      if (contactFilter != null &&
          item.student.contactStatus != contactFilter) {
        return false;
      }
      if (q.isNotEmpty && !item.student.studentId.toUpperCase().contains(q)) {
        return false;
      }
      if (selectedBand != null &&
          bandIndex(item.student, mode) != selectedBand) {
        return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      switch (sortBy) {
        case StudentSortBy.gpa:
          return a.student.gpa.compareTo(b.student.gpa);
        case StudentSortBy.att:
          return a.student.att.compareTo(b.student.att);
        case StudentSortBy.fail:
          final cmp = b.student.nFail.compareTo(a.student.nFail);
          return cmp != 0 ? cmp : a.student.gpa.compareTo(b.student.gpa);
        case StudentSortBy.id:
          return a.student.studentId.compareTo(b.student.studentId);
      }
    });

    return filtered;
  }
}
