import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mobile_app/data/form_data.dart';
import 'package:mobile_app/feature/teacher/home/home_screen.dart';
import 'package:mobile_app/feature/teacher/monitoring/monitoring_screen.dart';
import 'package:mobile_app/feature/teacher/return_success/return_success_screen.dart';

class SubmitDetailScreen extends StatelessWidget {
  final String studentName;
  final String studentId;
  final String subject;
  final String dateSubmit;
  final String fromScreen;

  const SubmitDetailScreen({
    required this.studentName,
    required this.studentId,
    required this.subject,
    required this.dateSubmit,
    this.fromScreen = 'home',
    super.key,
  });

@override
Widget build(BuildContext context) {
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
              Align(
                alignment: Alignment.topLeft,
                child: IconButton(
                  onPressed: () {
                    if (fromScreen == 'notification') {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const TeacherHomeScreen(),
                        ),
                        (route) => false,
                      );
                    } else if (fromScreen == 'monitoring') {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const MonitoringScreen(),
                        ),
                        (route) => false,
                      );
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
              buildInfoBox(studentName),
              const SizedBox(height: 10),
              buildLabel('Student ID'),
              buildInfoBox(studentId),
              const SizedBox(height: 10),
              buildLabel('Subject'),
              buildInfoBox(subject),
              const SizedBox(height: 24),
              Center(
                child: Text(
                  'Submitted $dateSubmit',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF133E87),
                  ),
                ),
              ),
              const SizedBox(height: 100),
              Center(
                child: SizedBox(
                  width: 260,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ReturnSuccessScreen(),
                        ),
                        (Route<dynamic> route) => false,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF133E87),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: Text(
                      'Return an assignment',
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
    child :Container(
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