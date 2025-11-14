import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mobile_app/feature/student/home/home_screen.dart';

class NotificationScreen extends StatelessWidget {
  final String subject;
  final String teacherName;
  final DateTime submittedAt;

  NotificationScreen({
    Key? key,
    this.subject = 'Computer Engineering',
    this.teacherName = 'สมรรถชัย จันทรัตน์',
    DateTime? submitted,
  }) : submittedAt = submitted ?? DateTime.now(),
       super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFEF9),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(top: 20, left: 25, right: 25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ปุ่ม back อยู่มุมซ้ายบน
              Align(
                alignment: Alignment.topLeft,
                // child: Padding(
                //   padding: const EdgeInsets.only(left: 4), // ปรับระยะห่างจากขอบซ้าย
                child: IconButton(
                  onPressed: () {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const StudentHomeScreen(),
                      ),
                      (route) => false,
                    );
                  },
                  icon: SvgPicture.asset(
                    'assets/icons/arrow_circle.svg',
                    width: 45,
                    height: 45,
                    color: const Color(0xFF133E87),
                  ),
                ),
                // ),
              ),
              // หัวข้อและวันที่
              Center(
                child: Column(
                  children: [
                    Text(
                      'Assignment',
                      style: GoogleFonts.inter(
                        fontSize: 32,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF133E87),
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Returned ${_formatDateTime(submittedAt)}',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF133E87),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFCBDCEB), width: 2),
                  borderRadius: BorderRadius.circular(28),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 20,
                ),
                // margin: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          'Subject',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w700,
                            fontStyle: FontStyle.italic,
                            fontSize: 16,
                            color: const Color(0xFF133E87),
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 15,
                              vertical: 13,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD9E4F3),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Text(
                              subject,
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w300,
                                color: const Color(0xFF133E87),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 25),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          'Teacher',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w700,
                            fontStyle: FontStyle.italic,
                            fontSize: 16,
                            color: const Color(0xFF133E87),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 15,
                              vertical: 13,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD9E4F3),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Text(
                              teacherName,
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.w300,
                                color: const Color(0xFF133E87),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Spacer(),
              // Padding(
              //   padding: const EdgeInsets.symmetric(vertical: 16),
              //   child: SizedBox(
              //     width: double.infinity,
              //     height: 45,
              //     child: ElevatedButton(
              //       onPressed: () {
              //         Navigator.pushAndRemoveUntil(
              //           context,
              //           MaterialPageRoute(
              //             builder: (context) => const HomeScreen(),
              //           ),
              //           (route) => false,
              //         );
              //       },
              //       style: ElevatedButton.styleFrom(
              //         backgroundColor: const Color(0xFFCBDCEB),
              //         shape: RoundedRectangleBorder(
              //           borderRadius: BorderRadius.circular(8),
              //         ),
              //         alignment: Alignment.centerLeft,
              //         padding: const EdgeInsets.symmetric(horizontal: 20),
              //       ),
              //       child: Row(
              //         children: [
              //           Transform.rotate(
              //             angle: 3.1416,
              //             child: SvgPicture.asset(
              //               'assets/icons/arrow_filled.svg',
              //               width: 16,
              //               height: 32,
              //               color: const Color(0xFF133E87),
              //             ),
              //           ),
              //           const SizedBox(width: 8),
              //           Text(
              //             'Return to Home Page',
              //             style: GoogleFonts.inter(
              //               fontSize: 14,
              //               fontStyle: FontStyle.italic,
              //               fontWeight: FontWeight.w600,
              //               color: const Color(0xFF133E87),
              //             ),
              //           ),
              //         ],
              //       ),
              //     ),
              //   ),
              // ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final day = weekdays[dateTime.weekday - 1];
    final month = months[dateTime.month - 1];
    return '$day, ${dateTime.day.toString().padLeft(2, '0')} $month ${dateTime.year} , '
        '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}
