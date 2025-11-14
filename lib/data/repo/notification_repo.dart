import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';

class NotificationRepo {
  final _sb = Supabase.instance.client;

  /// ดึงแจ้งเตือนสำหรับ "อาจารย์" คนนี้
  /// ถ้ายังไม่มีระบบ login: ใช้ teacherId จาก SharedPreferences มากรองก่อนก็ได้
  Future<List<Map<String, dynamic>>> fetchForTeacher({
    required String teacherId,
    int limit = 50,
  }) async {
    // lib/data/repo/notification_repo.dart
final rows = await _sb
    .from('notification')
    .select('''
      notification_id,
      status,
      target_role,
      target_teacher_id,
      target_student_id,
      created_at,
      source,
      message:message_id (name, body, type)  // ถ้ามีคอลัมน์ message_id
    ''')
    .or('target_role.eq.teacher,target_role.eq.all')
    .or('target_teacher_id.is.null,target_teacher_id.eq.$teacherId')
    .order('created_at', ascending: false)
    .limit(limit);

return List<Map<String, dynamic>>.from(rows).map((r) {
  final msg = Map<String, dynamic>.from(r['message'] ?? {});
  return {
    'id': r['notification_id'] as String,
    'unread': !(r['status'] as bool? ?? false),
    'title': (msg['name'] as String?) ?? '-',
    'body': (msg['body'] as String?) ?? '-',
    'type': (msg['type'] as String?) ?? (r['source'] as String? ?? 'info'),
    'created_at': DateTime.parse(r['created_at'] as String),
    // 'payload': null,   // ⬅️ ตัดทิ้งชั่วคราว
  };
}).toList();
  }

  /// กดอ่านแล้ว
  Future<void> markRead(String notificationId) async {
    await _sb
        .from('notification')
        .update({'status': true})
        .eq('notification_id', notificationId);
  }

  /// subscribe realtime (optional)
  /// ถ้าอยากอัปเดตทันทีเมื่อมี noti ใหม่
  RealtimeChannel subscribeTeacher({
    required String teacherId,
    required void Function() onChange,
  }) {
    final ch = _sb.channel('noti-teacher-$teacherId');

    ch.onPostgresChanges(
      event: PostgresChangeEvent.insert,
      schema: 'public',
      table: 'notification',
      callback: (payload) {
        onChange();
      },
    );

    ch.onPostgresChanges(
      event: PostgresChangeEvent.update,
      schema: 'public',
      table: 'notification',
      callback: (payload) {
        onChange();
      },
    );

    ch.subscribe();
    return ch;
  }
}
