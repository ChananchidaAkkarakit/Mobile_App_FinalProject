import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mobile_app/feature/student/history/CompletedDetailScreen.dart';
import 'package:mobile_app/feature/student/home/home_screen.dart';

class CompletedHistoryScreen extends StatefulWidget {
  const CompletedHistoryScreen({super.key});

  @override
  State<CompletedHistoryScreen> createState() => _CompletedHistoryScreenState();
}

class _CompletedHistoryScreenState extends State<CompletedHistoryScreen> {
  bool _loading = true;
  List<_HistoryItem> _history = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final studentId = prefs.getString('student_id');
      if (studentId == null || studentId.isEmpty) {
        setState(() { _loading = false; _history = []; });
        return;
      }

      final sp = Supabase.instance.client;

      final rows = await sp
          .from('submissions')
          .select('subject_id, teacher_id, created_at, status')
          .eq('student_id', studentId)
          .order('created_at', ascending: false);

      final Set<int> subjectIds = {};
      final Set<dynamic> teacherIds = {};
      for (final r in rows) {
        if (r['subject_id'] is int) subjectIds.add(r['subject_id'] as int);
        if (r['teacher_id'] != null) teacherIds.add(r['teacher_id']);
      }

      final Map<int, String> subjectMap = {};
      if (subjectIds.isNotEmpty) {
        final subs = await sp
            .from('subjects')
            .select('subject_id, subject_name')
            .inFilter('subject_id', subjectIds.toList());
        for (final s in subs) {
          subjectMap[s['subject_id'] as int] =
              ((s['subject_name'] as String?) ?? '').trim();
        }
      }

      final Map<dynamic, String> teacherMap = {};
      if (teacherIds.isNotEmpty) {
        final teachers = await sp
            .from('users')
            .select('teacher_id, name_eng, name_thai')
            .inFilter('teacher_id', teacherIds.toList());
        for (final t in teachers) {
          final th = (t['name_thai'] as String?)?.trim() ?? '';
          final en = (t['name_eng'] as String?)?.trim() ?? '';
          teacherMap[t['teacher_id']] = th.isNotEmpty ? th : en;
        }
      }

      final List<_HistoryItem> list = [];
      for (final r in rows) {
        final sid = r['subject_id'];
        final tid = r['teacher_id'];
        final createdAtStr = r['created_at'] as String?;
        final dt = createdAtStr != null
            ? DateTime.tryParse(createdAtStr)?.toLocal()
            : null;

        list.add(
          _HistoryItem(
            subject: (sid is int && (subjectMap[sid]?.isNotEmpty ?? false))
                ? subjectMap[sid]!
                : 'Unknown subject',
            teacher: (tid != null && (teacherMap[tid]?.isNotEmpty ?? false))
                ? teacherMap[tid]!
                : 'Unknown teacher',
            submittedAt: dt ?? DateTime.now(),
            status: (r['status'] as String?)?.trim() ?? 'submitted',
          ),
        );
      }

      if (!mounted) return;
      setState(() { _history = list; _loading = false; });
    } catch (_) {
      if (!mounted) return;
      setState(() { _loading = false; _history = []; });
    }
  }

  // === UI helpers (เรียบ ๆ) ===
  String _formatDateTime(DateTime dateTime) {
    const weekdays = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
    const months   = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    final day = weekdays[dateTime.weekday - 1];
    final month = months[dateTime.month - 1];
    return '$day, ${dateTime.day.toString().padLeft(2, '0')} $month ${dateTime.year}  ·  '
        '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  Color _statusColor(String s) {
    switch (s.toLowerCase()) {
      case 'graded':
      case 'approved':
        return const Color(0xFF2E7D32);
      case 'returned':
      case 'rejected':
        return const Color(0xFFC62828);
      case 'review':
      case 'checking':
        return const Color(0xFF8D6E63);
      default:
        return const Color(0xFF133E87);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // ✅ พื้นหลังขาว
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Title แบบเรียบ
              Text(
                'Completed History',
                textAlign: TextAlign.left,
                style: GoogleFonts.inter(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFF133E87),
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'รายการส่งงานของคุณ',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: const Color(0xFF6C8AAF),
                ),
              ),
              const SizedBox(height: 16),

              // กล่องรายการ (ขาวเรียบ + ขอบบาง)
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: const Color(0xFFCBDCEB), width: 1.6),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  child: _loading
                      ? const Center(child: CircularProgressIndicator(color: Color(0xFF133E87)))
                      : (_history.isEmpty
                          ? Center(
                              child: Text(
                                'ไม่มีประวัติการส่งงาน',
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  color: const Color(0xFF133E87),
                                ),
                              ),
                            )
                          : ListView.separated(
                              itemCount: _history.length,
                              physics: const AlwaysScrollableScrollPhysics(),
                              separatorBuilder: (_, __) => const Divider(
                                height: 1,
                                color: Color(0xFFEEF3F8),
                              ),
                              itemBuilder: (context, i) {
                                final h = _history[i];
                                final statusColor = _statusColor(h.status);
                                return InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => CompletedDetailScreen(
                                          subject: h.subject,
                                          teacherName: h.teacher,
                                          submittedAt: h.submittedAt,
                                        ),
                                      ),
                                    );
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        // จุดกลมเล็ก (accent)
                                        Container(
                                          width: 8,
                                          height: 8,
                                          margin: const EdgeInsets.only(top: 6),
                                          decoration: const BoxDecoration(
                                            color: Color(0xFF133E87),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        // เนื้อหา
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                h.subject,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.inter(
                                                  fontSize: 15.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: const Color(0xFF133E87),
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                'Teacher: ${h.teacher}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.inter(
                                                  fontSize: 13.5,
                                                  color: const Color(0xFF3D6A9A),
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                _formatDateTime(h.submittedAt),
                                                style: GoogleFonts.inter(
                                                  fontSize: 12.5,
                                                  color: const Color(0xFF6C8AAF),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        // สถานะ (ตัวหนังสือสีอย่างเดียว เรียบ ๆ)
                                        Text(
                                          h.status,
                                          style: GoogleFonts.inter(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                            color: statusColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            )),
                ),
              ),

              // ปุ่มย้อนกลับ (เรียบ)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: SizedBox(
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const StudentHomeScreen(),
                        ),
                        (route) => false,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFCBDCEB),
                      foregroundColor: const Color(0xFF133E87),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      alignment: Alignment.centerLeft,
                    ),
                    child: Row(
                      children: [
                        Transform.rotate(
                          angle: 3.1416,
                          child: SvgPicture.asset(
                            'assets/icons/arrow_filled.svg',
                            width: 16,
                            height: 32,
                            colorFilter: const ColorFilter.mode(
                              Color(0xFF133E87),
                              BlendMode.srcIn,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Return to Home Page',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF133E87),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryItem {
  final String subject;
  final String teacher;
  final DateTime submittedAt;
  final String status;

  _HistoryItem({
    required this.subject,
    required this.teacher,
    required this.submittedAt,
    required this.status,
  });
}
