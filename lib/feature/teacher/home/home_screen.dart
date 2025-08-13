import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mobile_app/feature/auth/view/login_screen.dart';
import 'package:mobile_app/feature/teacher/monitoring/monitoring_screen.dart';
import 'package:mobile_app/feature/teacher/profile/profile_screen.dart';
import 'package:mobile_app/feature/teacher/setting/setting_screen.dart';
import 'package:mobile_app/feature/teacher/document_history/document_history_screen.dart';
import 'package:mobile_app/feature/student/notification/notification_screen.dart';
import 'package:mobile_app/feature/teacher/submit_detail/submit_detail_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile_app/data/sensor_data.dart';
import 'package:mobile_app/data/form_data.dart';
import 'package:intl/intl.dart';

class TeacherHomeScreen extends StatefulWidget {
  final String teacherName;
  final String dateSubmit;
  final String dateSent;

  const TeacherHomeScreen({
    this.teacherName = 'Samatachai',
    this.dateSubmit = 'Sat, 24 Jan 2025 , 12:05',
    this.dateSent = 'Sat, 24 Jan 2025 , 12:04',
    super.key,
  });

  @override
  State<TeacherHomeScreen> createState() => _TeacherHomeScreenState();
}


class _TeacherHomeScreenState extends State<TeacherHomeScreen> {

  bool showNotification = false;
  List<NotificationData> notifications = [];
  Set<String> readNotificationIds = {};
  Set<String> newlyAddedNotificationIds = {};


Timer? notificationTimer;
int previousCount = 0;

@override
void initState() {
  super.initState();
  loadNotificationStatus();
  startNotificationPolling();
}
void startNotificationPolling() {
  notificationTimer = Timer.periodic(const Duration(seconds: 5), (_) {
    final currentCount = studentSubmissions.length + sensorLogs.length;

    if (currentCount > previousCount) {
      // มีข้อมูลเพิ่ม
      setState(() {
        final newSubmissions = studentSubmissions.skip(previousCount);
for (var submission in newSubmissions) {
  final timestamp = submission['timestamp'] as DateTime;
  final id = 'auto_${submission['studentId']}_${timestamp.millisecondsSinceEpoch}';

  notifications.insert(
    0,
    NotificationData(
      id: id,
              icon: Icons.assignment,
              title: '${submission['studentName']} Submitted an assignment',
              subtitle: 'Due ${DateFormat('EEE, d MMM yyyy , HH:mm').format(timestamp)}',
              teacherName: widget.teacherName,
              studentName: submission['studentName'],
              studentId: submission['studentId'],
              timestamp: timestamp,
              type: 'submission',
            ),
          );
          newlyAddedNotificationIds.add(id);
        }
        notifications.sort((a, b) => b.timestamp.compareTo(a.timestamp));
        previousCount = currentCount;
      });
    }
  });
}

@override
void dispose() {
  notificationTimer?.cancel();
  super.dispose();
}
  Future<void> loadNotificationStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final readIds = prefs.getStringList('read_notifications') ?? [];

    final sensorNotifications = sensorLogs.map((log) {
      final ts = log['timestamp'] as DateTime;
      return NotificationData(
        id: 'sensor_${ts.millisecondsSinceEpoch}',
        icon: Icons.assignment,
        title: 'Documents were sent to the cupboard',
        subtitle: 'When ${DateFormat('EEE, d MMM yyyy , HH:mm').format(ts)}',
        teacherName: widget.teacherName,
        studentName: '',
        studentId: '',
        timestamp: ts,
        type: 'sensor',
      );
    }).toList();

    final submissionNotifications = studentSubmissions.map((submission) {
      final timestamp = submission['timestamp'] as DateTime;
      return NotificationData(
        id: 'noti_${submission['studentId']}_${timestamp.millisecondsSinceEpoch}',
        icon: Icons.assignment,
        subtitle: 'Due ${DateFormat('EEE, d MMM yyyy , HH:mm').format(timestamp)}',
        title: '${submission['studentName']} Submitted an assignment',
        teacherName: widget.teacherName,
        studentName: submission['studentName'],
        studentId: submission['studentId'],
        timestamp: timestamp,
        type: 'submission',
      );
    }).toList();

