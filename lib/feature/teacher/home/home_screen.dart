import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mobile_app/feature/auth/view/login_screen.dart';
import 'package:mobile_app/feature/teacher/monitoring/monitoring_screen.dart';
import 'package:mobile_app/feature/teacher/profile/profile_screen.dart';
import 'package:mobile_app/feature/teacher/setting/setting_screen.dart';
import 'package:mobile_app/feature/teacher/document_history/document_history_screen.dart';
import 'package:mobile_app/feature/teacher/submit_detail/submit_detail_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:mobile_app/data/repo/notification_repo.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show Supabase, RealtimeChannel;

class TeacherHomeScreen extends StatefulWidget {
  final String? teacherId; // <-- ไม่ required
  const TeacherHomeScreen({super.key, this.teacherId});

  @override
  State<TeacherHomeScreen> createState() => _TeacherHomeScreenState();
}

class _TeacherHomeScreenState extends State<TeacherHomeScreen> {
  final _repo = NotificationRepo();
  RealtimeChannel? _notiChan;

  String? currentTeacherId;
  String currentTeacherName = '-';
  bool loading = true;

  bool showNotification = false;
  List<NotificationData> notifications = [];
  Set<String> readNotificationIds = {};
  Set<String> newlyAddedNotificationIds = {};

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    _notiChan?.unsubscribe();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    final role = prefs.getString('role');

    // ดึง teacherId จากพารามิเตอร์ที่ส่งมา ถ้าไม่ส่งมา ใช้ใน prefs
    currentTeacherId = widget.teacherId ?? prefs.getString('teacher_id');

    if (role != 'teacher' ||
        currentTeacherId == null ||
        currentTeacherId!.isEmpty) {
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
      return;
    }

    await _loadTeacherName(currentTeacherId!);

    final readIds = prefs.getStringList('read_notifications') ?? [];
    readNotificationIds = readIds.toSet();

    await _loadNotifications();

    _notiChan = _repo.subscribeTeacher(
      teacherId: currentTeacherId!,
      onChange: () async {
        await _loadNotifications();
        if (mounted && notifications.isNotEmpty && !showNotification) {
          setState(() => newlyAddedNotificationIds.add(notifications.first.id));
        }
      },
    );

