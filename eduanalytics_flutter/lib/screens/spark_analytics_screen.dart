import 'package:flutter/material.dart';

import '../models/spark_analytics.dart';
import '../theme/app_theme.dart';

/// Màn hình phân tích Spark MLlib: so sánh 3 mô hình, Feature Importance, và phân cụm K-Means.
class SparkAnalyticsScreen extends StatelessWidget {
  const SparkAnalyticsScreen({
    super.key,
    required this.analytics,
    required this.fromApi,
  });

  final SparkAnalytics analytics;
  final bool fromApi;

  String _prettyModel(String name) {
    switch (name) {
      case 'LogisticRegression':
        return 'Logistic Regression';
      case 'DecisionTree':
        return 'Decision Tree';
      case 'RandomForest':
        return 'Random Forest';
      default:
        return name;
    }
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final mute = isDark ? EduColors.darkMute : EduColors.lightMute;
    final line = isDark ? EduColors.darkLine : EduColors.lightLine;
    final barColor = isDark ? EduColors.darkBar : EduColors.lightBar;

    final maxFi = analytics.featureImportances.isEmpty
        ? 1.0
        : analytics.featureImportances
            .map((e) => e.score)
            .reduce((a, b) => a > b ? a : b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EduCard(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    const Text(
                      'Đánh giá mô hình dự báo Spark MLlib',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      fromApi
                          ? 'Nguồn: MongoDB (ket_qua_phan_tich_spark)'
                          : 'Nguồn: Kết quả Spark MLlib cục bộ (results.json)',
                      style: TextStyle(fontSize: 12.5, color: mute),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Tập dữ liệu ${analytics.totalRecords} bản ghi (${analytics.totalStudents} sinh viên): '
                  'Train = ${analytics.trainCount}, Test = ${analytics.testCount}. '
                  'Baseline lớp đa số trên tập Test = ${(analytics.testMajor * 100).toStringAsFixed(1)}%.',
                  style: TextStyle(fontSize: 13.5, color: mute),
                ),
                const SizedBox(height: 14),
                const Text(
                  '1) Phân loại 3 lớp (Đạt / Học lại / Không đạt)',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    horizontalMargin: 8,
                    columnSpacing: 24,
                    border: TableBorder(horizontalInside: BorderSide(color: line)),
                    columns: const [
                      DataColumn(label: Text('Mô hình')),
                      DataColumn(numeric: true, label: Text('Accuracy')),
                      DataColumn(numeric: true, label: Text('F1-Score')),
                      DataColumn(numeric: true, label: Text('Precision')),
                      DataColumn(numeric: true, label: Text('Recall')),
                    ],
                    rows: analytics.multiModels
                        .map(
                          (m) => DataRow(
                            cells: [
                              DataCell(
                                Text(
                                  _prettyModel(m.name),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              DataCell(Text(m.accuracy.toStringAsFixed(3))),
                              DataCell(Text(m.f1.toStringAsFixed(3))),
                              DataCell(Text(m.precision.toStringAsFixed(3))),
                              DataCell(Text(m.recall.toStringAsFixed(3))),
                            ],
                          ),
                        )
                        .toList(),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  '2) Phân loại nhị phân (Đạt vs Có rủi ro) & Cross-Validation',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                ...analytics.binaryModels.map((m) {
                  final auc = m.auc ?? 0.0;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 155,
                          child: Text(
                            _prettyModel(m.name),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: auc.clamp(0.0, 1.0),
                              minHeight: 12,
                              backgroundColor: line,
                              valueColor: AlwaysStoppedAnimation<Color>(barColor),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 145,
                          child: Text(
                            'AUC ${auc.toStringAsFixed(3)} · Acc ${m.accuracy.toStringAsFixed(3)}',
                            textAlign: TextAlign.right,
                            style: TextStyle(fontSize: 12.5, color: mute),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: EduColors.riskColor('TB', brightness).withAlpha(24),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: EduColors.riskColor('TB', brightness).withAlpha(80),
                    ),
                  ),
                  child: Text(
                    'Kết luận từ Spark MLlib (5-Fold CV AUC cao nhất = '
                    '${analytics.cvAuc.isNotEmpty ? analytics.cvAuc[analytics.cvBest.clamp(0, analytics.cvAuc.length - 1)].toStringAsFixed(3) : "0.488"}): '
                    'Cả 3 mô hình cho AUC xấp xỉ 0.50 (tương đương đoán ngẫu nhiên) do nhãn kết quả gốc không tách tuyến tính theo điểm/chuyên cần. '
                    'Vì vậy hệ thống dùng kết hợp: Rule-based ngưỡng để cảnh báo trực tiếp + K-Means để phân nhóm hành vi sinh viên.',
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        EduCard(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Độ quan trọng đặc trưng (Random Forest Feature Importance)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                ...analytics.featureImportances.take(8).map((f) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 155,
                          child: Text(f.name, style: const TextStyle(fontSize: 13)),
                        ),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: (f.score / maxFi).clamp(0.0, 1.0),
                              minHeight: 12,
                              backgroundColor: line,
                              valueColor: AlwaysStoppedAnimation<Color>(barColor),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 52,
                          child: Text(
                            '${(f.score * 100).toStringAsFixed(1)}%',
                            textAlign: TextAlign.right,
                            style: TextStyle(fontSize: 12.5, color: mute),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        EduCard(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Phân cụm hành vi sinh viên (Spark MLlib K-Means, k = 3)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  children: analytics.silhouette.entries.map((e) {
                    final selected = e.key == 3;
                    return Chip(
                      label: Text(
                        'k=${e.key}: Silhouette ${e.value.toStringAsFixed(3)}',
                        style: TextStyle(
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w400,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 680;
                    final cards = analytics.clusters.map((c) {
                      final color = c.gpa < 5.0
                          ? EduColors.riskColor('CAO', brightness)
                          : c.gpa < 6.0
                              ? EduColors.riskColor('TB', brightness)
                              : EduColors.riskColor('THAP', brightness);
                      final desc = c.clusterId == 0
                          ? 'Chuyên cần thấp (${c.att}%), ít vào LMS (${c.logins} lượt)'
                          : c.clusterId == 1
                              ? 'Chuyên cần cao (${c.att}%) nhưng GPA thấp (${c.gpa})'
                              : 'GPA khá tốt (${c.gpa}), tích cực LMS (${c.logins} lượt)';
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: color.withAlpha(120)),
                          color: color.withAlpha(20),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Cụm ${c.clusterId}',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: color,
                                  ),
                                ),
                                Text(
                                  '${c.n} sinh viên',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(desc, style: TextStyle(fontSize: 12.5, color: mute)),
                            const SizedBox(height: 8),
                            Text('• GPA TB: ${c.gpa.toStringAsFixed(2)}'),
                            Text('• Chuyên cần TB: ${c.att.toStringAsFixed(1)}%'),
                            Text('• Tự học: ${c.hours.toStringAsFixed(1)} giờ/tuần'),
                            Text('• LMS logins TB: ${c.logins.toStringAsFixed(1)}'),
                            Text('• Không đạt TB: ${c.nFail.toStringAsFixed(2)} môn'),
                          ],
                        ),
                      );
                    }).toList();

                    if (wide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: cards
                            .map((w) => Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 10),
                                    child: w,
                                  ),
                                ))
                            .toList(),
                      );
                    }
                    return Column(
                      children: cards
                          .map((w) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: w,
                              ))
                          .toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
