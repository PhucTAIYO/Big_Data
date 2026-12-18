/// Mức cảnh báo học tập.
enum RiskLevel {
  cao('CAO', 'Cao'),
  tb('TB', 'Trung bình'),
  thap('THAP', 'Thấp');

  const RiskLevel(this.code, this.label);
  final String code;
  final String label;
}

/// Chế độ biểu đồ phân bố.
enum DistributionMode {
  gpa('Theo điểm tổng kết'),
  att('Theo chuyên cần');

  const DistributionMode(this.label);
  final String label;
}

/// Kiểu sắp xếp danh sách sinh viên.
enum StudentSortBy {
  gpa('Điểm thấp trước'),
  att('Chuyên cần thấp trước'),
  fail('Nhiều lần không đạt trước'),
  id('Mã sinh viên');

  const StudentSortBy(this.label);
  final String label;
}

/// Ngưỡng phân loại cảnh báo có thể chỉnh trực tiếp trên giao diện.
class AlertThresholds {
  const AlertThresholds({
    this.highGpa = 4.5,
    this.mediumGpa = 5.5,
    this.mediumAtt = 70.0,
  });

  final double highGpa;
  final double mediumGpa;
  final double mediumAtt;

  AlertThresholds copyWith({
    double? highGpa,
    double? mediumGpa,
    double? mediumAtt,
  }) {
    return AlertThresholds(
      highGpa: highGpa ?? this.highGpa,
      mediumGpa: mediumGpa ?? this.mediumGpa,
      mediumAtt: mediumAtt ?? this.mediumAtt,
    );
  }
}

/// Kết quả đánh giá mức cảnh báo kèm danh sách lý do.
class EvaluatedStudent {
  const EvaluatedStudent({
    required this.student,
    required this.level,
    required this.reasons,
  });

  final dynamic student;
  final RiskLevel level;
  final List<String> reasons;
}
