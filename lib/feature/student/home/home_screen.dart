import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mobile_app/feature/auth/view/login_screen.dart';
import 'package:mobile_app/feature/student/profile/profile_screen.dart';
import 'package:mobile_app/feature/student/turn_in/turn_in_screen.dart';
import 'package:mobile_app/feature/student/history/completedHistoryScreen.dart';
import 'package:mobile_app/feature/student/notification/notification_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_links/app_links.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mobile_app/feature/student/qrcode_from/FormPage_screen.dart';
import 'package:realtime_client/realtime_client.dart';

RealtimeChannel? _notiChan;
String? _authUserId; // auth.uid() ของนักศึกษา

class StudentHomeScreen extends StatefulWidget {
  final String name;
  final String date;

  const StudentHomeScreen({
    this.name = 'Buranon',
    this.date = 'Feb 1',
    super.key,
  });

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen> {
  bool showNotification = false;
  final AppLinks _appLinks = AppLinks();
  List<NotificationData> notifications = [];
  Set<String> readNotificationIds = {};

  Set<String> newlyAddedNotificationIds = {}; // 👈 เพิ่มอันนี้

  // เพิ่มสำหรับดึงจาก DB
  String? _studentId;
  String _displayName = '-';
  bool _loading = true;

  String _fmtShort(DateTime dt) =>
      '${dt.year % 100}/${dt.month.toString().padLeft(2, '0')}/${dt.day.toString().padLeft(2, '0')} '
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  String _firstGivenName(String? raw) {
    if (raw == null) return '';
    var s = raw.trim();
    if (s.isEmpty) return '';
    if (s.contains(',')) {
      final parts = s.split(',');
      if (parts.length >= 2) s = parts[1].trim();
    }
    s = s.replaceAll(RegExp(r'\s+'), ' ');
    const honorifics = {
      'mr',
      'mrs',
      'ms',
      'miss',
      'dr',
      'prof',
      'sir',
      'madam',
    };
    for (final token in s.split(' ')) {
      final t = token.trim();
      if (t.isEmpty) continue;
      final low = t.toLowerCase().replaceAll('.', '');
      if (!honorifics.contains(low)) return t;
    }
    return s.split(' ').first;
  }

  @override
  void dispose() {
    _notiChan?.unsubscribe();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _bootstrap();
    _loadNotifications(); // 👈 เรียกตัวใหม่แทน loadNotificationStatus()

    _appLinks.uriLinkStream.listen((Uri? uri) {
      if (!mounted) return;
      if (uri != null && uri.scheme == 'myapp') {
        final id = uri.queryParameters['id'];
        if (id != null) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => FormPage(id: id)),
          );
        }
      }
    });
  }

  Future<void> _bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    final role = prefs.getString('role');
    _studentId = prefs.getString('student_id');

    if (role != 'student' || _studentId == null || _studentId!.isEmpty) {
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
      return;
    }

    try {
      final row = await Supabase.instance.client
          .from('users')
          .select('name_eng, name_thai')
          .eq('student_id', _studentId!)
          .maybeSingle();

      final fullName =
          (row?['name_eng'] as String?) ??
          (row?['name_thai'] as String?) ??
          widget.name;

      _displayName = _firstGivenName(fullName);
    } catch (e) {
      debugPrint('student home load name error: $e');
      _displayName = _firstGivenName(widget.name);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ---- โหลดรายการแจ้งเตือนล่าสุด + subscribe realtime ----
  Future<void> _loadNotifications() async {
    final sp = Supabase.instance.client;

    List<dynamic> rows = [];
    try {
      rows = await sp
          .from('notification')
          .select("""
          notification_id,
          created_at,
          status,
          target_role,
          payload,
          message:message_id ( name, body )   -- ถ้าอยากได้ type ด้วยก็เพิ่ม , type ตรงนี้ได้
        """)
          .eq('status', true)
          .or('target_role.eq.student,target_role.eq.all')
          .order('created_at', ascending: false)
          .limit(50);

      debugPrint('student notifications rows = ${rows.length}');
    } catch (e) {
      debugPrint('error loading student notifications: $e');
    }

    final mapped = <NotificationData>[];

    for (final r in rows) {
      final msg = r['message'] as Map<String, dynamic>?;
      final msgName = msg?['name'] as String? ?? 'Notification';
      final msgBody = msg?['body'] as String? ?? '';

      final createdAtStr = r['created_at'] as String?;
      final createdAt =
          DateTime.tryParse(createdAtStr ?? '')?.toLocal() ?? DateTime.now();

      mapped.add(
        NotificationData(
          id: r['notification_id'] as String,
          icon: Icons.campaign,
          title: msgName,
          subtitle: msgBody.isNotEmpty ? msgBody : _fmtShort(createdAt),
          timestamp: createdAt,
          payload: r['payload'] as Map<String, dynamic>?,
        ),
      );
    }

    mapped.sort((a, b) => b.timestamp.compareTo(a.timestamp));

    final prefs = await SharedPreferences.getInstance();
    final readIds = prefs.getStringList('read_notifications') ?? [];

    if (!mounted) return;
    setState(() {
      notifications = mapped;
      readNotificationIds = readIds.toSet();
    });

    _subscribeRealtimeNotificationBroadcast();
  }

  void _subscribeRealtimeNotificationBroadcast() {
    final sp = Supabase.instance.client;

    _notiChan?.unsubscribe();
    _notiChan = sp.channel('student_noti_broadcast')
      ..onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'notification',
        callback: (payload) async {
          try {
            final targetRole = payload.newRecord['target_role'] as String?;
            if (targetRole != 'student' && targetRole != 'all') return;

            final newId = payload.newRecord['notification_id'] as String?;
            if (newId == null) return;

            final row = await sp
                .from('notification')
                .select("""
                notification_id,
                created_at,
                status,
                target_role,
                payload,
                message:message_id ( name, body )
              """)
                .eq('notification_id', newId)
                .maybeSingle();

            if (row == null) return;

            final msg = row['message'] as Map<String, dynamic>?;
            final msgName = msg?['name'] as String? ?? 'Notification';
            final msgBody = msg?['body'] as String? ?? '';

            final createdAtStr = row['created_at'] as String?;
            final createdAt =
                DateTime.tryParse(createdAtStr ?? '')?.toLocal() ??
                DateTime.now();

            final item = NotificationData(
              id: row['notification_id'] as String,
              icon: Icons.campaign,
              title: msgName,
              subtitle: msgBody.isNotEmpty ? msgBody : _fmtShort(createdAt),
              timestamp: createdAt,
              payload: row['payload'] as Map<String, dynamic>?,
            );

            if (!mounted) return;
            setState(() {
              notifications = [item, ...notifications];
              // ❌ ไม่เปิด popup เองแล้ว
              // ✅ แค่บอกว่ามี noti ใหม่ → ให้กระดิ่งแดง
              newlyAddedNotificationIds.add(item.id);
            });

            // ถ้าไม่อยากให้ snackbar เด้งก็ลบออกได้
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(msgName)));
          } catch (e) {
            debugPrint('realtime student noti error: $e');
          }
        },
      )
      ..subscribe();
  }

  // เปิดหน้ารายละเอียดจาก payload (ใช้กับ snackbar / tap card แบบ Assignment Returned)
  void _openNotificationDetailFromPayload(Map<String, dynamic>? payload) {
    final subjectName =
        (payload?['subject_name'] as String?) ?? 'Computer Engineering';
    final teacherName = (payload?['teacher_name'] as String?) ?? '';
    final submittedAt =
        DateTime.tryParse((payload?['returned_at'] as String?) ?? '') ??
        DateTime.now();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NotificationScreen(
          subject: subjectName,
          teacherName: teacherName,
          submitted: submittedAt,
        ),
      ),
    );
  }

  Future<String> _getMessageId() async {
    final sp = Supabase.instance.client;

    // 1) เผื่อมีอยู่แล้ว – เช็คก่อน
    final existing = await sp
        .from('message')
        .select('message_id')
        .eq('name', 'Assignment Returned')
        .maybeSingle();
    if (existing != null) return existing['message_id'] as String;

    // 2) upsert กันซ้ำ (DO NOTHING เมื่อชื่อซ้ำ) แล้วขอคืน message_id
    final upserted = await sp
        .from('message')
        .upsert(
          {
            'name': 'Assignment Returned',
            'body': 'Your assignment has been returned.',
            'type': 'success',
          },
          onConflict: 'name',
          ignoreDuplicates: true, // ← สำคัญ: ซ้ำแล้วไม่ error
        )
        .select('message_id')
        .maybeSingle();

    if (upserted != null) return upserted['message_id'] as String;

    // 3) ถ้า upsert ทำ DO NOTHING จนไม่คืนแถว ให้ดึงอีกครั้ง
    final row = await sp
        .from('message')
        .select('message_id')
        .eq('name', 'Assignment Returned')
        .single();
    return row['message_id'] as String;
  }

  // mark-as-read: อัปเดต DB + เก็บใน prefs (ไม่เปลี่ยน UI)
  Future<void> markAsRead(String id) async {
    final prefs = await SharedPreferences.getInstance();
    readNotificationIds.add(id);
    await prefs.setStringList(
      'read_notifications',
      readNotificationIds.toList(),
    );
    if (mounted) setState(() {});
  }

  void toggleNotification() {
    setState(() {
      showNotification = !showNotification;
      if (showNotification) {
        // เปิด popup → ล้างสถานะกระดิ่งแดง
        newlyAddedNotificationIds.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: SafeArea(child: Center(child: CircularProgressIndicator())),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFFFFF9),
      body: SafeArea(
        child: Stack(
          children: [
            // -------- UI เดิมทั้งหมด (ไม่แตะ) --------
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
                    'Hello,\n$_displayName',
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
                  buildButton(context, 'Turn in', const TurnInScreen()),
                  const SizedBox(height: 20),
                  buildButton(
                    context,
                    'Completed\nAssignment',
                    const CompletedHistoryScreen(),
                    fontSize: 25,
                  ),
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

            // ไอคอนตกแต่งและกระดิ่ง (เดิม)
            Positioned(
              top: 230,
              right: 70,
              child: SvgPicture.asset(
                'assets/icons/user_icon.svg',
                width: 60,
                height: 60,
                color: const Color(0xFF323232),
              ),
            ),
            Positioned(
              top: 370,
              right: 67,
              child: SvgPicture.asset(
                'assets/icons/qrcode_scan.svg',
                width: 65,
                height: 65,
                color: const Color(0xFF323232),
              ),
            ),
            Positioned(
              top: 510,
              right: 67,
              child: SvgPicture.asset(
                'assets/icons/task_done.svg',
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
                        ? 'assets/icons/notification_bell_new.svg' // 👈 bell แบบมีจุด/แดง
                        : 'assets/icons/notification_bell.svg',
                    width: 35,
                    height: 35,
                    color: showNotification
                        ? const Color(0xFF133E87)
                        : newlyAddedNotificationIds.isNotEmpty
                        ? const Color(0xFF871313) // สีแดงตอนมี noti ใหม่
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
                                    children: notifications.map((n) {
                                      return HoverableNotificationItem(
                                        data: n,
                                        isRead: readNotificationIds.contains(
                                          n.id,
                                        ),
                                        onRead: () => markAsRead(n.id),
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

// ----- Notification models/widgets (เพิ่ม payload, ไม่ยุ่งเลย์เอาต์) -----
// ----- Notification models/widgets (เพิ่ม payload, ไม่ยุ่งเลย์เอาต์) -----
class NotificationData {
  final String id;
  final IconData icon;
  final String title;
  final String subtitle;
  final DateTime timestamp; // ใช้ sort ใหม่/เก่า
  final Map<String, dynamic>? payload; // ใช้ตอนเปิดรายละเอียด

  NotificationData({
    required this.id,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.timestamp,
    this.payload,
  });
}

class HoverableNotificationItem extends StatefulWidget {
  final NotificationData data;
  final bool isRead;
  final Future<void> Function() onRead; // << ให้รองรับ async

  const HoverableNotificationItem({
    required this.data,
    required this.isRead,
    required this.onRead,
    super.key,
  });

  @override
  State<HoverableNotificationItem> createState() =>
      _HoverableNotificationItemState();
}

class _HoverableNotificationItemState extends State<HoverableNotificationItem> {
  bool isHovered = false;

  Future<void> _handleTap() async {
    if (!widget.isRead) await widget.onRead();

    final payload = widget.data.payload ?? {};
    final subjectName = payload['subject_name'] as String?;
    final returnedAtStr = payload['returned_at'] as String?;
    final returnedAt = DateTime.tryParse(returnedAtStr ?? '');

    if (subjectName != null && returnedAt != null) {
      // ✅ Assignment Returned → ไปหน้า NotificationScreen เดิม
      final teacherName = (payload['teacher_name'] as String?) ?? '';
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => NotificationScreen(
            subject: subjectName,
            teacherName: teacherName,
            submitted: returnedAt,
          ),
        ),
      );
    } else {
      // ✅ System/Admin Notification → แสดง dialog ธรรมดา
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: Text(widget.data.title),
          content: Text(widget.data.subtitle),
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
