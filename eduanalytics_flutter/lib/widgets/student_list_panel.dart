import 'package:flutter/material.dart';

import '../models/student_record.dart';
import '../theme/app_theme.dart';
import '../utils/alert_calculator.dart';

/// Danh sách sinh viên đã lọc/sắp xếp, hỗ trợ mở rộng lý do và mở hồ sơ chi tiết.
class StudentListPanel extends StatelessWidget {
  const StudentListPanel({
    super.key,
    required this.items,
    required this.expandedStudentId,
    required this.showAll,
    required this.onToggleExpand,
    required this.onOpenDetail,
    required this.onToggleShowAll,
  });

  final List<StudentAssessment> items;
  final String? expandedStudentId;
  final bool showAll;
  final ValueChanged<String> onToggleExpand;
  final ValueChanged<StudentAssessment> onOpenDetail;
  final VoidCallback onToggleShowAll;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final mute = isDark ? EduColors.darkMute : EduColors.lightMute;
    final line = isDark ? EduColors.darkLine : EduColors.lightLine;
    final bg = isDark ? EduColors.darkBg : EduColors.lightBg;
    final barColor = isDark ? EduColors.darkBar : EduColors.lightBar;

    final visible = showAll || items.length <= 100
        ? items
        : items.sublist(0, 100);

    return EduCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 620;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: line, width: 2)),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 72, child: Text('Mã SV')),
                      const SizedBox(width: 92, child: Text('Mức')),
                      Expanded(
                        child: Text(
                          'Điểm tổng kết (10)',
                          style: TextStyle(fontSize: 13, color: mute),
                        ),
                      ),
                      if (!compact) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Chuyên cần (%)',
                            style: TextStyle(fontSize: 13, color: mute),
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 112,
                          child: Text(
                            'Cố vấn',
                            style: TextStyle(fontSize: 13, color: mute),
                          ),
                        ),
                      ],
                      SizedBox(
                        width: 64,
                        child: Text(
                          'Không đạt',
                          textAlign: TextAlign.right,
                          style: TextStyle(fontSize: 13, color: mute),
                        ),
                      ),
                      const SizedBox(width: 40),
                    ],
                  ),
                ),
                if (visible.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 26),
                    child: Text(
                      'Không có sinh viên nào khớp. Xoá ô tìm kiếm hoặc chọn “Tất cả” ở bộ lọc.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: mute),
                    ),
                  ),
                ...visible.map((item) {
                  final s = item.student;
                  final isOpen = expandedStudentId == s.studentId;
                  final riskBg =
                      EduColors.riskColor(item.level.code, brightness);
                  final riskFg = EduColors.riskForeground(item.level.code);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      InkWell(
                        onTap: () => onToggleExpand(s.studentId),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            border: Border(bottom: BorderSide(color: line)),
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 72,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.studentId,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    if (s.cluster != null)
                                      Text(
                                        'Cụm ${s.cluster}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: mute,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              SizedBox(
                                width: 92,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: riskBg,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      item.level.label,
                                      style: TextStyle(
                                        color: riskFg,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: _MeterCell(
                                  ratio: (s.gpa / 10).clamp(0.0, 1.0),
                                  label: s.gpa.toStringAsFixed(2),
                                  barColor: barColor,
                                  trackColor: line,
                                  textColor: mute,
                                ),
                              ),
                              if (!compact) ...[
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _MeterCell(
                                    ratio: (s.att / 100).clamp(0.0, 1.0),
                                    label: s.att.toStringAsFixed(1),
                                    barColor: barColor,
                                    trackColor: line,
                                    textColor: mute,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                SizedBox(
                                  width: 112,
                                  child: _ContactBadge(status: s.contactStatus),
                                ),
                              ],
                              SizedBox(
                                width: 64,
                                child: Text(
                                  '${s.nFail}',
                                  textAlign: TextAlign.right,
                                  style: TextStyle(color: mute),
                                ),
                              ),
                              SizedBox(
                                width: 40,
                                child: IconButton(
                                  tooltip: 'Mở hồ sơ & nhật ký tư vấn',
                                  onPressed: () => onOpenDetail(item),
                                  icon: const Icon(
                                    Icons.open_in_new_rounded,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (isOpen)
                        Container(
                          margin: const EdgeInsets.only(top: 6, bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${s.nRec} bản ghi học phần. Lý do:',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  FilledButton.tonalIcon(
                                    onPressed: () => onOpenDetail(item),
                                    icon: const Icon(
                                      Icons.assignment_ind_outlined,
                                      size: 16,
                                    ),
                                    label: const Text('Hồ sơ & Tư vấn'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              ...item.reasons.map(
                                (r) => Padding(
                                  padding: const EdgeInsets.only(left: 8),
                                  child: Text('• $r'),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Chuyên cần ${s.att.toStringAsFixed(1)}%, giờ tự học TB ${s.hours} giờ/tuần, '
                                '${s.logins} lần đăng nhập LMS mỗi bản ghi, ${s.nRelearn} lần học lại.',
                                style: TextStyle(fontSize: 13.5, color: mute),
                              ),
                              if (s.contactNote.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'Ghi chú cố vấn (${s.contactStatus.label}): ${s.contactNote}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                    ],
                  );
                }),
                if (items.length > 100)
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Center(
                      child: OutlinedButton(
                        onPressed: onToggleShowAll,
                        child: Text(
                          showAll
                              ? 'Thu gọn về 100 sinh viên đầu'
                              : 'Đang hiển thị 100 / ${items.length} sinh viên — Xem tất cả',
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ContactBadge extends StatelessWidget {
  const _ContactBadge({required this.status});

  final ContactStatus status;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final Color color;
    switch (status) {
      case ContactStatus.daLienHe:
        color = EduColors.riskColor('THAP', brightness);
      case ContactStatus.dangTheoDoi:
        color = EduColors.riskColor('TB', brightness);
      case ContactStatus.chuaLienHe:
        color = brightness == Brightness.dark
            ? EduColors.darkMute
            : EduColors.lightMute;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(28),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withAlpha(90)),
      ),
      child: Text(
        status.label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _MeterCell extends StatelessWidget {
  const _MeterCell({
    required this.ratio,
    required this.label,
    required this.barColor,
    required this.trackColor,
    required this.textColor,
  });

  final double ratio;
  final String label;
  final Color barColor;
  final Color trackColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 8,
            backgroundColor: trackColor,
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: textColor,
          ),
        ),
      ],
    );
  }
}
