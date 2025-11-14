import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/supabase_client.dart';
import '../../feature/teacher/monitoring/monitoring_screen.dart';

class SubmissionRow {
  final String studentId, studentName, subject;
  final DateTime timestamp;
  SubmissionRow({
    required this.studentId,
    required this.studentName,
    required this.subject,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() => {
    'studentId': studentId,
    'studentName': studentName,
    'subject': subject,
    'timestamp': timestamp,
  };
}

class SensorLikeLogRow {
  final DateTime timestamp;
  SensorLikeLogRow({required this.timestamp});
  Map<String, dynamic> toMap() => {'timestamp': timestamp};
}

class SlotInfo {
  final bool isOpen;
  final int? capacityPercent; // จาก v_slots
  final int? capacityMm; // จาก v_slots (optional)
  final String? connectionStatus; // 'online' | 'offline' | 'unknown'
  SlotInfo({
    required this.isOpen,
    this.capacityPercent,
    this.capacityMm,
    this.connectionStatus,
  });

  Map<String, dynamic> toMap() => {
    'is_open': isOpen,
    'capacity_percent': capacityPercent,
    'capacityPercent': capacityPercent,
    'capacity_mm': capacityMm,
    'capacityMm': capacityMm,
    'connection_status': connectionStatus,
    'connectionStatus': connectionStatus,
  };
}

class MonitoringRepo {
  final SupabaseClient _sb = SB.i;

  // helper เล็กน้อย
  int _clamp0to100(num? n) =>
      (n == null || !n.isFinite) ? 0 : n.clamp(0, 100).round();
  num? _asNum(dynamic v) {
    if (v == null) return null;
    if (v is num) return v;
    if (v is String) return num.tryParse(v.trim());
    return null;
  }

  // 0–1 → % / 0–100 → % (คงเดิม)
  int _normalizePercent(num? p) {
    if (p == null || !p.isFinite) return 0;
    final v = p <= 1 ? p * 100 : p;
    return _clamp0to100(v);
  }

  // mm → % (กลับสเกล) ใช้แค่ตอน fallback ภายในเท่านั้น
  int _mmToPercent(num? mm, {int maxMm = 200}) {
    if (mm == null || !mm.isFinite) return 0;
    return _clamp0to100(100 - (mm / maxMm) * 100);
  }

  // helper แปลงค่าจาก DB → UI
  String _toUiConn(dynamic v) {
    final s = (v is String) ? v.trim().toLowerCase() : v;
    if (v == true || s == 'true' || v == 1 || s == '1' || s == 'active') {
      return 'online';
    }
    if (v == false || s == 'false' || v == 0 || s == '0' || s == 'inactive') {
      return 'offline';
    }
    return 'unknown';
  }

  /// ดึงสถานะช่อง: ใช้ % จาก view เป็นหลัก ไม่เผยแพร่ mm ออกไป
  Future<SlotInfo> fetchSlotInfo(String slotId) async {
    // 1) ใช้ view v_slots ก่อน (เหมือนหน้าเว็บ)
    final view = await _sb
        .from('v_slots')
        .select('is_open, capacity_percent, connection_status')
        .eq('slot_id', slotId)
        .maybeSingle();

    if (view != null) {
      final bool isOpen = (view['is_open'] as bool?) ?? false;
      final int pct = _normalizePercent(_asNum(view['capacity_percent']));
      final String conn = _toUiConn(view['connection_status']);
      return SlotInfo(isOpen: isOpen, capacityPercent: pct);
    }

    // 2) Fallback: ไม่มี view → คำนวณ % จาก mm (slots.capacity) ภายในเท่านั้น
    final legacy = await _sb
        .from('slots')
        .select('is_open, capacity, connection_status')
        .eq('slot_id', slotId)
        .maybeSingle();

    final String conn2 = _toUiConn(legacy?['connection_status']); // ADD
    return SlotInfo(
      isOpen: (legacy?['is_open'] as bool?) ?? false,
      capacityPercent: _mmToPercent(_asNum(legacy?['capacity']), maxMm: 200),
      connectionStatus: conn2, // ADD
    );
  }

  Future<int?> fetchCapacityPercentFromView(String slotId) async {
    final row = await _sb
        .from('v_slots')
        .select('capacity_percent')
        .eq('slot_id', slotId)
        .maybeSingle();

    if (row == null) return null;
    final raw = row['capacity_percent'];
    num? n;
    if (raw is num) n = raw;
    if (raw is String) n = num.tryParse(raw.trim());
    if (n == null || !n.isFinite) return null;

    // รองรับทั้ง 0–1 และ 0–100
    final pct = n <= 1 ? n * 100 : n;
    return pct.clamp(0, 100).round();
  }

  Future<int> countSubmissions(String slotId) async {
    final data = await _sb
        .from('submissions')
        .select('submission_id')
        .eq('slot_id', slotId);

    return (data as List).length;
  }

  Future<List<SubmissionRow>> fetchSubmissionsWithStudent({
    required String slotId,
    int limit = 200,
  }) async {
    // ---- 1) พยายาม nested join ก่อน ----
    try {
      final data = await _sb
          .from('submissions')
          .select(
            'student_id, content_text, created_at, students(name_thai, name_eng)',
          )
          .eq('slot_id', slotId)
          .order('created_at', ascending: false)
          .limit(limit);

      return (data as List).map((e) {
        final String? nameThai = (e['students']?['name_thai'] as String?)
            ?.trim();
        final String? nameEng = (e['students']?['name_eng'] as String?)?.trim();
        final String? idMaybe = e['student_id'] as String?;

        final String name = (nameEng != null && nameEng.isNotEmpty)
            ? nameEng
            : (nameThai != null && nameThai.isNotEmpty)
            ? nameThai
            : (idMaybe ?? '-');

        final String? subjectMaybe = (e['content_text'] as String?)?.trim();
        final String subject = (subjectMaybe != null && subjectMaybe.isNotEmpty)
            ? subjectMaybe
            : '-';

        final DateTime ts = DateTime.parse(e['created_at'] as String).toLocal();

        return SubmissionRow(
          studentId: idMaybe ?? '-',
          studentName: name,
          subject: subject,
          timestamp: ts,
        );
      }).toList();
    } catch (_) {
      // ---- 2) Fallback: ไม่มี FK → query ธรรมดา + ดึงชื่อทีละตัว ----
      final subs = await _sb
          .from('submissions')
          .select('student_id, content_text, created_at')
          .eq('slot_id', slotId)
          .order('created_at', ascending: false)
          .limit(limit);

      final List<SubmissionRow> result = [];
      for (final e in (subs as List)) {
        final String id = (e['student_id'] as String?) ?? '-';

        // ดึงชื่อจาก students แบบทีละ record
        String displayName = id;
        try {
          final stu = await _sb
              .from('students')
              .select('name_thai, name_eng')
              .eq('student_id', id)
              .maybeSingle();

          final String? eng = (stu?['name_eng'] as String?)?.trim();
          final String? tha = (stu?['name_thai'] as String?)?.trim();
          displayName = (eng != null && eng.isNotEmpty)
              ? eng
              : (tha != null && tha.isNotEmpty)
              ? tha
              : id; // ถ้าไม่มีชื่อ ใช้ id
        } catch (_) {
          // เงียบไว้ ใช้ id
        }

        final String? subjectMaybe = (e['content_text'] as String?)?.trim();
        final String subject = (subjectMaybe != null && subjectMaybe.isNotEmpty)
            ? subjectMaybe
            : '-';

        final DateTime ts = DateTime.parse(e['created_at'] as String).toLocal();

        result.add(
          SubmissionRow(
            studentId: id,
            studentName: displayName,
            subject: subject,
            timestamp: ts,
          ),
        );
      }
      return result;
    }
  }

  Future<List<SensorLikeLogRow>> fetchActivationLogs({
    required String slotId,
    int limit = 30,
  }) async {
    final data = await _sb
        .from('activation_logs')
        .select('created_at')
        .eq('slot_id', slotId)
        .order('created_at', ascending: false)
        .limit(limit);

    return (data as List)
        .map(
          (e) => SensorLikeLogRow(
            timestamp: DateTime.parse(e['created_at'] as String).toLocal(),
          ),
        )
        .toList();
  }

  /// ดึง submissions ทั้งหมดของอาจารย์นี้ (ไม่ต้องรู้ slot)
  // lib/data/repo/monitoring_repo.dart

  Future<List<SubmissionRow>> fetchSubmissionsByTeacher({
    required String teacherId,
    int limit = 200,
  }) async {
    final data = await _sb
        .from('submissions')
        .select(
          'student_id, content_text, created_at, students(name_thai, name_eng)',
        )
        .eq('teacher_id', teacherId)
        .order('created_at', ascending: false)
        .limit(limit);

    return (data as List).map((e) {
      final String id = (e['student_id'] as String?) ?? '-';
      final String? thai = (e['students']?['name_thai'] as String?)?.trim();
      final String? eng = (e['students']?['name_eng'] as String?)?.trim();

      // ✅ ชื่อไทยก่อน ถ้าไม่มีค่อยใช้อังกฤษ/รหัส
      final String name = (thai != null && thai.isNotEmpty)
          ? thai
          : (eng != null && eng.isNotEmpty ? eng : id);

      final String subject =
          ((e['content_text'] as String?)?.trim().isNotEmpty ?? false)
          ? (e['content_text'] as String)
          : '-';

      final DateTime ts = DateTime.parse(e['created_at'] as String).toLocal();

      return SubmissionRow(
        studentId: id,
        studentName: name,
        subject: subject,
        timestamp: ts,
      );
    }).toList();
  }

  Future<String?> fetchFirstSlotIdByTeacher(String teacherId) async {
    final row = await _sb
        .from('slots')
        .select('slot_id')
        .eq('teacher_id', teacherId)
        .order('created_at', ascending: true)
        .limit(1)
        .maybeSingle();

    return row?['slot_id'] as String?;
  }

  // MonitoringRepo: เพิ่มฟังก์ชันรวมค่า
  // รวม capacity ที่ใช้ไปของทุกช่อง (คุณมีแล้ว)
  Future<int> sumUsedCapacityByTeacher(String teacherId) async {
    final rows = await _sb
        .from('slots')
        .select('capacity, connection_status')
        .eq('teacher_id', teacherId);
    int sum = 0;
    for (final r in (rows as List)) {
      if (r['connection_status'] == 'active') {
        final c = r['capacity'] as int?;
        if (c != null) sum += c;
      }
    }
    return sum;
  }

  // นับจำนวนช่องของอาจารย์ (นับเฉพาะ active)
  Future<int> countActiveSlotsByTeacher(String teacherId) async {
    final rows = await _sb
        .from('slots')
        .select('slot_id, connection_status')
        .eq('teacher_id', teacherId);
    return (rows as List)
        .where((r) => r['connection_status'] == 'active')
        .length;
  }
}
