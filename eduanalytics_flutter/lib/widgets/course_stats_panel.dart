import 'package:flutter/material.dart';

import '../models/course_stat.dart';
import '../theme/app_theme.dart';

/// Bảng thống kê kết quả theo học phần (đọc từ `/api/courses` hoặc dữ liệu dự phòng).
class CourseStatsPanel extends StatelessWidget {
  const CourseStatsPanel({
    super.key,
    required this.courses,
    required this.fromApi,
  });

  final List<CourseStat> courses;
  final bool fromApi;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mute = isDark ? EduColors.darkMute : EduColors.lightMute;
    final line = isDark ? EduColors.darkLine : EduColors.lightLine;

    return EduCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              runSpacing: 4,
              spacing: 12,
              children: [
                const Text(
                  'Kết quả theo học phần',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                Text(
                  fromApi
                      ? 'Tính trực tiếp trong MongoDB bằng Aggregation Framework'
                      : 'Dữ liệu thống kê dự phòng (khi chưa kết nối Flask/MongoDB)',
                  style: TextStyle(fontSize: 13, color: mute),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 520),
                child: DataTable(
                  horizontalMargin: 8,
                  columnSpacing: 28,
                  headingRowHeight: 38,
                  dataRowMinHeight: 40,
                  dataRowMaxHeight: 44,
                  dividerThickness: 1,
                  border: TableBorder(
                    horizontalInside: BorderSide(color: line),
                  ),
                  columns: [
                    DataColumn(
                      label: Text('Học phần', style: TextStyle(color: mute)),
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
                      label:
                          Text('Không đạt (%)', style: TextStyle(color: mute)),
                    ),
                    DataColumn(
                      numeric: true,
                      label: Text('Học lại (%)', style: TextStyle(color: mute)),
                    ),
                  ],
                  rows: courses
                      .map(
                        (c) => DataRow(
                          cells: [
                            DataCell(
                              Text(
                                c.course,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            DataCell(Text('${c.n}')),
                            DataCell(Text(c.gpa.toStringAsFixed(2))),
                            DataCell(Text(c.failPct.toStringAsFixed(1))),
                            DataCell(Text(c.relearnPct.toStringAsFixed(1))),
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
    );
  }
}
