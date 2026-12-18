import 'package:flutter/material.dart';

import '../models/course_enrollment.dart';
import '../models/student_record.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/alert_calculator.dart';

/// Hồ sơ chi tiết sinh viên: lịch sử học phần (`ket_qua_hoc_tap`) + nhật ký cố vấn (`nhat_ky_tu_van`).
class StudentDetailScreen extends StatefulWidget {
  const StudentDetailScreen({
    super.key,
    required this.assessment,
    required this.apiBaseUrl,
    required this.apiService,
  });

  final StudentAssessment assessment;
  final String apiBaseUrl;
  final EduApiService apiService;

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> {
  late StudentRecord _student;
  List<CourseEnrollment> _records = const [];
  bool _loading = true;
  bool _saving = false;
  bool _fromApi = false;

  late ContactStatus _selectedStatus;
  late TextEditingController _noteCtrl;

  @override
  void initState() {
    super.initState();
    _student = widget.assessment.student;
    _selectedStatus = _student.contactStatus;
    _noteCtrl = TextEditingController(text: _student.contactNote);
    _loadDetail();
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDetail() async {
    setState(() => _loading = true);
    final res = await widget.apiService.fetchStudentDetail(
      baseUrl: widget.apiBaseUrl,
      fallbackStudent: _student,
    );
    if (!mounted) return;
    setState(() {
      _student = res.student;
      _records = res.records;
      _fromApi = res.fromApi;
      _selectedStatus = res.student.contactStatus;
      _noteCtrl.text = res.student.contactNote;
      _loading = false;
    });
  }

  Future<void> _saveContact() async {
    setState(() => _saving = true);
    final res = await widget.apiService.saveStudentContact(
      baseUrl: widget.apiBaseUrl,
      studentId: _student.studentId,
      status: _selectedStatus,
      note: _noteCtrl.text.trim(),
    );
    if (!mounted) return;
    final updated = _student.copyWith(
      contactStatus: res.status,
      contactNote: res.note,
      updatedAt: res.updatedAt,
    );
    setState(() {
      _student = updated;
      _saving = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res.savedToDb
              ? 'Đã lưu ghi chú cố vấn cho ${_student.studentId} vào MongoDB.'
              : 'Đã lưu tạm trên thiết bị (chưa kết nối MongoDB).',
        ),
      ),
    );
    Navigator.of(context).pop(updated);
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final mute = isDark ? EduColors.darkMute : EduColors.lightMute;
    final line = isDark ? EduColors.darkLine : EduColors.lightLine;
    final riskColor =
        EduColors.riskColor(widget.assessment.level.code, brightness);
    final riskFg = EduColors.riskForeground(widget.assessment.level.code);

    return Scaffold(
      appBar: AppBar(
        title: Text('Hồ sơ sinh viên ${_student.studentId}'),
        actions: [
          IconButton(
            tooltip: 'Tải lại từ MongoDB',
            onPressed: _loading ? null : _loadDetail,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 36),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      EduCard(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 10,
                                runSpacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    _student.studentId,
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: riskColor,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      'Cảnh báo: ${widget.assessment.level.label}',
                                      style: TextStyle(
                                        color: riskFg,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  if (_student.cluster != null)
                                    Chip(
                                      label: Text(
                                        'Cụm K-Means: ${_student.cluster}',
                                      ),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  Text(
                                    _fromApi
                                        ? 'Nguồn: MongoDB (ket_qua_hoc_tap)'
                                        : 'Nguồn: Dữ liệu offline dự phòng',
                                    style: TextStyle(fontSize: 12.5, color: mute),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 16,
                                runSpacing: 10,
                                children: [
                                  _StatChip(
                                    label: 'Điểm TK TB',
                                    value: _student.gpa.toStringAsFixed(2),
                                  ),
                                  _StatChip(
                                    label: 'Chuyên cần TB',
                                    value:
                                        '${_student.att.toStringAsFixed(1)}%',
                                  ),
                                  _StatChip(
                                    label: 'Số học phần',
                                    value: '${_student.nRec}',
                                  ),
                                  _StatChip(
                                    label: 'Không đạt',
                                    value: '${_student.nFail}',
                                  ),
                                  _StatChip(
                                    label: 'Học lại',
                                    value: '${_student.nRelearn}',
                                  ),
                                  _StatChip(
                                    label: 'Tự học (giờ/tuần)',
                                    value: _student.hours.toStringAsFixed(1),
                                  ),
                                  _StatChip(
                                    label: 'LMS logins TB',
                                    value: _student.logins.toStringAsFixed(1),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'Lý do cảnh báo theo ngưỡng:',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 4),
                              ...widget.assessment.reasons.map(
                                (r) => Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text('• $r'),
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
                                'Nhật ký cố vấn học tập (lưu vào MongoDB)',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: ContactStatus.values.map((st) {
                                  return ChoiceChip(
                                    label: Text(st.label),
                                    selected: _selectedStatus == st,
                                    onSelected: (_) =>
                                        setState(() => _selectedStatus = st),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _noteCtrl,
                                maxLines: 3,
                                decoration: const InputDecoration(
                                  labelText:
                                      'Ghi chú trao đổi / kế hoạch hỗ trợ sinh viên',
                                  hintText:
                                      'Ví dụ: Đã gọi điện nhắc lịch học bù, hẹn gặp thứ 5...',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  FilledButton.icon(
                                    onPressed: _saving ? null : _saveContact,
                                    icon: _saving
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Icon(Icons.save_outlined),
                                    label: const Text('Lưu trạng thái & ghi chú'),
                                  ),
                                  const SizedBox(width: 12),
                                  if (_student.updatedAt != null)
                                    Expanded(
                                      child: Text(
                                        'Cập nhật gần nhất: ${_student.updatedAt}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: mute,
                                        ),
                                      ),
                                    ),
                                ],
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
                              Text(
                                'Lịch sử học phần (${_records.length} bản ghi)',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 10),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: DataTable(
                                  horizontalMargin: 8,
                                  columnSpacing: 20,
                                  border: TableBorder(
                                    horizontalInside: BorderSide(color: line),
                                  ),
                                  columns: const [
                                    DataColumn(label: Text('Học kỳ')),
                                    DataColumn(label: Text('Mã HP')),
                                    DataColumn(
                                      numeric: true,
                                      label: Text('Chuyên cần'),
                                    ),
                                    DataColumn(numeric: true, label: Text('BT')),
                                    DataColumn(numeric: true, label: Text('GK')),
                                    DataColumn(numeric: true, label: Text('CK')),
                                    DataColumn(
                                      numeric: true,
                                      label: Text('GPA10'),
                                    ),
                                    DataColumn(label: Text('Kết quả')),
                                  ],
                                  rows: _records.map((r) {
                                    final resColor = r.result == 'Dat'
                                        ? EduColors.riskColor('THAP', brightness)
                                        : r.result == 'Hoc_lai'
                                            ? EduColors.riskColor(
                                                'TB',
                                                brightness,
                                              )
                                            : EduColors.riskColor(
                                                'CAO',
                                                brightness,
                                              );
                                    return DataRow(
                                      cells: [
                                        DataCell(Text(r.semester)),
                                        DataCell(
                                          Text(
                                            r.courseCode,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Text(
                                            '${r.attendanceRate.toStringAsFixed(1)}%',
                                          ),
                                        ),
                                        DataCell(
                                          Text(
                                            r.assignmentScore.toStringAsFixed(1),
                                          ),
                                        ),
                                        DataCell(
                                          Text(
                                            r.midtermScore.toStringAsFixed(1),
                                          ),
                                        ),
                                        DataCell(
                                          Text(r.finalScore.toStringAsFixed(1)),
                                        ),
                                        DataCell(
                                          Text(
                                            r.gpa10.toStringAsFixed(2),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Text(
                                            r.resultLabel,
                                            style: TextStyle(
                                              color: resColor,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    );
                                  }).toList(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? EduColors.darkBg : EduColors.lightBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? EduColors.darkLine : EduColors.lightLine,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: isDark ? EduColors.darkMute : EduColors.lightMute,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
