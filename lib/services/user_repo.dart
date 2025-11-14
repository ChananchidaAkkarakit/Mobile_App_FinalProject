import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mobile_app/services/db_auth.dart';

class ProfileData {
  final String userId;
  final String role;
  final String nameThai;
  final String nameEng;
  final String? email;
  final String? tel;
  final String status;
  final String? teacherId;
  final String? studentId;

  // เสริมจากตารางเฉพาะทาง
  final String? department;     // teachers.department
  final String? teacherStatus;  // teachers.status
  final int?   enrollmentYear;  // students.enrollment_year
  final String? studentStatus;  // students.status

  ProfileData({
    required this.userId,
    required this.role,
    required this.nameThai,
    required this.nameEng,
    required this.status,
    this.email,
    this.tel,
    this.teacherId,
    this.studentId,
    this.department,
    this.teacherStatus,
    this.enrollmentYear,
    this.studentStatus,
  });
}

class UserRepo {
  /// ดึงข้อมูลโปรไฟล์ของ "ผู้ใช้ปัจจุบัน" จาก users + (teachers/students)
  static Future<ProfileData> fetchMe() async {
    final me = await DbAuth.currentUser();
    if (me == null) {
      throw Exception('ยังไม่ได้เข้าสู่ระบบ');
    }
    final c = Supabase.instance.client;

    // ดึงจาก users ตาม schema ที่ให้มา
    final u = await c
        .from('users')
        .select('user_id, role, name_thai, name_eng, email, tel, status, teacher_id, student_id')
        .eq('user_id', me.userId)
        .maybeSingle();

    if (u == null) {
      throw Exception('ไม่พบผู้ใช้ในระบบ');
    }

    String? department;
    String? teacherStatus;
    int? enrollmentYear;
    String? studentStatus;

    final tId = u['teacher_id'] as String?;
    final sId = u['student_id'] as String?;

    if (tId != null) {
      final t = await c
          .from('teachers')
          .select('department, status')
          .eq('teacher_id', tId)
          .maybeSingle();
      if (t != null) {
        department = t['department'] as String?;
        teacherStatus = t['status'] as String?;
      }
    }

    if (sId != null) {
      final s = await c
          .from('students')
          .select('enrollment_year, status')
          .eq('student_id', sId)
          .maybeSingle();
      if (s != null) {
        enrollmentYear = (s['enrollment_year'] as int?);
        studentStatus  = s['status'] as String?;
      }
    }

    return ProfileData(
      userId: (u['user_id'] ?? '').toString(),
      role:   (u['role'] ?? '').toString(),
      nameThai: (u['name_thai'] ?? '').toString(),
      nameEng:  (u['name_eng']  ?? '').toString(),
      email: u['email'] as String?,
      tel:   u['tel'] as String?,
      status: (u['status'] ?? '').toString(),
      teacherId: tId,
      studentId: sId,
      department: department,
      teacherStatus: teacherStatus,
      enrollmentYear: enrollmentYear,
      studentStatus: studentStatus,
    );
  }
}
