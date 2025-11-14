import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/supabase_client.dart';

class TeacherProfile {
  final String name;        // จะเลือก name_eng > name_thai > '-'
  final String email;
  final String mobile;
  final String department;  // จากตาราง teachers
  final String job;         // จาก users.role ถ้ามี
  final String faculty;     // ยังไม่มีใน DB -> '-'
  final String location;    // ยังไม่มีใน DB -> '-'
  final String address;     // ยังไม่มีใน DB -> '-'

  TeacherProfile({
    required this.name,
    required this.email,
    required this.mobile,
    required this.department,
    required this.job,
    required this.faculty,
    required this.location,
    required this.address,
  });
}

class TeacherProfileRepo {
  final SupabaseClient _sb = SB.i;

  /// ดึงโปรไฟล์ด้วย teacher_id (เพราะยังไม่มีระบบ login)
  /// ถ้ามี FK users.teacher_id -> teachers.teacher_id
  /// จะใช้ nested select; ถ้าโปรเจกต์ยังไม่ประกาศ FK จะ fallback เป็น 2 query
  Future<TeacherProfile> fetchByTeacherId(String teacherId) async {
    // พยายาม join แบบ nested ก่อน
    try {
      final data = await _sb
          .from('users')
          .select('name_thai,name_eng,email,tel,role,teacher_id, teachers ( department )')
          .eq('teacher_id', teacherId)
          .limit(1)
          .maybeSingle();

      if (data != null) {
        final nameEng = (data['name_eng'] as String?)?.trim();
        final nameThai = (data['name_thai'] as String?)?.trim();
        final email = (data['email'] as String?)?.trim() ?? '';
        final tel = (data['tel'] as String?)?.trim() ?? '';
        final role = (data['role'] as String?)?.trim();
        final dept = (data['teachers']?['department'] as String?)?.trim();

        return TeacherProfile(
          name: _orDash(nameEng ?? nameThai),
          email: _orDash(email),
          mobile: _orDash(tel),
          department: _orDash(dept),
          job: _orDash(role),       // ถ้าไม่มี role จะกลายเป็น "-"
          faculty: '-',             // ไม่มีใน schema ตอนนี้
          location: '-',            // ไม่มีใน schema ตอนนี้
          address: '-',             // ไม่มีใน schema ตอนนี้
        );
      }
    } catch (_) {
      // ถ้า nested ไม่ได้ (มักเกิดจากยังไม่ประกาศ FK) จะใช้ 2 query แทน
    }

    // --- Fallback: 2 query แยก ---
    final user = await _sb
        .from('users')
        .select('name_thai,name_eng,email,tel,role,teacher_id')
        .eq('teacher_id', teacherId)
        .limit(1)
        .maybeSingle();

    final teacher = await _sb
        .from('teachers')
        .select('department')
        .eq('teacher_id', teacherId)
        .limit(1)
        .maybeSingle();

    final nameEng = (user?['name_eng'] as String?)?.trim();
    final nameThai = (user?['name_thai'] as String?)?.trim();
    final email = (user?['email'] as String?)?.trim() ?? '';
    final tel = (user?['tel'] as String?)?.trim() ?? '';
    final role = (user?['role'] as String?)?.trim();
    final dept = (teacher?['department'] as String?)?.trim();

    return TeacherProfile(
      name: _orDash(nameEng ?? nameThai),
      email: _orDash(email),
      mobile: _orDash(tel),
      department: _orDash(dept),
      job: _orDash(role),
      faculty: '-',
      location: '-',
      address: '-',
    );
  }

  static String _orDash(String? v) {
    if (v == null) return '-';
    final s = v.trim();
    return s.isEmpty ? '-' : s;
  }
}
