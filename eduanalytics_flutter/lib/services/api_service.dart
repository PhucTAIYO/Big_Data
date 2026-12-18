import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../data/fallback_analytics.dart';
import '../data/fallback_data.dart';
import '../data/fallback_enrollments.dart';
import '../models/course_enrollment.dart';
import '../models/course_stat.dart';
import '../models/spark_analytics.dart';
import '../models/student_record.dart';

class DashboardFetchResult {
  const DashboardFetchResult({
    required this.students,
    required this.courses,
    required this.semesters,
    required this.analytics,
    required this.fromApi,
    this.errorMessage,
  });

  final List<StudentRecord> students;
  final List<CourseStat> courses;
  final List<SemesterStat> semesters;
  final SparkAnalytics analytics;
  final bool fromApi;
  final String? errorMessage;
}

class StudentDetailResult {
  const StudentDetailResult({
    required this.student,
    required this.records,
    required this.fromApi,
  });

  final StudentRecord student;
  final List<CourseEnrollment> records;
  final bool fromApi;
}

class ContactSaveResult {
  const ContactSaveResult({
    required this.savedToDb,
    required this.status,
    required this.note,
    required this.updatedAt,
  });

  final bool savedToDb;
  final ContactStatus status;
  final String note;
  final String updatedAt;
}

/// Kết nối REST API Flask (đọc/ghi MongoDB + Spark MLlib).
/// Nếu server chưa chạy, tự động chuyển sang dữ liệu dự phòng đầy đủ 223 SV / 600 bản ghi.
class EduApiService {
  static String defaultBaseUrl() {
    if (kIsWeb) return 'http://localhost:5000';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5000';
    }
    return 'http://localhost:5000';
  }

  Future<DashboardFetchResult> fetchDashboardData({
    required String baseUrl,
    Duration timeout = const Duration(seconds: 4),
  }) async {
    final normalized = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    try {
      final responses = await Future.wait([
        http.get(Uri.parse('$normalized/api/students')).timeout(timeout),
        http.get(Uri.parse('$normalized/api/courses')).timeout(timeout),
        http.get(Uri.parse('$normalized/api/semesters')).timeout(timeout),
        http.get(Uri.parse('$normalized/api/analytics')).timeout(timeout),
      ]);

      final stuRes = responses[0];
      final crsRes = responses[1];
      if (stuRes.statusCode != 200 || crsRes.statusCode != 200) {
        throw Exception(
          'Máy chủ trả về mã lỗi (${stuRes.statusCode}/${crsRes.statusCode})',
        );
      }

      final stuList = (jsonDecode(stuRes.body) as List<dynamic>)
          .map((e) => StudentRecord.fromJson(e as Map<String, dynamic>))
          .toList();
      final crsList = (jsonDecode(crsRes.body) as List<dynamic>)
          .map((e) => CourseStat.fromJson(e as Map<String, dynamic>))
          .toList();

      final semRes = responses[2];
      final semList = semRes.statusCode == 200
          ? (jsonDecode(semRes.body) as List<dynamic>)
              .map((e) => SemesterStat.fromJson(e as Map<String, dynamic>))
              .toList()
          : FallbackData.semesters;

      final anaRes = responses[3];
      final analytics = anaRes.statusCode == 200
          ? SparkAnalytics.fromJson(
              jsonDecode(anaRes.body) as Map<String, dynamic>,
            )
          : FallbackAnalytics.data;

      return DashboardFetchResult(
        students: stuList,
        courses: crsList,
        semesters: semList,
        analytics: analytics,
        fromApi: true,
      );
    } catch (e) {
      return DashboardFetchResult(
        students: FallbackData.students,
        courses: FallbackData.courses,
        semesters: FallbackData.semesters,
        analytics: FallbackAnalytics.data,
        fromApi: false,
        errorMessage: e.toString(),
      );
    }
  }

  Future<StudentDetailResult> fetchStudentDetail({
    required String baseUrl,
    required StudentRecord fallbackStudent,
    Duration timeout = const Duration(seconds: 4),
  }) async {
    final normalized = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    try {
      final res = await http
          .get(Uri.parse('$normalized/api/students/${fallbackStudent.studentId}'))
          .timeout(timeout);
      if (res.statusCode != 200) {
        throw Exception('HTTP ${res.statusCode}');
      }
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final stu = StudentRecord.fromJson(
        body['student'] as Map<String, dynamic>,
      );
      final recs = (body['records'] as List<dynamic>)
          .map((e) => CourseEnrollment.fromJson(e as Map<String, dynamic>))
          .toList();
      return StudentDetailResult(student: stu, records: recs, fromApi: true);
    } catch (_) {
      return StudentDetailResult(
        student: fallbackStudent,
        records: FallbackEnrollments.forStudent(fallbackStudent.studentId),
        fromApi: false,
      );
    }
  }

  Future<ContactSaveResult> saveStudentContact({
    required String baseUrl,
    required String studentId,
    required ContactStatus status,
    required String note,
    Duration timeout = const Duration(seconds: 4),
  }) async {
    final normalized = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final nowIso = DateTime.now().toUtc().toIso8601String();
    try {
      final res = await http
          .post(
            Uri.parse('$normalized/api/students/$studentId/contact'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contact_status': status.code,
              'contact_note': note,
            }),
          )
          .timeout(timeout);
      if (res.statusCode != 200) {
        throw Exception('HTTP ${res.statusCode}');
      }
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      return ContactSaveResult(
        savedToDb: true,
        status: ContactStatus.fromCode(body['contact_status']?.toString()),
        note: (body['contact_note'] ?? note).toString(),
        updatedAt: (body['updated_at'] ?? nowIso).toString(),
      );
    } catch (_) {
      return ContactSaveResult(
        savedToDb: false,
        status: status,
        note: note,
        updatedAt: nowIso,
      );
    }
  }
}
