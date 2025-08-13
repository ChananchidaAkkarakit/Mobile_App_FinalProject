import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mobile_app/feature/teacher/home/home_screen.dart';

class SettingScreen extends StatefulWidget {
  final DateTime submittedAt;

  SettingScreen({Key? key, DateTime? submitted})
    : submittedAt = submitted ?? DateTime.now(),
      super(key: key);

  @override
  State<SettingScreen> createState() => _SettingScreenState();
}

class _SettingScreenState extends State<SettingScreen> {
  bool isCupboardNotificationOn = false;
  bool isStudentNotificationOn = true;
  bool isCupboardOpen = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(top: 30, left: 25, right: 25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Text(
                  'Setting',
                  style: GoogleFonts.inter(
                    fontSize: 32,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF133E87),
                    height: 1.3,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 32),
              NotificationTile(
                svgAsset: 'assets/icons/box.svg',
                icon: Icons.inventory,
                title: 'Cupboard',
                subtitle:
                    'Status : ${isCupboardOpen ? 'Open the door' : 'Close the door'}',
                switchValue: isCupboardOpen,
                onToggle: (val) {
                  setState(() {
                    isCupboardOpen = val;
                  });
                },
                switchOnAsset: 'assets/icons/switch_on.svg',
                switchOffAsset: 'assets/icons/switch_off.svg',
              ),

              const SizedBox(height: 15),
              NotificationTile(
                svgAsset: 'assets/icons/notification_bell.svg',
                icon: Icons.notifications_none,
                title: 'Notification',
                note: '(The Cupboard is full)',
                subtitle: 'Status : ${isCupboardNotificationOn ? 'On' : 'Off'}',
                switchValue: isCupboardNotificationOn,
                onToggle: (val) {
                  setState(() {
                    isCupboardNotificationOn = val;
                  });
                },
                switchOnAsset: 'assets/icons/switch_on.svg',
                switchOffAsset: 'assets/icons/switch_off.svg',
              ),
              const SizedBox(height: 15),
              NotificationTile(
                svgAsset: 'assets/icons/notification_bell.svg',
                icon: Icons.notifications_none,
                title: 'Notification',
                note: '(Student Submit)',
                subtitle: 'Status : ${isStudentNotificationOn ? 'On' : 'Off'}',
                switchValue: isStudentNotificationOn,
                onToggle: (val) {
                  setState(() {
                    isStudentNotificationOn = val;
                  });
                },
                switchOnAsset: 'assets/icons/switch_on.svg',
                switchOffAsset: 'assets/icons/switch_off.svg',
              ),

              const Spacer(),

              /// Back Button
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 45,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const TeacherHomeScreen(),
                        ),
                        (route) => false,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFCBDCEB),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                    ),
                    child: Row(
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
                        Text(
                          'Return to Home Page',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF133E87),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

class NotificationTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? note;
  final bool switchValue;
  final void Function(bool)? onToggle;
  final String? svgAsset;
  final String? switchOnAsset;
  final String? switchOffAsset;

  const NotificationTile({
    super.key,
    this.svgAsset,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.note,
    required this.switchValue,
    required this.onToggle,
    this.switchOnAsset,
    this.switchOffAsset,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFCBDCEB).withOpacity(0.58),
        borderRadius: BorderRadius.circular(35),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color.fromARGB(255, 255, 255, 255), // ฟ้าอ่อน
              shape: BoxShape.circle,
            ),
            child: Center(
              child: svgAsset != null
                  ? SvgPicture.asset(
                      svgAsset!,
                      width: 24,
                      height: 24,
                      color: const Color.fromARGB(255, 0, 0, 0),
                    )
                  : Icon(icon, size: 24, color: const Color(0xFF133E87)),
            ),
          ),

          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    text: '$title ',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      fontStyle: FontStyle.italic,
                      color: const Color(0xFF133E87),
                    ),
                    children: note != null
                        ? [
                            TextSpan(
                              text: note,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: const Color(0xFF133E87),
                                fontWeight: FontWeight.normal,
                                fontStyle: FontStyle.normal
                              ),
                            ),
                          ]
                        : [],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: Colors.black54,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () {
              if (onToggle != null) {
                onToggle!(!switchValue);
              }
            },
            child: SvgPicture.asset(
              switchValue ? (switchOnAsset ?? '') : (switchOffAsset ?? ''),
              width: 52,
              height: 52,
              color: const Color(0xFF133E87),
            ),
          ),
        ],
      ),
    );
  }
}
