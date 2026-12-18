/// Trạng thái xử lý của cố vấn học tập.
enum ContactStatus {
  chuaLienHe('chua_lien_he', 'Chưa liên hệ'),
  dangTheoDoi('dang_theo_doi', 'Đang theo dõi'),
  daLienHe('da_lien_he', 'Đã liên hệ');

  const ContactStatus(this.code, this.label);
  final String code;
  final String label;

  static ContactStatus fromCode(String? code) {
    for (final s in values) {
      if (s.code == code) return s;
    }
    return ContactStatus.chuaLienHe;
  }
}

/// Mô hình bản ghi tổng hợp của một sinh viên (tương ứng `/api/students`).
class StudentRecord {
  const StudentRecord({
    required this.studentId,
    required this.nRec,
    required this.gpa,
    required this.att,
    required this.hours,
    required this.logins,
    required this.nFail,
    required this.nRelearn,
    this.cluster,
    this.contactStatus = ContactStatus.chuaLienHe,
    this.contactNote = '',
    this.updatedAt,
  });

  final String studentId;
  final int nRec;
  final double gpa;
  final double att;
  final double hours;
  final double logins;
  final int nFail;
  final int nRelearn;
  final int? cluster;
  final ContactStatus contactStatus;
  final String contactNote;
  final String? updatedAt;

  StudentRecord copyWith({
    int? cluster,
    ContactStatus? contactStatus,
    String? contactNote,
    String? updatedAt,
  }) {
    return StudentRecord(
      studentId: studentId,
      nRec: nRec,
      gpa: gpa,
      att: att,
      hours: hours,
      logins: logins,
      nFail: nFail,
      nRelearn: nRelearn,
      cluster: cluster ?? this.cluster,
      contactStatus: contactStatus ?? this.contactStatus,
      contactNote: contactNote ?? this.contactNote,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory StudentRecord.fromJson(Map<String, dynamic> json) {
    return StudentRecord(
      studentId: (json['student_id'] ?? '').toString(),
      nRec: (json['n_rec'] as num?)?.toInt() ?? 0,
      gpa: (json['gpa'] as num?)?.toDouble() ?? 0.0,
      att: (json['att'] as num?)?.toDouble() ?? 0.0,
      hours: (json['hours'] as num?)?.toDouble() ?? 0.0,
      logins: (json['logins'] as num?)?.toDouble() ?? 0.0,
      nFail: (json['n_fail'] as num?)?.toInt() ?? 0,
      nRelearn: (json['n_relearn'] as num?)?.toInt() ?? 0,
      cluster: (json['cluster'] as num?)?.toInt(),
      contactStatus: ContactStatus.fromCode(json['contact_status']?.toString()),
      contactNote: (json['contact_note'] ?? '').toString(),
      updatedAt: json['updated_at']?.toString(),
    );
  }
}
