import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:mobile_app/feature/teacher/home/home_screen.dart';
import 'package:mobile_app/feature/teacher/monitoring/monitoring_screen.dart';
import 'package:mobile_app/feature/teacher/return_success/return_success_screen.dart';

class SubmitDetailScreen extends StatefulWidget {
  final String studentName;
  final String studentId;

  /// ไม่ใช้แสดงบนจอแล้ว ใช้ช่วยเดา subject_id จาก "[12]" หรือ "12" เท่านั้น
  final String subject;
  final String? submissionId; // ⬅️ เพิ่ม

  final String dateSubmit;
  final String fromScreen;

  /// ถ้ามี: ใช้เป็น subject_id ได้เลย
  final int? courseId;

  const SubmitDetailScreen({
    required this.studentName,
    required this.studentId,
    required this.subject,
    this.submissionId,
    required this.dateSubmit,
    this.fromScreen = 'home',
    this.courseId,
    super.key,
  });

  @override
  State<SubmitDetailScreen> createState() => _SubmitDetailScreenState();
}

class _SubmitDetailScreenState extends State<SubmitDetailScreen> {
  String? _subjectName;
  bool _loadingSubject = false;

  String? _submissionId;
  DateTime? _returnedAt;
  bool _loadingSubmission = false;
  bool _savingReturn = false;

  final TextEditingController _commentCtrl = TextEditingController();

  int? _extractSubjectIdFromString(String s) {
    final t = s.trim();
    final m = RegExp(r'^\[(\d+)\]').firstMatch(t);
    if (m != null) return int.tryParse(m.group(1)!);
    if (RegExp(r'^\d+$').hasMatch(t)) return int.tryParse(t);
    return null;
  }

  DateTime? _tryParseDate(String s) {
    try {
      return DateTime.parse(s);
    } catch (_) {
      return null;
    }
  }

