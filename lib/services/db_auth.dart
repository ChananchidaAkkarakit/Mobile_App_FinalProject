import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DbUser {
  final String userId;         // users.user_id
  final String role;           // 'teacher' | 'student' | 'admin' ...
  final String displayName;    // users.name_thai (สำรองไว้)
  final String? nameThai;      // users.name_thai (UI ใช้ชื่อนี้)
  final String? email;         // users.email   (UI ใช้ชื่อนี้)
  final String? teacherId;     // users.teacher_id
  final String? studentId;     // users.student_id

  DbUser({
    required this.userId,
    required this.role,
    required this.displayName,
    this.nameThai,
    this.email,
    this.teacherId,
    this.studentId,
  });
}

class DbAuth {
  static const _kLoggedIn  = 'is_logged_in';
  static const _kUserId    = 'user_id';
  static const _kRole      = 'role';
  static const _kDisplay   = 'display_name';
  static const _kTeacherId = 'teacher_id';
  static const _kStudentId = 'student_id';
  // เพื่อความเข้ากันได้กับหน้าที่อ้างอิงชื่อคีย์เหล่านี้
  static const _kNameThai  = 'name_thai';
  static const _kEmail     = 'email';

  /// ล็อกอินด้วย student_id / teacher_id / email + password
  /// NOTE: ตัวอย่างนี้เทียบรหัสผ่านแบบ plain text (เปลี่ยนเป็น verify hash ตามระบบจริงของคุณ)
  static Future<DbUser?> loginWithIdAndPassword(
    String idOrEmail,
    String password,
  ) async {
    final c = Supabase.instance.client;
    try {
      final u = await c
          .from('users')
          .select('user_id, role, name_thai, teacher_id, student_id, password, email')
          .or('student_id.eq.$idOrEmail,teacher_id.eq.$idOrEmail,email.eq.$idOrEmail')
          .maybeSingle();

      if (u == null) return null; // ไม่พบผู้ใช้

      // ---- ตรวจรหัสผ่าน (ปรับเป็น hash verify ถ้าคุณใช้ bcrypt/argon2) ----
      final dbPass = (u['password'] ?? '').toString();
      if (dbPass != password) return null;

      // ---- role fallback ถ้าใน DB ว่าง ----
      final rawRole = (u['role'] as String?)?.trim() ?? '';
      final resolvedRole = rawRole.isNotEmpty
          ? rawRole
          : (u['teacher_id'] != null && (u['teacher_id'] as String).isNotEmpty)
              ? 'teacher'
              : (u['student_id'] != null && (u['student_id'] as String).isNotEmpty)
                  ? 'student'
                  : 'unknown';

      final user = DbUser(
        userId: (u['user_id'] ?? '').toString(),
        role: resolvedRole,
        displayName: (u['name_thai'] ?? '').toString(),
        nameThai: (u['name_thai'] as String?),
        email: (u['email'] as String?),
        teacherId: u['teacher_id'] as String?,
        studentId: u['student_id'] as String?,
      );

      return _persist(user);
    } catch (e, st) {
      debugPrint('DbAuth.login error: $e\n$st');
      rethrow;
    }
  }

  static Future<DbUser?> _persist(DbUser u) async {
    final p = await SharedPreferences.getInstance();

    // ล้างค่าเก่าที่อาจค้าง
    await p.remove(_kTeacherId);
    await p.remove(_kStudentId);
    await p.remove(_kNameThai);
    await p.remove(_kEmail);

    await p.setBool(_kLoggedIn, true);
    await p.setString(_kUserId, u.userId);
    await p.setString(_kRole, u.role);
    await p.setString(_kDisplay, u.displayName);

    if ((u.nameThai ?? '').isNotEmpty) {
      await p.setString(_kNameThai, u.nameThai!);
    }
    if ((u.email ?? '').isNotEmpty) {
      await p.setString(_kEmail, u.email!);
    }
    if ((u.teacherId ?? '').isNotEmpty) {
      await p.setString(_kTeacherId, u.teacherId!);
    }
    if ((u.studentId ?? '').isNotEmpty) {
      await p.setString(_kStudentId, u.studentId!);
    }

    return u;
  }

  static Future<void> logout() async {
    final p = await SharedPreferences.getInstance();
    await p.clear();
  }

  static Future<DbUser?> currentUser() async {
    final p = await SharedPreferences.getInstance();
    if (!(p.getBool(_kLoggedIn) ?? false)) return null;

    final id   = p.getString(_kUserId);
    final rl   = p.getString(_kRole);
    final dsp  = p.getString(_kDisplay) ?? '';
    final tid  = p.getString(_kTeacherId);
    final sid  = p.getString(_kStudentId);
    final nth  = p.getString(_kNameThai);
    final mail = p.getString(_kEmail);

    if (id == null || rl == null) return null;

    return DbUser(
      userId: id,
      role: rl,
      displayName: dsp,
      nameThai: nth,
      email: mail,
      teacherId: tid,
      studentId: sid,
    );
  }
}