    setState(() {
      readNotificationIds = readIds.toSet();
      notifications = [
        ...submissionNotifications,
        ...sensorNotifications,
      ];
      notifications.sort((a, b) => b.timestamp.compareTo(a.timestamp));

    });
  }

  Future<void> markAsRead(String id) async {
    final prefs = await SharedPreferences.getInstance();
    readNotificationIds.add(id);
    await prefs.setStringList('read_notifications', readNotificationIds.toList());
    setState(() {});
  }

void toggleNotification() {
  setState(() {
    showNotification = !showNotification;

    if (showNotification) {
      newlyAddedNotificationIds.clear(); // ✅ อ่านแล้ว ล้างทิ้ง
    }
  });
}


  @override
  Widget build(BuildContext context) {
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
                    'Hello,\n${widget.teacherName}',
                    style: GoogleFonts.inter(
                      fontSize: 34,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF608BC1),
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 35),
                  buildButton(context, 'Profile', ProfileScreen()),
                  const SizedBox(height: 20),
                  buildButton(
                    context,
                    'Monitoring',
                    MonitoringScreen(),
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
                  // const SizedBox(height: 0),
                ],
              ),
            ),

            // ไอคอนอื่น ๆ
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

            // ปุ่มกระดิ่ง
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
      ? const Color(0xFF133E87) // สีปกติเมื่อเปิดแล้ว
      : newlyAddedNotificationIds.isNotEmpty
          ? const Color(0xFF871313) // ✅ สีแดงเมื่อมี noti ใหม่
          : const Color(0xFF133E87), // ปกติ
),

    ),
  ),
),


            // Popup แจ้งเตือน (จะไม่บังทั้งหน้าจอ)
            if (showNotification)
              Positioned(
                top: 130,
                right: 20,
                child: Material(
                  elevation: 10,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    width: 300, // กว้างขึ้น
                    height: 450, // สูงขึ้น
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

                        // ✅ Scrollable content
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
                                        sensorLogs: sensorLogs, // ✅ เพิ่มตรงนี้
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

// วางไว้ก่อน HoverableNotificationItem
class NotificationData {
  final String id;
  final IconData icon;
  final String title;
  final String subtitle;
  final String teacherName; // ชื่ออาจารย์
  final String studentName; // ✅ ชื่อนักศึกษา
  final String studentId;
  final DateTime timestamp;
  final String type;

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
  });
}

// widget สำหรับ ListTile ที่มีเอฟเฟกต์ hover (แสดงสีขาวโปร่งแสงเมื่อเม้าส์ชี้)
class HoverableNotificationItem extends StatefulWidget {
  final NotificationData data;
  final bool isRead;
  final Function onRead;
  final List<Map<String, dynamic>> sensorLogs; // ✅ เพิ่มบรรทัดนี้

  const HoverableNotificationItem({
    required this.data,
    required this.isRead,
    required this.onRead,
    required this.sensorLogs, // ✅ เพิ่มบรรทัดนี้
    super.key,
  });

  @override
  State<HoverableNotificationItem> createState() =>
      _HoverableNotificationItemState();
}

class _HoverableNotificationItemState extends State<HoverableNotificationItem> {
  bool isHovered = false;

  void markAsRead() {
    if (!widget.isRead) widget.onRead();

    if (widget.data.type == 'submission') {
      final matched = studentSubmissions.firstWhere(
        (entry) =>
            entry['studentId'] == widget.data.studentId &&
            entry['timestamp'].toString() == widget.data.timestamp.toString(),
        orElse: () => <String, dynamic>{},
      );

      if (matched.isNotEmpty) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SubmitDetailScreen(
              studentName: matched['studentName'],
              studentId: matched['studentId'],
              subject: matched['subject'],
              dateSubmit: DateFormat(
                'dd MMM yyyy, HH:mm',
              ).format(matched['timestamp']),
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ไม่พบข้อมูลการส่งงานนี้ในระบบ'),
            duration: Duration(seconds: 3),
          ),
        );
      }
    } else if (widget.data.type == 'sensor') {
      final mappedLogs = widget.sensorLogs
          .map(
            (entry) => {
              'timestamp': (entry['timestamp'] as DateTime).toIso8601String(),
            },
          )
          .toList();

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => DocumentHistoryScreen(
            fromScreen: 'notification',
            submissionData: mappedLogs,
          ),
        ),
      );
    }
    // fallback
    else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => NotificationScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => isHovered = true),
      onExit: (_) => setState(() => isHovered = false),
      child: GestureDetector(
        onTap: markAsRead,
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
