import 'package:flutter/material.dart';

import '../models/course_stat.dart';
import '../theme/app_theme.dart';

/// Màn hình thống kê chi tiết theo Học phần và Học kỳ (MongoDB Aggregation Framework).
class CoursesSemestersScreen extends StatelessWidget {
  const CoursesSemestersScreen({
    super.key,
    required this.courses,
    required this.semesters,
    required this.fromApi,
  });

  final List<CourseStat> courses;
  final List<SemesterStat> semesters;
  final bool fromApi;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final mute = isDark ? EduColors.darkMute : EduColors.lightMute;
    final line = isDark ? EduColors.darkLine : EduColors.lightLine;
    final failColor = EduColors.riskColor('CAO', brightness);
    final relearnColor = EduColors.riskColor('TB', brightness);
    final passColor = EduColors.riskColor('THAP', brightness);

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
                  runSpacing: 4,
                  children: [
                    const Text(
                      'Kết quả theo học phần',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      fromApi
                          ? 'MongoDB Aggregation Framework (/api/courses)'
                          : 'Dữ liệu dự phòng (600 bản ghi)',
                      style: TextStyle(fontSize: 13, color: mute),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...courses.map((c) {
                  final passPct = (100 - c.failPct - c.relearnPct).clamp(0.0, 100.0);
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${c.course} (${c.n} bản ghi)',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              'GPA ${c.gpa.toStringAsFixed(2)} · Chuyên cần ${c.att.toStringAsFixed(1)}% · Rớt ${c.failPct.toStringAsFixed(1)}% · Học lại ${c.relearnPct.toStringAsFixed(1)}%',
                              style: TextStyle(fontSize: 12.5, color: mute),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(5),
                          child: SizedBox(
                            height: 16,
                            child: Row(
                              children: [
                                Expanded(
                                  flex: (passPct * 10).round().clamp(1, 1000),
                                  child: Container(color: passColor),
                                ),
                                Expanded(
                                  flex: (c.relearnPct * 10).round().clamp(1, 1000),
                                  child: Container(color: relearnColor),
                                ),
                                Expanded(
                                  flex: (c.failPct * 10).round().clamp(1, 1000),
                                  child: Container(color: failColor),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 8),
                Text(
                  'Màu thanh: Xanh = Đạt, Vàng = Học lại, Đỏ = Không đạt.',
                  style: TextStyle(fontSize: 12.5, color: mute),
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
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    const Text(
                      'Thống kê theo học kỳ',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      fromApi
                          ? 'MongoDB Aggregation Framework (/api/semesters)'
                          : 'Dữ liệu dự phòng (3 học kỳ)',
                      style: TextStyle(fontSize: 13, color: mute),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 540),
                    child: DataTable(
                      horizontalMargin: 8,
                      columnSpacing: 26,
                      border: TableBorder(horizontalInside: BorderSide(color: line)),
                      columns: [
                        DataColumn(
                          label: Text('Học kỳ', style: TextStyle(color: mute)),
                        ),
                        DataColumn(
                          numeric: true,
                          label: Text('Số bản ghi', style: TextStyle(color: mute)),
                        ),
                        DataColumn(
                          numeric: true,
                          label: Text('Điểm TB', style: TextStyle(color: mute)),
                        ),
                        DataColumn(
                          numeric: true,
                          label: Text('Chuyên cần (%)', style: TextStyle(color: mute)),
                        ),
                        DataColumn(
                          numeric: true,
                          label: Text('Không đạt (%)', style: TextStyle(color: mute)),
                        ),
                        DataColumn(
                          numeric: true,
                          label: Text('Học lại (%)', style: TextStyle(color: mute)),
                        ),
                      ],
                      rows: semesters
                          .map(
                            (s) => DataRow(
                              cells: [
                                DataCell(
                                  Text(
                                    s.semester,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                DataCell(Text('${s.n}')),
                                DataCell(Text(s.gpa.toStringAsFixed(2))),
                                DataCell(Text(s.att.toStringAsFixed(1))),
                                DataCell(Text(s.failPct.toStringAsFixed(1))),
                                DataCell(Text(s.relearnPct.toStringAsFixed(1))),
                              ],
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
