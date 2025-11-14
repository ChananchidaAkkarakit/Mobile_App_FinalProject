import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mobile_app/feature/student/home/home_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:mobile_app/feature/student/qrcode_from/Submit_screen.dart';
import '../../student/turn_in/turn_in_screen.dart';

// MQTT
import 'dart:convert';
import 'dart:async';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

// ✅ ใช้ของเว็บ/มอนิเตอร์ร่วมกัน
import 'package:mobile_app/utils/metrics.dart';
import 'package:mobile_app/data/repo/monitoring_repo.dart';

// ✅ helper: ให้เหลือแต่เลข และต้อง 13 หลัก
String? normalizeStudentId(String raw) {
  final digits = raw.trim().toLowerCase().replaceAll(RegExp(r'[^0-9]'), '');
  return digits.length == 13 ? digits : null;
}

class FormPage extends StatefulWidget {
  final String id; // qr_value ที่สแกนมา
  const FormPage({Key? key, required this.id}) : super(key: key);

  @override
  State<FormPage> createState() => _FormPageState();
}

class _FormPageState extends State<FormPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _studentIdController = TextEditingController();
  final FocusNode _nameFocusNode = FocusNode();
  final FocusNode _studentIdFocusNode = FocusNode();

  bool _loading = true;
  String? _error;

  // ข้อมูลจาก DB (มาจาก verify_qr_and_load_form)
  String? _teacherId;
  String? _teacherName;
  String? _slotId;
  String? _cupboardId;
  List<Map<String, dynamic>> _subjects = [];
  String? _selectedSubjectId;

  // ---------- MQTT + DB ----------
  final repo = MonitoringRepo();
  MqttServerClient? _client;
  Timer? _openConfirmTimer; // เผื่อใช้ภายหลัง (ตอนนี้ไม่ได้ใช้)

  bool isOpen = false; // ไม่โชว์ผู้ใช้ แต่คงตัวแปรไว้
  bool sendingOpen = false;
  bool awaitingClose = false;
  String connection_status = 'unknown';

  int capacityPercent = 0; // 0–100
  String capacityText = "0%";

  // ระยะเวลา auto-close ของ slot (มิลลิวินาที)
  static const int _kSlotAutoCloseMs = 10000;

  bool _cameraRunning = true;
  // ===== helpers =====
  num? _parseNum(dynamic v) {
    if (v == null) return null;
    if (v is num) return v;
    if (v is String) {
      final s = v.trim();
      if (s.isEmpty) return null;
      return num.tryParse(s);
    }
    return null;
  }

  String _parseConn(dynamic v) {
    final String? s = v is String ? v.trim().toLowerCase() : null;
    if (v == true || s == 'true' || v == 1 || s == '1' || s == 'active') {
      return 'online';
    }
    if (v == false || s == 'false' || v == 0 || s == '0' || s == 'inactive') {
      return 'offline';
    }
    return 'unknown';
  }

  // === Helpers สำหรับ subject ที่ถูกเลือก ===
  Map<String, dynamic>? get _selectedSubjectMap {
    final sel = _selectedSubjectId;
    if (sel == null) return null;

    // value แบบ name::<ชื่อ>
    if (sel.startsWith('name::')) {
      final n = sel.substring('name::'.length);
      try {
        return _subjects.firstWhere(
          (s) => (s['subject_name']?.toString() ?? '') == n,
        );
      } catch (_) {
        return null;
      }
    }

    // value แบบเป็น id (string ของตัวเลข)
    try {
      return _subjects.firstWhere(
        (s) => (s['subject_id']?.toString() ?? '') == sel,
      );
    } catch (_) {
      return null;
    }
  }

  String get _selectedSubjectName =>
      _selectedSubjectMap?['subject_name']?.toString() ?? '-';
  Future<void> _prefillFromTestStudentId() async {
    if (!kUseTestProfile) return;
    final sp = Supabase.instance.client;

    try {
      final normalized = normalizeStudentId(kTestStudentId) ?? kTestStudentId;

      // ✅ ค้นหาแบบเลขล้วนก่อน และ fallback s+เลข เผื่อยังมีข้อมูล legacy
      final row = await sp
          .from('students')
          .select('student_id,name_thai,name_eng')
          .or('student_id.eq.$normalized,student_id.eq.s$normalized')
          .maybeSingle();

      if (row != null) {
        final sid = (row['student_id'] ?? '')
            .toString(); // จะได้เลขล้วน ถ้า DB migrate แล้ว
        final name = (row['name_thai'] ?? row['name_eng'] ?? '').toString();

        if (!mounted) return;
        setState(() {
          _studentIdController.text = sid;
          _nameController.text = name;
        });
      } else {
        // ถ้าไม่พบ ก็กรอกเลขล้วนไว้ให้
        if (!mounted) return;
        setState(() => _studentIdController.text = normalized);
      }
    } catch (e) {
      debugPrint('prefill test profile error: $e');
      if (mounted) {
        setState(() => _studentIdController.text = kTestStudentId);
      }
    }
  }

  Future<void> _refreshPercentFromView(String slotId) async {
    try {
      final p = await repo.fetchCapacityPercentFromView(slotId);
      if (!mounted || p == null) return;
      setState(() {
        capacityPercent = p;
        capacityText = formatCapacityText(p); // "xx%"
      });
    } catch (e) {
      debugPrint('refreshPercentFromView error: $e');
    }
  }

  Future<void> _refreshConnFromView(String slotId) async {
    try {
      final s = await repo.fetchSlotInfo(slotId);
      if (!mounted) return;
      if (s.connectionStatus != null) {
        setState(() => connection_status = s.connectionStatus!);
      }
    } catch (e) {
      debugPrint('refreshConnFromView error: $e');
    }
  }

  // ---------- MQTT: connect แบบไม่ subscribe/ไม่ listen ----------
  Future<void> _connectMqtt() async {
    if (_cupboardId == null || _slotId == null) return;

    // ถ้าต่ออยู่แล้วพอเลย
    if (_client != null &&
        _client!.connectionStatus?.state == MqttConnectionState.connected) {
      return;
    }

    const broker = 'ee38d9fe513a4afb8bb50ae73c6adc3a.s1.eu.hivemq.cloud';
    const port = 8883; // TLS over TCP
    const username = 'web_app';
    const password = 'Web_1234';

    final clientId = 'student_form_${_slotId!}';
    _client = MqttServerClient.withPort(broker, clientId, port)
      ..secure = true
      ..useWebSocket = false
      ..setProtocolV311()
      ..autoReconnect = true
      ..resubscribeOnAutoReconnect = true
      ..keepAlivePeriod = 20
      ..logging(on: true)
      ..connectionMessage = MqttConnectMessage()
          .withClientIdentifier(clientId)
          .authenticateAs(username, password)
          .startClean()
          .withWillQos(MqttQos.atMostOnce);

    try {
      await _client!.connect();
      debugPrint('MQTT connected (FormPage)');
    } catch (e) {
      debugPrint('MQTT connect failed (FormPage): $e');
      _client?.disconnect();
    }
  }

  // ใช้ instance เดิม; ถ้าไม่ต่อให้ต่อใหม่
  Future<void> _ensureConnected() async {
    if (_client == null) {
      await _connectMqtt();
      return;
    }
    if (_client!.connectionStatus?.state != MqttConnectionState.connected) {
      try {
        await _client!.connect();
      } catch (_) {
        await _connectMqtt();
      }
    }
  }

  // ---------- publish คำสั่งเปิด slot เท่านั้น ----------
  Future<bool> publishSlotOpen({
    required String cupboardId,
    required String slotId,
    required String nonce,
    int autoCloseMs = _kSlotAutoCloseMs,
  }) async {
    try {
      await _ensureConnected();
      if (_client?.connectionStatus?.state != MqttConnectionState.connected) {
        debugPrint('❌ not connected, cannot publish');
        return false;
      }

      final topic = 'smartlocker/$cupboardId/slot_id/$slotId/command_open/slot';
      final payload = jsonEncode({'role': 'student'});

      final b = MqttClientPayloadBuilder()..addString(payload);
      final mid = _client!.publishMessage(
        topic,
        MqttQos.atLeastOnce,
        b.payload!,
      );
      debugPrint('📤 published $topic (QoS0) via TLS:8883 mid=$mid');

      // ไม่ต้องรอ ACK/STATUS ตาม requirement
      return true;
    } catch (e) {
      debugPrint('❌ publishSlotOpen error: $e');
      return false;
    }
  }

  // ===== TEST ONLY =====
  // ===== TEST ONLY =====
  static const bool kUseTestProfile = true; // ปิดเป็น false ตอนโปรดักชัน
  static const String kTestStudentId =
      '1165104005905'; // ✅ ตัวอย่าง 13 หลักล้วน

  @override
  void initState() {
    super.initState();
    _prefillFromTestStudentId(); // ⬅️ เรียกก่อน
    _loadFormData();
  }

  @override
  void dispose() {
    _openConfirmTimer?.cancel();
    _client?.disconnect();
    super.dispose();
  }

  Map<String, dynamic> _coerceToMap(dynamic v) {
    if (v is Map) return Map<String, dynamic>.from(v);
    if (v is String) {
      try {
        final d = jsonDecode(v);
        if (d is Map) return Map<String, dynamic>.from(d);
      } catch (_) {}
    }
    throw StateError('Unexpected root type from RPC: ${v.runtimeType}');
  }

  List<Map<String, dynamic>> _normalizeSubjects(dynamic raw) {
    final out = <Map<String, dynamic>>[];
    if (raw == null) return out;

    bool _isNumeric(dynamic v) =>
        v is num || int.tryParse(v.toString()) != null;

    if (raw is List) {
      for (final e in raw) {
        if (e is Map) {
          final sid = (e['subject_id'] ?? e['id']);
          final sname = (e['subject_name'] ?? e['name'] ?? e['subject']);

          out.add({
            'subject_id': _isNumeric(sid)
                ? sid.toString()
                : null, // ✅ ใส่เฉพาะถ้าเป็นเลข
            'subject_name': sname?.toString() ?? '',
          });
        } else {
          out.add({'subject_id': null, 'subject_name': e.toString()});
        }
      }
      return out;
    }

    if (raw is String) {
      try {
        final decoded = jsonDecode(raw);
        return _normalizeSubjects(decoded);
      } catch (_) {
        return [
          {'subject_id': null, 'subject_name': raw},
        ];
      }
    }

    return [
      {'subject_id': null, 'subject_name': raw.toString()},
    ];
  }

  // ---------- LOAD FORM ----------
  // ---------- LOAD FORM ----------
  Future<void> _loadFormData() async {
    try {
      final sp = Supabase.instance.client;

      // ✅ 0) เช็กก่อนว่า QR ยัง active อยู่ไหม (เวอร์ชันที่ถูกกับ maybeSingle v2)
      Map<String, dynamic>? qrData;
      try {
        qrData = await sp
            .from('qrcodes')
            .select('qr_id, is_active')
            .eq('qr_value', widget.id) // 👈 ใช้ qr_value ที่สแกนมา
            .maybeSingle();            // คืนมาเป็น Map<String, dynamic>? ตรงๆ
      } on PostgrestException catch (e) {
        // ปัญหาที่ฝั่ง DB / RLS
        debugPrint('check qrcodes error: ${e.message}');
        setState(() {
          _error =
              'ไม่สามารถตรวจสอบสถานะ QR ได้ กรุณาลองใหม่หรือติดต่อเจ้าหน้าที่';
          _loading = false;
        });
        return;
      }

      final isActive = qrData != null && qrData['is_active'] == true;

      if (!isActive) {
        // (ถ้าอยาก log ลง DB ค่อยเพิ่ม insert ตรงนี้ภายหลังได้)
        setState(() {
          _error =
              'QR นี้ถูกปิดใช้งานหรือระบบไม่พร้อมใช้งานในขณะนี้\nกรุณาติดต่ออาจารย์หรืองานภาควิชา';
          _loading = false;
        });
        return; // ⛔ ไม่เรียก RPC ต่อ ไม่โหลดฟอร์ม
      }

      // ✅ 1) ถึงตรงนี้คือ QR ยัง active → ค่อยเรียก RPC เดิม
      final res = await sp.rpc(
        'verify_qr_and_load_form_v2',
        params: {'p_qr_value': widget.id},
      );

      // ห่อ root ให้เป็น Map เสมอ (เหมือนเดิม)
      Map<String, dynamic> data;
      if (res is List && res.isNotEmpty) {
        data = _coerceToMap(res.first);
      } else {
        data = _coerceToMap(res);
      }

      final subjectsParsed = _normalizeSubjects(data['subjects']);
      debugPrint('RPC raw = $res');
      debugPrint('subjects = ${data['subjects']}');

      // อัปเดตสถานะครั้งเดียว (เหมือนเดิม)
      setState(() {
        _teacherId = data['teacher_id']?.toString();
        _teacherName =
            (data['teacher_name_thai'] ??
                    data['teacher_name_eng'] ??
                    data['teacher_id'] ??
                    '-')
                .toString();

        _slotId = data['slot_id']?.toString();
        _cupboardId = data['cupboard_id']?.toString();
        _subjects = subjectsParsed;

        // auto-select รายการแรกถ้ายังไม่มี (โค้ดเดิมของคุณ)
        if (_selectedSubjectId == null && _subjects.isNotEmpty) {
          final f = _subjects.first;
          final fid = (f['subject_id']?.toString() ?? '').trim();
          _selectedSubjectId =
              fid.isNotEmpty ? fid : 'name::${f['subject_name'] ?? ''}';
        }

        final vals = _subjects.map((s) {
          final id = (s['subject_id']?.toString() ?? '').trim();
          final name = (s['subject_name']?.toString() ?? '').trim();
          return id.isNotEmpty ? id : 'name::$name';
        }).toList();

        final count = vals.where((v) => v == _selectedSubjectId).length;
        if (count != 1) {
          _selectedSubjectId = null;
        }

        _loading = false;
      });

      if (_slotId != null) {
        await _refreshPercentFromView(_slotId!);
        await _refreshConnFromView(_slotId!);
      }
      await _connectMqtt();
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  // ---------- SUBMIT ----------
  void _submit() {
    if (_nameController.text.isEmpty ||
        _studentIdController.text.isEmpty ||
        _selectedSubjectId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('กรุณากรอกข้อมูลให้ครบถ้วน')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF0C3C87), width: 1.5),
        ),
        backgroundColor: const Color(0xFFFFFEF9),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: const BoxDecoration(
                color: Color(0xFFDCE6F7),
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'ยืนยันข้อมูล',
                    style: GoogleFonts.notoSansThai(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF0C3C87),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(Icons.close, color: Color(0xFF0C3C87)),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1.5, color: Color(0xFF0C3C87)),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'ชื่อ : ${_nameController.text}\n'
                'รหัสนักศึกษา : ${_studentIdController.text}\n'
                'วิชา : ${_selectedSubjectName}\n'
                'อาจารย์ : $_teacherName',
                style: GoogleFonts.notoSansThai(fontSize: 14),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ElevatedButton(
                onPressed: () async {
                  Navigator.pop(context);

                  if (_slotId == null ||
                      _cupboardId == null ||
                      _teacherId == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('ข้อมูล QR ไม่ครบถ้วน')),
                    );
                    return;
                  }

                  final subj = _selectedSubjectMap;
                  if (subj == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('กรุณาเลือกวิชา')),
                    );
                    return;
                  }

                  final sp = Supabase.instance.client;

                  // --- พยายามให้ได้ subjectId (int) แบบปลอดภัย ---
                  int? subjectId;
                  final rawId = subj['subject_id'];
                  final rawIdStr = rawId?.toString();

                  // 1) ถ้าเป็นตัวเลขอยู่แล้ว ใช้ได้เลย
                  if (rawIdStr != null) {
                    subjectId = int.tryParse(rawIdStr);
                  }

                  // 2) ถ้าไม่ใช่ตัวเลข ลองหา id จากชื่อวิชา
                  if (subjectId == null) {
                    final subjectName = subj['subject_name']?.toString();
                    if (subjectName == null || subjectName.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('รูปแบบข้อมูลวิชาไม่ถูกต้อง'),
                        ),
                      );
                      return;
                    }

                    try {
                      // ดึง id จากชื่อวิชา (ชื่อคอลัมน์ปรับตาม schema จริง: name/subject_name)
                      final rows1 = await sp
                          .from('subjects')
                          .select('subject_id,subject_name')
                          .eq('subject_name', subjectName)
                          .limit(1);

                      List rows = (rows1 as List);
                      if (rows.isEmpty) {
                        final rows2 = await sp
                            .from('subjects')
                            .select('subject_id,subject_name')
                            .ilike('subject_name', subjectName)
                            .limit(1);
                        rows = (rows2 as List);
                      }
                      if (rows.isNotEmpty && rows.first['subject_id'] != null) {
                        subjectId = (rows.first['subject_id'] as num).toInt();
                      }
                    } catch (e) {
                      debugPrint('lookup subject id error: $e');
                    }
                  }

                  if (subjectId == null) {
                    // ปิดท้าย: ถ้ายังไม่ได้ id จริง ๆ
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('ไม่พบรหัสวิชาในระบบ กรุณาติดต่อผู้ดูแล'),
                      ),
                    );
                    return;
                  }

                  try {
                    final nonce = DateTime.now().millisecondsSinceEpoch
                        .toString();

                    // ก่อนเรียก sp.rpc(...)
                    final sid = normalizeStudentId(_studentIdController.text);
                    if (sid == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('รหัสนักศึกษาต้องเป็นตัวเลข 13 หลัก'),
                        ),
                      );
                      return;
                    }

                    // ... แล้วตอนเรียก RPC ให้ใช้ sid
                    await sp.rpc(
                      'submit_and_notify_and_open_slot',
                      params: {
                        'p_content': _nameController.text.trim(),
                        'p_subject_id': subjectId,
                        'p_nonce': nonce,
                        'p_slot_id': _slotId,
                        'p_student_id': sid, // ✅ ส่งเลขล้วน
                        'p_teacher_id': _teacherId,
                      },
                    );

                    setState(() => sendingOpen = true);
                    final ok = await publishSlotOpen(
                      cupboardId: _cupboardId!,
                      slotId: _slotId!,
                      nonce: nonce,
                      autoCloseMs: _kSlotAutoCloseMs,
                    );
                    setState(() => sendingOpen = false);

                    if (!ok) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('สั่งเปิดช่องไม่สำเร็จ (MQTT)'),
                        ),
                      );
                      return;
                    }

                    if (!mounted) return;
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SubmitScreen(submitted: DateTime.now()),
                      ),
                    );
                  } on PostgrestException catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'ส่งไม่สำเร็จ: ${e.message ?? e.code ?? e.toString()}',
                        ),
                      ),
                    );
                  } catch (e) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text('ข้อผิดพลาด: $e')));
                  }
                },

                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0C3C87),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: const Text(
                  'ตกลง',
                  style: TextStyle(color: Colors.white, fontSize: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- UI ----------
  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return Scaffold(body: Center(child: Text('Error: $_error')));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFFFEF9),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 30),
              Text(
                'Assignment',
                style: GoogleFonts.inter(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  color: const Color(0xFF0C3C87),
                ),
              ),
              const SizedBox(height: 20),
              CircleAvatar(
                radius: 32,
                backgroundColor: Colors.grey.shade300,
                child: const Icon(
                  Icons.person,
                  size: 40,
                  color: Color(0xFF0C3C87),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'อาจารย์ $_teacherName',
                style: GoogleFonts.notoSansThai(
                  fontSize: 16,
                  color: const Color(0xFF0C3C87),
                ),
              ),
              const SizedBox(height: 24),
              _buildRoundedInput(
                'ชื่อ-นามสกุล',
                _nameController,
                _nameFocusNode,
                readOnly: _nameController.text.isNotEmpty,
              ),
              const SizedBox(height: 16),
              _buildRoundedInput(
                'รหัสนักศึกษา',
                _studentIdController,
                _studentIdFocusNode,
                readOnly: _studentIdController.text.isNotEmpty,
              ),
              const SizedBox(height: 16),
              _buildSubjectDropdown(),
              const SizedBox(height: 32),
              _buildSubmitButton(),
              const SizedBox(height: 24),
              _buildBackButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoundedInput(
    String hint,
    TextEditingController controller,
    FocusNode focusNode, {
    bool readOnly = false,
  }) {
    return SizedBox(
      width: 290,
      height: 50,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        readOnly: readOnly,
        enableInteractiveSelection: !readOnly,
        style: GoogleFonts.notoSansThai(fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 14,
            horizontal: 20,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: const BorderSide(color: Color(0xFFCBDCEB), width: 1.5),
          ),
        ),
      ),
    );
  }

  Widget _buildSubjectDropdown() {
    // สร้างรายการ + กันค่าซ้ำด้วย Set
    final seen = <String>{};
    final items = <DropdownMenuItem<String>>[];
    for (final s in _subjects) {
      final id = (s['subject_id']?.toString() ?? '').trim();
      final name = (s['subject_name']?.toString() ?? '-').trim();
      final v = id.isNotEmpty ? id : 'name::$name';
      if (seen.add(v)) {
        items.add(
          DropdownMenuItem<String>(
            value: v,
            child: Text(name, style: GoogleFonts.inter(fontSize: 14)),
          ),
        );
      }
    }

    // ใช้ค่า value ก็ต่อเมื่อในรายการมี “พอดี 1 อัน”
    final hasExactlyOneMatch =
        items.where((it) => it.value == _selectedSubjectId).length == 1;
    final safeValue = hasExactlyOneMatch ? _selectedSubjectId : null;

    return SizedBox(
      width: 290,
      height: 50,
      child: DropdownButton2<String>(
        isExpanded: true,
        hint: Text(
          'วิชา',
          style: GoogleFonts.notoSansThai(
            color: Colors.grey.shade700,
            fontSize: 14,
          ),
        ),
        value: safeValue,
        onChanged: (value) => setState(() => _selectedSubjectId = value),
        items: items,
      ),
    );
  }

  Widget _buildSubmitButton() {
    return ElevatedButton(
      onPressed: _submit,
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF0C3C87),
        minimumSize: const Size(290, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      ),
      child: const Text(
        'ยืนยัน',
        style: TextStyle(color: Colors.white, fontSize: 16),
      ),
    );
  }

  Widget _buildBackButton() {
    return SizedBox(
      width: double.infinity,
      height: 40,
      child: ElevatedButton(
        onPressed: () {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const StudentHomeScreen()),
            (route) => false,
          );
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFCBDCEB),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Transform.rotate(
              angle: 3.1416,
              child: SvgPicture.asset(
                'assets/icons/arrow_filled.svg',
                width: 16,
                height: 32,
                color: const Color(0xFF133E87),
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'Back',
              style: TextStyle(
                fontSize: 14,
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w600,
                color: Color(0xFF133E87),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
