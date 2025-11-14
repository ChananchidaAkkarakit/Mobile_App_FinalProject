import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart'; // ✅ เพิ่มเพื่อ format timestamp
import 'package:mobile_app/feature/teacher/home/home_screen.dart';
import 'package:mobile_app/feature/teacher/monitoring/monitoring_screen.dart';

class DocumentHistoryScreen extends StatelessWidget {
  final List<Map<String, String>> submissionData;
  final String fromScreen;

  const DocumentHistoryScreen({
    Key? key,
    required this.submissionData,
    this.fromScreen = 'home',
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFEF9),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 25),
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
                      // Navigator.pushAndRemoveUntil(
                      //   context,
                      //   MaterialPageRoute(
                      //     builder: (context) => const MonitoringScreen(),
                      //   ),
                      //   (route) => false,
                      // );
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
                child: Text(
                  'Document History',
                  style: GoogleFonts.inter(
                    fontSize: 30,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF133E87),
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Flexible(
                child: Container(
                  margin: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFEF8),
                    border: Border.all(color: const Color(0xFFCBDCEB)),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Center(
                                child: Text(
                                  'Date',
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 20,
                                    color: const Color(0xFF133E87),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Center(
                                child: Text(
                                  'Time',
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 20,
                                    color: const Color(0xFF133E87),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1, color: Color(0xFFCBDCEB)),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: MediaQuery.of(context).size.height * 0.6,
                        ),
                        child: RawScrollbar(
                          thumbVisibility: true,
                          thickness: 4,
                          radius: const Radius.circular(10),
                          thumbColor: const Color(0xFFCBDCEB).withOpacity(0.5),
                          crossAxisMargin: 1,
                          child: SingleChildScrollView(
                            child: Table(
                              columnWidths: const {
                                0: FlexColumnWidth(),
                                1: FlexColumnWidth(),
                              },
                              border: TableBorder(
                                verticalInside: BorderSide(
                                  color: Colors.blue.shade100,
                                  width: 0.5,
                                ),
                              ),
                              children: submissionData.map((entry) {
                                final raw = entry['timestamp'] ?? '';
                                print('🔍 raw timestamp string: $raw');

                                DateTime? parsed;
                                try {
                                  parsed = DateTime.parse(raw);
                                  print(
                                    '✅ parsed to local time: ${parsed.toLocal()}',
                                  );
                                  print(
                                    '🕒 formatted HH:mm: ${DateFormat('HH:mm').format(parsed.toLocal())}',
                                  );
                                } catch (_) {
                                  print('❌ Failed to parse timestamp: $raw');
                                }

                                return TableRow(
                                  children: [
                                    _buildDataCell(
                                      parsed != null
                                          ? DateFormat(
                                              'dd MMM yyyy',
                                            ).format(parsed.toLocal())
                                          : 'Invalid',
                                    ),
                                    _buildDataCell(
                                      parsed != null
                                          ? DateFormat(
                                              'HH:mm',
                                            ).format(parsed.toLocal())
                                          : '--:--',
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDataCell(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Text(
          text,
          style: GoogleFonts.inter(
            fontSize: 15,
            color: const Color(0xFF133E87),
          ),
        ),
      ),
    );
  }
}
