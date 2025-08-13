import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mobile_app/feature/auth/view/login_screen.dart';
import 'package:mobile_app/feature/student/profile/profile_screen.dart';
import 'package:mobile_app/feature/student/turn_in/turn_in_screen.dart';
import 'package:mobile_app/feature/student/history/completed_screen.dart';
import 'package:mobile_app/feature/student/notification/notification_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_links/app_links.dart';
import 'package:mobile_app/feature/student/qrcode_from/FormPage_screen.dart';


class StudentHomeScreen extends StatefulWidget {
  final String name;
  final String date;
  
  const StudentHomeScreen({this.name = 'Buranon', this.date = 'Feb 1', super.key});

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen> {
  bool showNotification = false;
  final AppLinks _appLinks = AppLinks();
  List<NotificationData> notifications = [];

  Set<String> readNotificationIds = {};

@override
void initState() {
  super.initState();
  loadNotificationStatus();

  _appLinks.uriLinkStream.listen((Uri? uri) {
    if (uri != null && uri.scheme == 'myapp') {
      final id = uri.queryParameters['id']; // ✅ ดึง id จาก query ไม่ใช่ pathSegments
      if (id != null && context.mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => FormPage(id: id),
          ),
        );
      }
    }
  });
}

Future<void> loadNotificationStatus() async {
  final prefs = await SharedPreferences.getInstance();
  final readIds = prefs.getStringList('read_notifications') ?? [];
  

  setState(() {
    readNotificationIds = readIds.toSet();

    notifications = [
      NotificationData(
        id: 'noti1', // ✅ ต้องไม่ซ้ำ
        icon: Icons.assignment,
        title: '${widget.name} Returned an assignment',
        subtitle: 'Due Feb 1',
      ),
      NotificationData(
        id: 'noti2',
        icon: Icons.assignment,
        title: '${widget.name} Returned an assignment',
        subtitle: 'Due Feb 10',
      ),
      NotificationData(
        id: 'noti3', // ✅ ID ใหม่ แม้ subtitle เหมือนกับ noti2
        icon: Icons.assignment,
        title: '${widget.name} Returned an assignment',
        subtitle: 'Due Feb 10', // 🔁 ซ้ำได้ ไม่เป็นไร
      ),
      NotificationData(
        id: 'noti4', // เพิ่มอีกเพื่อทดสอบ
        icon: Icons.assignment,
        title: '${widget.name} Returned an assignment',
        subtitle: 'Due Feb 15',
      ),
    ];
  });
}


  Future<void> markAsRead(String id) async {
    final prefs = await SharedPreferences.getInstance();
    readNotificationIds.add(id);
    await prefs.setStringList(
      'read_notifications',
      readNotificationIds.toList(),
    );
    setState(() {}); // รีเฟรชหน้าจอ
  }

  void toggleNotification() {
    setState(() {
      showNotification = !showNotification;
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
                    'Hello,\n${widget.name}',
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
                  buildButton(context, 'Turn in', TurnInScreen()),
                  const SizedBox(height: 20),
                  buildButton(
                    context,
                    'Completed\nAssignment',
                    CompletedScreen(),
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
                  // const SizedBox(height: 0),
                ],
              ),
            ),

            // ไอคอนอื่น ๆ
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
                        : 'assets/icons/notification_bell.svg',
                    width: 35,
                    height: 35,
                    color: const Color(0xFF133E87),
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

  NotificationData({
    required this.id,
    required this.icon,
    required this.title,
    required this.subtitle,
  });
}

// widget สำหรับ ListTile ที่มีเอฟเฟกต์ hover (แสดงสีขาวโปร่งแสงเมื่อเม้าส์ชี้)
class HoverableNotificationItem extends StatefulWidget {
  final NotificationData data;
  final bool isRead;
  final Function onRead;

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

  void markAsRead() {
    if (!widget.isRead) widget.onRead(); // บอก parent ว่าอ่านแล้ว
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => NotificationScreen()),
    );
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