    if (!mounted) return;
    setState(() => loading = false);
    
  }

  Future<void> _loadTeacherName(String teacherId) async {
    try {
      final row = await Supabase.instance.client
          .from('users')
          .select('name_eng')
          .eq('teacher_id', teacherId)
          .maybeSingle();

      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString('name_eng');

      setState(() {
        currentTeacherName =
            (row?['name_eng'] as String?)?.trim().isNotEmpty == true
            ? (row!['name_eng'] as String)
            : (cached ?? '-');
        if (currentTeacherName.trim().isEmpty) currentTeacherName = '-';
      });
    } catch (e) {
      debugPrint('load teacher name error: $e');
    }
  }

  Future<void> _loadNotifications() async {
    if (currentTeacherId == null) return;
    final rows = await _repo.fetchForTeacher(teacherId: currentTeacherId!);

    final mapped = rows.map((r) {
      final dt = r['created_at'] as DateTime;
      final type = (r['type'] as String?) ?? 'info';
      return NotificationData(
        id: r['id'] as String,
        icon: _iconForType(type),
        title: (r['title'] as String?) ?? '-',
        subtitle: DateFormat('EEE, d MMM yyyy , HH:mm').format(dt),
        teacherName: currentTeacherName,
        studentName: '',
        studentId: '',
        timestamp: dt,
        type: type,
        payload: r['payload'] as Map<String, dynamic>?,
      );
    }).toList()..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    if (!mounted) return;
    setState(() => notifications = mapped);
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'submission':
        return Icons.assignment_turned_in;
      case 'sensor':
        return Icons.inventory_2;
      case 'system':
        return Icons.campaign;
      default:
        return Icons.notifications_none;
    }
  }

  Future<void> markAsRead(String id) async {
    final prefs = await SharedPreferences.getInstance();
    readNotificationIds.add(id);
    await prefs.setStringList(
      'read_notifications',
      readNotificationIds.toList(),
    );
    setState(() {});
    await _repo.markRead(id);
  }

  void toggleNotification() {
    setState(() {
      showNotification = !showNotification;
      if (showNotification) newlyAddedNotificationIds.clear();
    });
  }

  Future<void> _openFromNotification(NotificationData n) async {
    await _repo.markRead(n.id);
    if (mounted) setState(() => readNotificationIds.add(n.id));

    final event = (n.payload?['event'] as String?) ?? '';

    switch (event) {
      case 'submission':
      case 'returned':
        {
          final submissionId = n.payload?['submission_id'] as String?;
          if (submissionId == null) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('ไม่พบ submission_id')),
            );
            return;
          }

          final rows = await Supabase.instance.client
              .from('submissions')
              .select('student_id, course_id, created_at')
              .eq('submission_id', submissionId)
              .limit(1);

          if (rows.isEmpty) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('ไม่พบข้อมูลการส่งงานในระบบ')),
            );
            return;
          }

          final r = rows.first;
          final submitAt = DateTime.parse(r['created_at']).toLocal();

          if (!mounted) return;
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SubmitDetailScreen(
                studentName:
                    r['student_id'], // ถ้าต้องชื่อจริงค่อย join ตาราง students
                studentId: r['student_id'],
                subject: r['course_id'].toString(),
                dateSubmit: DateFormat('dd MMM yyyy, HH:mm').format(submitAt),
                fromScreen: 'notification',
              ),
            ),
          );
          break;
        }

      case 'sensor':
      case 'left_open':
        {
          final slotId = n.payload?['slot_id'] as String?;
          if (slotId == null) {
            if (!mounted) return;
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('ไม่พบ slot_id')));
            return;
          }

          final logs = await Supabase.instance.client
              .from('activation_logs')
              .select('created_at')
              .eq('slot_id', slotId)
              .order('created_at', ascending: true);

          final mapped = (logs as List)
              .map(
                (e) => {
                  'timestamp': DateTime.parse(
                    e['created_at'],
                  ).toLocal().toIso8601String(),
                },
              )
              .toList();

          if (!mounted) return;
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DocumentHistoryScreen(
                fromScreen: 'notification',
                submissionData: mapped,
              ),
            ),
          );
          break;
        }

      default:
        {
          if (!mounted) return;
          showDialog(
            context: context,
            builder: (_) => AlertDialog(
              title: Text(n.title),
              content: Text(n.subtitle),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        body: SafeArea(child: Center(child: CircularProgressIndicator())),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFFFFF9),
      body: SafeArea(
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 30, left: 25, right: 25),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Text(
                      'DropPoint.',
                      style: GoogleFonts.inter(
                        fontSize: 20,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF133E87),
                      ),
                    ),
                  ),
                  const SizedBox(height: 25),
                  Text(
                    'Hello,\n$currentTeacherName',
                    style: GoogleFonts.inter(
                      fontSize: 34,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF608BC1),
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 35),
                  buildButton(context, 'Profile', const ProfileScreen()),
                  const SizedBox(height: 20),
                  buildButton(
                    context,
                    'Monitoring',
                    MonitoringScreen(
                      teacherId: currentTeacherId!,
                    ), // ใช้ค่าที่โหลดแล้วจาก prefs/_bootstrap
                    fontSize: 30,
                  ),
                  const SizedBox(height: 20),
                  buildButton(context, 'Setting', SettingScreen()),
                  const SizedBox(height: 40),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: SizedBox(
                      width: double.infinity,
                      height: 45,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const LoginScreen(),
                            ),
                            (Route<dynamic> route) => false,
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF133E87),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(26),
                          ),
                        ),
                        child: Text(
                          'Log out',
                          style: GoogleFonts.inter(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ไอคอนวางทับ + กระดิ่ง (UI เดิม)
            Positioned(
              top: 230,
              right: 55,
              child: SvgPicture.asset(
                'assets/icons/user_icon.svg',
                width: 60,
                height: 60,
                color: const Color(0xFF323232),
              ),
            ),
            Positioned(
              top: 370,
              right: 53,
              child: SvgPicture.asset(
                'assets/icons/outline_monitoring.svg',
                width: 65,
                height: 65,
                color: const Color(0xFF323232),
              ),
            ),
            Positioned(
              top: 510,
              right: 54,
              child: SvgPicture.asset(
                'assets/icons/setting.svg',
                width: 60,
                height: 60,
                color: const Color(0xFF323232),
              ),
            ),

            Positioned(
              top: 90,
              right: 30,
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: toggleNotification,
                  child: SvgPicture.asset(
                    showNotification
                        ? 'assets/icons/notification_bell_solid.svg'
                        : newlyAddedNotificationIds.isNotEmpty
                        ? 'assets/icons/notification_bell_new.svg'
                        : 'assets/icons/notification_bell.svg',
                    width: 35,
                    height: 35,
                    color: showNotification
                        ? const Color(0xFF133E87)
                        : newlyAddedNotificationIds.isNotEmpty
                        ? const Color(0xFF871313)
                        : const Color(0xFF133E87),
                  ),
                ),
              ),
            ),

            if (showNotification)
              Positioned(
                top: 130,
                right: 20,
                child: Material(
                  elevation: 10,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    width: 300,
                    height: 450,
                    decoration: BoxDecoration(
                      color: const Color(0xFF133E87),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Text(
                                'Notification',
                                style: GoogleFonts.inter(
                                  fontSize: 18,
                                  fontStyle: FontStyle.italic,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1, color: Colors.white24),
                        Expanded(
                          child: ScrollbarTheme(
                            data: ScrollbarThemeData(
                              thumbColor: MaterialStateProperty.all(
                                const Color(0xFFFFFFFF).withOpacity(0.5),
                              ),
                              thickness: MaterialStateProperty.all(4),
                              radius: const Radius.circular(5),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.only(right: 1),
                              child: Scrollbar(
                                thumbVisibility: true,
                                child: SingleChildScrollView(
                                  child: Column(
                                    children: notifications.map((noti) {
                                      return HoverableNotificationItem(
                                        data: noti,
                                        isRead: readNotificationIds.contains(
                                          noti.id,
                                        ),
                                        onRead: () => markAsRead(noti.id),
                                        onOpen: () =>
                                            _openFromNotification(noti),
                                      );
                                    }).toList(),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ปุ่มเมนู (UI เดิม)
  Widget buildButton(
    BuildContext context,
    String text,
    Widget screen, {
    double fontSize = 32,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: SizedBox(
        width: double.infinity,
        height: 120,
        child: ElevatedButton(
          onPressed: () {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => screen),
              (Route<dynamic> route) => false,
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFcbdceb),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  text,
                  style: GoogleFonts.inter(
                    fontSize: fontSize,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF133E87),
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ===== Models / Widgets (เดิม) =====
class NotificationData {
  final String id;
  final IconData icon;
  final String title;
  final String subtitle;
  final String teacherName;
  final String studentName;
  final String studentId;
  final DateTime timestamp;
  final String type;
  final Map<String, dynamic>? payload;

  NotificationData({
    required this.id,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.teacherName,
    required this.studentName,
    required this.studentId,
    required this.timestamp,
    required this.type,
    this.payload,
  });
}

class HoverableNotificationItem extends StatefulWidget {
  final NotificationData data;
  final bool isRead;
  final VoidCallback onRead;
  final VoidCallback onOpen;

  const HoverableNotificationItem({
    required this.data,
    required this.isRead,
    required this.onRead,
    required this.onOpen,
    super.key,
  });

  @override
  State<HoverableNotificationItem> createState() =>
      _HoverableNotificationItemState();
}

class _HoverableNotificationItemState extends State<HoverableNotificationItem> {
  bool isHovered = false;

  void _handleTap() {
    if (!widget.isRead) widget.onRead();
    widget.onOpen();
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => isHovered = true),
      onExit: (_) => setState(() => isHovered = false),
      child: GestureDetector(
        onTap: _handleTap,
        child: Container(
          color: isHovered ? Colors.white.withOpacity(0.1) : Colors.transparent,
          height: 70,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              if (!widget.isRead)
                Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.only(right: 10),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.greenAccent,
                  ),
                )
              else
                const SizedBox(width: 16),
              Icon(widget.data.icon, size: 25, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.data.title,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.data.subtitle,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
