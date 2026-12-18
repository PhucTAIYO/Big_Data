import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Màn hình cấu hình hệ thống, kiến trúc MongoDB + Spark MLlib và giao diện.
class SystemScreen extends StatefulWidget {
  const SystemScreen({
    super.key,
    required this.apiBaseUrl,
    required this.fromApi,
    required this.studentCount,
    required this.courseCount,
    required this.isDark,
    required this.onUpdateApiUrl,
    required this.onToggleTheme,
    required this.onRefresh,
  });

  final String apiBaseUrl;
  final bool fromApi;
  final int studentCount;
  final int courseCount;
  final bool isDark;
  final ValueChanged<String> onUpdateApiUrl;
  final VoidCallback onToggleTheme;
  final VoidCallback onRefresh;

  @override
  State<SystemScreen> createState() => _SystemScreenState();
}

class _SystemScreenState extends State<SystemScreen> {
  late TextEditingController _urlCtrl;

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController(text: widget.apiBaseUrl);
  }

  @override
  void didUpdateWidget(covariant SystemScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.apiBaseUrl != widget.apiBaseUrl) {
      _urlCtrl.text = widget.apiBaseUrl;
    }
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final mute = brightness == Brightness.dark
        ? EduColors.darkMute
        : EduColors.lightMute;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EduCard(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Kết nối Backend Flask & MongoDB',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.fromApi
                      ? 'Trạng thái: Đã kết nối sống tới MongoDB qua Flask API (${widget.studentCount} sinh viên, ${widget.courseCount} học phần).'
                      : 'Trạng thái: Đang chạy chế độ offline dự phòng (chưa kết nối được Flask/MongoDB tại ${widget.apiBaseUrl}).',
                  style: TextStyle(
                    color: EduColors.riskColor(
                      widget.fromApi ? 'THAP' : 'TB',
                      brightness,
                    ),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _urlCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Flask API Base URL',
                          hintText: 'http://localhost:5000',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton.icon(
                      onPressed: () =>
                          widget.onUpdateApiUrl(_urlCtrl.text.trim()),
                      icon: const Icon(Icons.save),
                      label: const Text('Áp dụng'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: widget.onRefresh,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Kiểm tra lại kết nối'),
                    ),
                    OutlinedButton.icon(
                      onPressed: widget.onToggleTheme,
                      icon: Icon(
                        widget.isDark ? Icons.light_mode : Icons.dark_mode,
                      ),
                      label: Text(
                        widget.isDark
                            ? 'Chuyển sang Giao diện Sáng'
                            : 'Chuyển sang Giao diện Tối',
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
                const Text(
                  'Kiến trúc xử lý dữ liệu EduAnalytics',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                const Text(
                  '1. Làm sạch dữ liệu (01_clean_data.py): Khôi phục điểm Excel định dạng ngày tháng và tính GPA10 -> education_clean.csv (600 bản ghi).',
                ),
                const SizedBox(height: 6),
                const Text(
                  '2. Phân tích & Học máy (03_eduanalytics_spark.py): Spark MLlib huấn luyện Logistic Regression, Decision Tree, Random Forest, phân cụm K-Means (k=3) và đánh nhãn cảnh báo -> students_alert.csv, results.json.',
                ),
                const SizedBox(height: 6),
                const Text(
                  '3. Lưu trữ MongoDB (02_load_mongodb.py): Nạp 4 collection vào database eduanalytics: ket_qua_hoc_tap, sinh_vien_canh_bao, ket_qua_phan_tich_spark, nhat_ky_tu_van.',
                ),
                const SizedBox(height: 6),
                const Text(
                  '4. Dịch vụ API & Ứng dụng (app.py + Flutter/FlutterFlow): Cung cấp /api/students, /api/students/<id>, /api/students/<id>/contact, /api/courses, /api/semesters, /api/analytics.',
                ),
                const SizedBox(height: 10),
                Text(
                  'Quy tắc ngưỡng cảnh báo: Cao (GPA < 4.5, hoặc >= 3 môn không đạt, hoặc chuyên cần < 60% kèm >= 1 môn không đạt); '
                  'Trung bình (GPA < 5.5, hoặc chuyên cần < 70%, hoặc >= 2 môn không đạt); Thấp (còn lại).',
                  style: TextStyle(fontSize: 12.5, color: mute),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