  // ============================================================
  // -------------------- LOAD SUBJECT NAME ----------------------
  // ============================================================
  Future<void> _fetchSubjectNameById(int subjectId) async {
    try {
      setState(() => _loadingSubject = true);

      final row = await Supabase.instance.client
          .from('subjects')
          .select('subject_name')
          .eq('subject_id', subjectId)
          .maybeSingle();

      if (!mounted) return;

      setState(() {
        _subjectName = (row?['subject_name'] as String?)?.trim();
        _loadingSubject = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingSubject = false);
    }
  }

  // ============================================================
  // -------- Resolve submission target (ใช้เฉพาะตอน "ไม่มี submissionId") ----
  // ============================================================
  Future<void> _resolveSubmissionTarget({int? subjectId}) async {
    try {
      setState(() => _loadingSubmission = true);

      final sp = Supabase.instance.client;
      final when = _tryParseDate(widget.dateSubmit);

      Map<String, dynamic>? row;

      if (when != null) {
        final from = when
            .subtract(const Duration(minutes: 10))
            .toUtc()
            .toIso8601String();
        final to = when
            .add(const Duration(minutes: 10))
            .toUtc()
            .toIso8601String();

        final base = sp
            .from('submissions')
            .select('submission_id, returned_at, subject_id, created_at')
            .eq('student_id', widget.studentId)
            .gte('created_at', from)
            .lte('created_at', to);

        final rows = subjectId != null
            ? await base
                  .eq('subject_id', subjectId)
                  .order('created_at', ascending: false)
                  .limit(1)
            : await base.order('created_at', ascending: false).limit(1);

        if (rows is List && rows.isNotEmpty) {
          row = rows.first as Map<String, dynamic>;
        }
      }

      if (row == null) {
        final base = sp
            .from('submissions')
            .select('submission_id, returned_at, subject_id, created_at')
            .eq('student_id', widget.studentId);

        final rowLatest = subjectId != null
            ? await base
                  .eq('subject_id', subjectId)
                  .order('created_at', ascending: false)
                  .limit(1)
                  .maybeSingle()
            : await base
                  .order('created_at', ascending: false)
                  .limit(1)
                  .maybeSingle();

        row = rowLatest;
      }

      if (row != null) {
        final subjAny = row['subject_id'];
        final int? subjId = (subjAny is num)
            ? subjAny.toInt()
            : int.tryParse('${subjAny ?? ''}');

        if (subjId != null && (_subjectName == null || _subjectName!.isEmpty)) {
          await _fetchSubjectNameById(subjId);
        }
      }

      if (!mounted) return;

      setState(() {
        _submissionId = row?['submission_id'] as String?;
        final ra = row?['returned_at'];
        _returnedAt = (ra is String && ra.isNotEmpty)
            ? DateTime.tryParse(ra)
            : null;
        _loadingSubmission = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingSubmission = false);
    }
  }

  // ============================================================
  // ------------------------ Resolve subject --------------------
  // ============================================================
  Future<void> _resolveSubjectName() async {
    int? subjectId;

    if (widget.courseId != null) {
      subjectId = widget.courseId!;
      await _fetchSubjectNameById(subjectId);
    }

    if ((_subjectName == null || _subjectName!.isEmpty) && subjectId == null) {
      final parsed = _extractSubjectIdFromString(widget.subject);
      if (parsed != null) {
        subjectId = parsed;
        await _fetchSubjectNameById(parsed);
      }
    }

    await _resolveSubmissionTarget(subjectId: subjectId);
  }

  // ============================================================
  // ----------------------- RETURN ASSIGNMENT -------------------
  // ============================================================
  Future<void> _handleReturn() async {
    // ====== ป้องกันไม่ให้ return แบบสุ่ม ======
    if (_submissionId == null || _submissionId!.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('ไม่พบงานที่ต้องการคืน')));
      return;
    }

    // ====== ถ้าคืนแล้ว → ไปหน้า success ======
    if (_returnedAt != null) {
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => ReturnSuccessScreen()),
        (route) => false,
      );
      return;
    }

    try {
      setState(() => _savingReturn = true);

      final nowIso = DateTime.now().toUtc().toIso8601String();

      // ====== UPDATE returned_at เฉพาะงานนี้ ======
      final updateRes = await Supabase.instance.client
          .from('submissions')
          .update({'returned_at': nowIso})
          .eq('submission_id', _submissionId!)
          .filter('returned_at', 'is', null)
          .select()
          .maybeSingle();

      debugPrint("UPDATE SUBMISSION RESULT = $updateRes");

      if (updateRes == null) {
        // ไม่มีแถวถูกอัปเดต → อาจจะคืนแล้ว หรือ submissionId ผิด
        setState(() => _savingReturn = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ไม่สามารถอัปเดตการคืนงานได้')),
        );
        return;
      }

      // ====== อัปเดตสถานะใน state ======
      setState(() {
        _returnedAt = DateTime.parse(nowIso);
        _savingReturn = false;
      });

      // ============================================================
      // ============= SEND NOTIFICATION TO STUDENT =================
      // ============================================================
      try {
        // หา auth_user_id ของนักเรียนคนนี้
        final userRow = await Supabase.instance.client
            .from('users')
            .select('auth_user_id')
            .eq('student_id', widget.studentId)
            .maybeSingle();

        debugPrint("USER ROW = $userRow");

        final studentAuthId = userRow?['auth_user_id'];

        if (studentAuthId != null) {
          final teacherAuthId = Supabase.instance.client.auth.currentUser!.id;

          // INSERT notification → แสดงผลให้รู้ว่าบันทึกสำเร็จไหม
          final insertRes = await Supabase.instance.client
              .from('app_notifications')
              .insert({
                'sender_id': teacherAuthId,
                'receiver_id': studentAuthId,
                'title': 'งานถูกคืนแล้ว',
                'body': 'งานของคุณในวิชา ${_subjectName ?? ""} ถูกคืนแล้ว',
                'comment': _commentCtrl.text.trim(),
                'type': 'assignment_returned',
                'submission_id': _submissionId, // ⬅️ เพิ่มให้ link ชัดเจน
              })
              .select()
              .maybeSingle();

          debugPrint("INSERT NOTIFICATION RESULT = $insertRes");

          if (insertRes == null) {
            debugPrint("⚠️ INSERT FAILED (RLS หรือ column ผิด)");
          }
        } else {
          debugPrint(
            "⚠️ No student auth_user_id found → ไม่สามารถส่งแจ้งเตือน",
          );
        }
      } catch (e) {
        debugPrint("SEND NOTIFICATION ERROR = $e");
      }

      // ====== ไปหน้า success ======
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => ReturnSuccessScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _savingReturn = false);

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('เกิดข้อผิดพลาดในการคืนงาน: $e')));
    }
  }

  // ============================================================
  // ----------------------------- INIT --------------------------
  // ============================================================
  Future<void> _loadInitialReturnState() async {
    try {
      final row = await Supabase.instance.client
          .from('submissions')
          .select('returned_at, subject_id')
          .eq('submission_id', _submissionId!)
          .maybeSingle();

      if (row != null) {
        final ra = row['returned_at'];
        final subj = row['subject_id'];

        setState(() {
          _returnedAt = (ra is String) ? DateTime.tryParse(ra) : null;
        });

        if (subj != null) {
          await _fetchSubjectNameById(subj);
        }
      }
    } catch (e) {
      debugPrint("Load initial submission return failed: $e");
    }
  }

  @override
  void initState() {
    super.initState();
    _subjectName = null;

    // ✨ FIX สำคัญมาก
    if (widget.submissionId != null && widget.submissionId!.isNotEmpty) {
      _submissionId = widget.submissionId!;
      _loadInitialReturnState(); // โหลด returned_at เฉพาะ submissionId
      return;
    }

    // ถ้าไม่มี submissionId → ต้องเดาแบบเดิม
    _resolveSubjectName();
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  // UI ทั้งหมดด้านล่าง **ไม่แตะเลย**
  // ------------------------------------------------------------
  // ---------------------------- UI ----------------------------
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final isReturned = _returnedAt != null;
    final isBusy = _savingReturn || _loadingSubmission;

    return Scaffold(
      backgroundColor: const Color(0xFFFFFEF9),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 25),
          child: SingleChildScrollView(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ---------------- UI เดิมทั้งหมด ----------------
                Align(
                  alignment: Alignment.topLeft,
                  child: IconButton(
                    onPressed: () {
                      if (widget.fromScreen == 'notification') {
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const TeacherHomeScreen(),
                          ),
                          (route) => false,
                        );
                      } else if (widget.fromScreen == 'monitoring') {
                        Navigator.pop(context);
                      } else {
                        Navigator.pop(context);
                      }
                    },
                    icon: SvgPicture.asset(
                      'assets/icons/arrow_circle.svg',
                      width: 45,
                      height: 45,
                      color: const Color(0xFF133E87),
                    ),
                  ),
                ),

                Center(
                  child: Column(
                    children: [
                      Text(
                        'Submission details',
                        style: GoogleFonts.inter(
                          fontSize: 30,
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF133E87),
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 25),

                buildLabel('Name-Surname'),
                buildInfoBox(widget.studentName),

                const SizedBox(height: 10),
                buildLabel('Student ID'),
                buildInfoBox(widget.studentId),

                const SizedBox(height: 10),
                buildLabel('Subject'),
                buildInfoBox(
                  _loadingSubject ? 'Loading…' : (_subjectName ?? '-'),
                ),

                // COMMENT BOX (เพิ่มแล้ว)
                const SizedBox(height: 10),
                buildLabel('Comment (optional)'),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBDCEB),
                      borderRadius: BorderRadius.circular(25),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 17,
                      vertical: 8,
                    ),
                    child: TextField(
                      controller: _commentCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        hintText: 'กรอกคอมเมนต์ถึงนักศึกษา...',
                      ),
                      style: GoogleFonts.notoSansThai(
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                        color: Color(0xFF133E87),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Center(
                  child: Text(
                    'Submitted ${widget.dateSubmit}',
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF133E87),
                    ),
                  ),
                ),

                if (isReturned) ...[
                  const SizedBox(height: 6),
                  Center(
                    child: Text(
                      'Returned at ${_returnedAt!.toLocal()}',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF133E87),
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 50),

                Center(
                  child: SizedBox(
                    width: 260,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: (isReturned || isBusy) ? null : _handleReturn,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF133E87),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      child: Text(
                        isReturned
                            ? 'Already returned'
                            : (isBusy ? 'Saving...' : 'Return an assignment'),
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          fontStyle: FontStyle.italic,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 20, bottom: 2),
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: const Color(0xFF133E87),
        ),
      ),
    );
  }

  Widget buildInfoBox(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFCBDCEB),
          borderRadius: BorderRadius.circular(25),
        ),
        child: Text(
          text,
          style: GoogleFonts.notoSansThai(
            fontSize: 16,
            fontWeight: FontWeight.w400,
            color: const Color(0xFF133E87),
          ),
        ),
      ),
    );
  }
}
