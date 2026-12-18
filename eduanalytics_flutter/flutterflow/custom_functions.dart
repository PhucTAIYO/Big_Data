// ============================================================================
// CÁC CUSTOM FUNCTIONS DÁN TRỰC TIẾP VÀO FLUTTERFLOW (Custom Code -> Functions)
// Lưu ý: Trong FlutterFlow, tạo từng hàm riêng lẻ đúng tên, kiểu trả về và
// danh sách tham số (Arguments) như ghi chú ở trên mỗi hàm.
// ============================================================================

/// 1. computeRiskLevel
/// Return Type: String (Non-Nullable)
/// Arguments:
///   - gpa (double)
///   - att (double)
///   - nFail (int)
///   - highGpa (double)
///   - medGpa (double)
///   - medAtt (double)
String computeRiskLevel(
  double gpa,
  double att,
  int nFail,
  double highGpa,
  double medGpa,
  double medAtt,
) {
  if (gpa < highGpa || nFail >= 3 || (att < 60 && nFail >= 1)) {
    return 'CAO';
  }
  if (gpa < medGpa || att < medAtt || nFail >= 2) {
    return 'TB';
  }
  return 'THAP';
}

/// 2. computeRiskReasons
/// Return Type: List<String> (Non-Nullable)
/// Arguments: gpa (double), att (double), nFail (int),
///            highGpa (double), medGpa (double), medAtt (double)
List<String> computeRiskReasons(
  double gpa,
  double att,
  int nFail,
  double highGpa,
  double medGpa,
  double medAtt,
) {
  final reasons = <String>[];
  if (gpa < highGpa) {
    reasons.add(
      'Điểm tổng kết trung bình ${gpa.toStringAsFixed(2)} thấp hơn $highGpa',
    );
  }
  if (nFail >= 3) {
    reasons.add('Có $nFail lần không đạt');
  }
  if (att < 60 && nFail >= 1) {
    reasons.add(
      'Chuyên cần ${att.toStringAsFixed(1)}% dưới 60% và có $nFail lần không đạt',
    );
  }
  if (reasons.isNotEmpty) return reasons;

  if (gpa < medGpa) {
    reasons.add(
      'Điểm tổng kết trung bình ${gpa.toStringAsFixed(2)} thấp hơn $medGpa',
    );
  }
  if (att < medAtt) {
    reasons.add(
      'Chuyên cần ${att.toStringAsFixed(1)}% dưới ${medAtt.toStringAsFixed(0)}%',
    );
  }
  if (nFail >= 2) {
    reasons.add('Có $nFail lần không đạt');
  }
  if (reasons.isNotEmpty) return reasons;

  return ['Không vượt ngưỡng nào'];
}

/// 3. countRiskLevels
/// Return Type: List<int> (trả về [số SV Cao, số SV Trung bình, số SV Thấp])
/// Arguments: students (List<dynamic> JSON), highGpa (double), medGpa (double), medAtt (double)
List<int> countRiskLevels(
  List<dynamic>? students,
  double highGpa,
  double medGpa,
  double medAtt,
) {
  if (students == null) return [0, 0, 0];
  var cao = 0;
  var tb = 0;
  var thap = 0;
  for (final item in students) {
    final m = item as Map<String, dynamic>;
    final gpa = (m['gpa'] as num?)?.toDouble() ?? 0.0;
    final att = (m['att'] as num?)?.toDouble() ?? 0.0;
    final nFail = (m['n_fail'] as num?)?.toInt() ?? 0;
    final lv = computeRiskLevel(gpa, att, nFail, highGpa, medGpa, medAtt);
    if (lv == 'CAO') {
      cao++;
    } else if (lv == 'TB') {
      tb++;
    } else {
      thap++;
    }
  }
  return [cao, tb, thap];
}

/// 4. filterAndSortStudents
/// Return Type: List<dynamic> (JSON)
/// Arguments:
///   - students (List<dynamic> JSON)
///   - query (String)
///   - levelFilter (String: '', 'CAO', 'TB', 'THAP')
///   - sortBy (String: 'gpa', 'att', 'fail', 'id')
///   - mode (String: 'gpa' hoặc 'att')
///   - selectedBand (int: -1 nếu không lọc theo thanh biểu đồ)
///   - highGpa (double), medGpa (double), medAtt (double)
List<dynamic> filterAndSortStudents(
  List<dynamic>? students,
  String query,
  String levelFilter,
  String sortBy,
  String mode,
  int selectedBand,
  double highGpa,
  double medGpa,
  double medAtt,
) {
  if (students == null) return [];
  final q = query.trim().toUpperCase();
  final cutoffs = mode == 'att' ? [60.0, 70.0, 80.0] : [4.0, 5.0, 6.0, 7.0];

  int bandOf(Map<String, dynamic> m) {
    final val = mode == 'att'
        ? ((m['att'] as num?)?.toDouble() ?? 0.0)
        : ((m['gpa'] as num?)?.toDouble() ?? 0.0);
    var i = 0;
    while (i < cutoffs.length && val >= cutoffs[i]) {
      i++;
    }
    return i;
  }

  final out = <Map<String, dynamic>>[];
  for (final item in students) {
    final m = Map<String, dynamic>.from(item as Map<String, dynamic>);
    final id = (m['student_id'] ?? '').toString().toUpperCase();
    final gpa = (m['gpa'] as num?)?.toDouble() ?? 0.0;
    final att = (m['att'] as num?)?.toDouble() ?? 0.0;
    final nFail = (m['n_fail'] as num?)?.toInt() ?? 0;
    final lv = computeRiskLevel(gpa, att, nFail, highGpa, medGpa, medAtt);

    if (levelFilter.isNotEmpty && lv != levelFilter) continue;
    if (q.isNotEmpty && !id.contains(q)) continue;
    if (selectedBand >= 0 && bandOf(m) != selectedBand) continue;

    m['_computed_level'] = lv;
    m['_reasons'] =
        computeRiskReasons(gpa, att, nFail, highGpa, medGpa, medAtt);
    out.add(m);
  }

  out.sort((a, b) {
    final gpaA = (a['gpa'] as num?)?.toDouble() ?? 0.0;
    final gpaB = (b['gpa'] as num?)?.toDouble() ?? 0.0;
    final attA = (a['att'] as num?)?.toDouble() ?? 0.0;
    final attB = (b['att'] as num?)?.toDouble() ?? 0.0;
    final fA = (a['n_fail'] as num?)?.toInt() ?? 0;
    final fB = (b['n_fail'] as num?)?.toInt() ?? 0;
    final idA = (a['student_id'] ?? '').toString();
    final idB = (b['student_id'] ?? '').toString();

    if (sortBy == 'att') return attA.compareTo(attB);
    if (sortBy == 'fail') {
      final c = fB.compareTo(fA);
      return c != 0 ? c : gpaA.compareTo(gpaB);
    }
    if (sortBy == 'id') return idA.compareTo(idB);
    return gpaA.compareTo(gpaB);
  });

  return out;
}
