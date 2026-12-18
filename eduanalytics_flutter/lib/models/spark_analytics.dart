/// Kết quả đánh giá một mô hình Spark MLlib.
class MlModelMetric {
  const MlModelMetric({
    required this.name,
    required this.accuracy,
    required this.f1,
    required this.precision,
    required this.recall,
    this.auc,
  });

  final String name;
  final double accuracy;
  final double f1;
  final double precision;
  final double recall;
  final double? auc;

  factory MlModelMetric.fromJson(String name, Map<String, dynamic> json) {
    return MlModelMetric(
      name: name,
      accuracy: (json['accuracy'] as num?)?.toDouble() ?? 0.0,
      f1: (json['f1'] as num?)?.toDouble() ?? 0.0,
      precision: (json['precision'] as num?)?.toDouble() ?? 0.0,
      recall: (json['recall'] as num?)?.toDouble() ?? 0.0,
      auc: (json['auc'] as num?)?.toDouble(),
    );
  }
}

/// Thông số độ quan trọng đặc trưng (Random Forest).
class FeatureImportanceItem {
  const FeatureImportanceItem({
    required this.name,
    required this.score,
  });

  final String name;
  final double score;
}

/// Thông tin một cụm K-Means từ Spark MLlib.
class KMeansClusterInfo {
  const KMeansClusterInfo({
    required this.clusterId,
    required this.n,
    required this.gpa,
    required this.att,
    required this.hours,
    required this.logins,
    required this.nFail,
  });

  final int clusterId;
  final int n;
  final double gpa;
  final double att;
  final double hours;
  final double logins;
  final double nFail;

  factory KMeansClusterInfo.fromJson(Map<String, dynamic> json) {
    return KMeansClusterInfo(
      clusterId: (json['prediction'] as num?)?.toInt() ?? 0,
      n: (json['n'] as num?)?.toInt() ?? 0,
      gpa: (json['gpa'] as num?)?.toDouble() ?? 0.0,
      att: (json['att'] as num?)?.toDouble() ?? 0.0,
      hours: (json['hours'] as num?)?.toDouble() ?? 0.0,
      logins: (json['logins'] as num?)?.toDouble() ?? 0.0,
      nFail: (json['n_fail'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

/// Toàn bộ kết quả phân tích từ Spark MLlib (`/api/analytics`).
class SparkAnalytics {
  const SparkAnalytics({
    required this.totalRecords,
    required this.totalStudents,
    required this.trainCount,
    required this.testCount,
    required this.baselineMajor,
    required this.testMajor,
    required this.byResult,
    required this.multiModels,
    required this.binaryModels,
    required this.cvAuc,
    required this.cvBest,
    required this.featureImportances,
    required this.silhouette,
    required this.clusters,
  });

  final int totalRecords;
  final int totalStudents;
  final int trainCount;
  final int testCount;
  final double baselineMajor;
  final double testMajor;
  final Map<String, int> byResult;
  final List<MlModelMetric> multiModels;
  final List<MlModelMetric> binaryModels;
  final List<double> cvAuc;
  final int cvBest;
  final List<FeatureImportanceItem> featureImportances;
  final Map<int, double> silhouette;
  final List<KMeansClusterInfo> clusters;

  factory SparkAnalytics.fromJson(Map<String, dynamic> json) {
    final modelKeys = [
      'LogisticRegression',
      'DecisionTree',
      'RandomForest',
    ];

    final multiMap = (json['multi'] as Map<String, dynamic>?) ?? const {};
    final binaryMap = (json['binary'] as Map<String, dynamic>?) ?? const {};

    final multiModels = <MlModelMetric>[];
    final binaryModels = <MlModelMetric>[];
    for (final k in modelKeys) {
      if (multiMap[k] is Map<String, dynamic>) {
        multiModels.add(
          MlModelMetric.fromJson(k, multiMap[k] as Map<String, dynamic>),
        );
      }
      if (binaryMap[k] is Map<String, dynamic>) {
        binaryModels.add(
          MlModelMetric.fromJson(k, binaryMap[k] as Map<String, dynamic>),
        );
      }
    }

    final featNames = (json['feat_names'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .toList();
    final fiRaw = (multiMap['_fi'] as List<dynamic>? ?? const [])
        .map((e) => (e as num).toDouble())
        .toList();
    final fiList = <FeatureImportanceItem>[];
    for (var i = 0; i < featNames.length && i < fiRaw.length; i++) {
      fiList.add(
        FeatureImportanceItem(
          name: _prettyFeatureName(featNames[i]),
          score: fiRaw[i],
        ),
      );
    }
    fiList.sort((a, b) => b.score.compareTo(a.score));

    final silRaw = (json['silhouette'] as Map<String, dynamic>?) ?? const {};
    final silMap = <int, double>{};
    for (final entry in silRaw.entries) {
      final k = int.tryParse(entry.key);
      if (k != null) {
        silMap[k] = (entry.value as num).toDouble();
      }
    }

    final byResRaw = (json['by_result'] as Map<String, dynamic>?) ?? const {};
    final byRes = <String, int>{
      for (final e in byResRaw.entries) e.key: (e.value as num).toInt(),
    };

    return SparkAnalytics(
      totalRecords: (json['n'] as num?)?.toInt() ?? 0,
      totalStudents: (json['students'] as num?)?.toInt() ?? 0,
      trainCount: (json['train'] as num?)?.toInt() ?? 0,
      testCount: (json['test'] as num?)?.toInt() ?? 0,
      baselineMajor: (json['baseline_major'] as num?)?.toDouble() ?? 0.0,
      testMajor: (json['test_major'] as num?)?.toDouble() ?? 0.0,
      byResult: byRes,
      multiModels: multiModels,
      binaryModels: binaryModels,
      cvAuc: (json['cv_auc'] as List<dynamic>? ?? const [])
          .map((e) => (e as num).toDouble())
          .toList(),
      cvBest: (json['cv_best'] as num?)?.toInt() ?? 0,
      featureImportances: fiList,
      silhouette: silMap,
      clusters: (json['clusters'] as List<dynamic>? ?? const [])
          .map((e) => KMeansClusterInfo.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  static String _prettyFeatureName(String raw) {
    const map = {
      'attendance_rate': 'Tỷ lệ chuyên cần',
      'assignment_score': 'Điểm bài tập',
      'midterm_score': 'Điểm giữa kỳ',
      'final_score': 'Điểm cuối kỳ',
      'study_hours_week': 'Giờ tự học/tuần',
      'learning_platform_logins': 'Đăng nhập LMS',
      'course_0': 'Học phần (nhóm 1)',
      'course_1': 'Học phần (nhóm 2)',
      'course_2': 'Học phần (nhóm 3)',
      'course_3': 'Học phần (nhóm 4)',
      'course_4': 'Học phần (nhóm 5)',
      'sem_0': 'Học kỳ (nhóm 1)',
      'sem_1': 'Học kỳ (nhóm 2)',
    };
    return map[raw] ?? raw;
  }
}
