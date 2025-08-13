import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:mobile_app/data/sensor_data.dart';
import 'package:mobile_app/data/form_data.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:mobile_app/feature/teacher/document_history/document_history_screen.dart';
import 'package:mobile_app/feature/teacher/home/home_screen.dart';
import 'package:mobile_app/feature/teacher/submit_detail/submit_detail_screen.dart';

class MonitoringScreen extends StatefulWidget {
  const MonitoringScreen({super.key});

  @override
  State<MonitoringScreen> createState() => _MonitoringScreenState();
}

class _MonitoringScreenState extends State<MonitoringScreen> {
  final TextEditingController _searchController = TextEditingController();
  final _submissionScrollControllerStatic = ScrollController();
  final _submissionScrollControllerScrollable = ScrollController();

  double currentValue = 10;
  double maxValue = 100;

  List<Map<String, dynamic>> filteredSubmissions = [];

  @override
  void initState() {
    super.initState();
    filteredSubmissions = List.from(studentSubmissions);

    _submissionScrollControllerScrollable.addListener(() {
      print('Scroll position: ${_submissionScrollControllerScrollable.offset}');
    });
  }

  void _onSearch() {
    final query = _searchController.text.trim();
    setState(() {
      filteredSubmissions = studentSubmissions
          .where((entry) => entry['studentName'].toString().contains(query))
          .toList();
    });
  }

  String formatDate(DateTime timestamp) =>
      DateFormat('dd MMM yyyy').format(timestamp);
  String formatTime(DateTime timestamp) =>
      DateFormat('HH:mm').format(timestamp);
  @override
  Widget build(BuildContext context) {
    final keyboardVisible = MediaQuery.of(context).viewInsets.bottom > 0;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            // 👉 Static content (ไม่ scroll)
            Offstage(
              offstage: keyboardVisible,
              child: Padding(
                padding: const EdgeInsets.only(top: 30, left: 25, right: 25),
                child: _buildContent(scrollable: false),
              ),
            ),

            // 👉 Scroll content (ตอน keyboard เปิดเท่านั้น)
            Offstage(
              offstage: !keyboardVisible,
              child: SingleChildScrollView(
                padding: EdgeInsets.only(
                  top: 30,
                  left: 25,
                  right: 25,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 24,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight:
                        MediaQuery.of(context).size.height -
                        MediaQuery.of(context).viewInsets.bottom,
                  ),
                  child: _buildContent(scrollable: true),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent({required bool scrollable}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Text(
            'Monitoring',
            style: GoogleFonts.inter(
              fontSize: 32,
              fontStyle: FontStyle.italic,
              fontWeight: FontWeight.w900,
              color: const Color(0xFF133E87),
              height: 1.3,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF3F9),
            borderRadius: BorderRadius.circular(35),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFFFF),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: SvgPicture.asset('assets/icons/box.svg', width: 32),
              ),

              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cupboard Usage Status',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        fontStyle: FontStyle.italic,
                        color: const Color(0xFF133E87),
                      ),
                    ),
                    Text(
                      'Status : Open',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              const CircleAvatar(radius: 7, backgroundColor: Colors.green),
            ],
          ),
        ),
        Row(
          children: [
            Expanded(
              child: Container(
                height: 210,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFCBDCEB),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.33),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: SvgPicture.asset(
                          'assets/icons/capacity.svg',
                          width: 30,
                          color: const Color(0xFF608BC1),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          height: 110,
                          width: 110,
                          child: CircularPercentIndicator(
                            radius: 45,
                            lineWidth: 7.0,
                            percent: currentValue / maxValue,
                            backgroundColor: Colors.white,
                            progressColor: const Color(0xFF133E87),
                            circularStrokeCap: CircularStrokeCap.round,
                            center: Text(
                              '${currentValue.toInt()} / ${maxValue.toInt()}',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                                color: const Color(0xFF608BC1),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Align(
                      alignment: Alignment.bottomLeft,
                      child: Text(
                        'Capacity',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.w400,
                          color: const Color(0xFF133E87),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Container(
                height: 210,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFCBDCEB)),
                  borderRadius: BorderRadius.circular(20),
                  color: Colors.white,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFCBDCEB),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: SvgPicture.asset(
                          'assets/icons/dochistory.svg',
                          width: 25,
                          color: const Color(0xFF608BC1),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const SizedBox(width: 14),
                        Expanded(
                          child: Center(
                            child: Text(
                              'Date',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: const Color(0xFF133E87),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Center(
                            child: Text(
                              'Time',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: const Color(0xFF133E87),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 1, color: Color(0xFFCBDCEB)),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Table(
                          columnWidths: const {
                            0: FlexColumnWidth(1.5),
                            1: FlexColumnWidth(1),
                          },
                          border: TableBorder(
                            verticalInside: BorderSide(
                              color: Colors.blue.shade100,
                              width: 0.5,
                            ),
                          ),
                          children: sensorLogs
                              .take(3)
                              .map(
                                (entry) => TableRow(
                                  children: [
                                    _buildDataCell(
                                      formatDate(entry['timestamp']),
                                    ),
                                    _buildDataCell(
                                      formatTime(entry['timestamp']),
                                    ),
                                  ],
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.bottomRight,
                      child: MouseRegion(
                        cursor: SystemMouseCursors
                            .click, // 👈 รูปมือเมื่อเอาเมาส์ชี้
                        child: GestureDetector(
                          onTap: () {
                            final mappedLogs = sensorLogs
                                .map(
                                  (entry) => {
                                    'timestamp':
                                        (entry['timestamp'] as DateTime)
                                            .toIso8601String(),
                                  },
                                )
                                .toList();

                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => DocumentHistoryScreen(
                                  fromScreen: 'monitoring',
                                  submissionData: mappedLogs,
                                ),
                              ),
                            );
                          },

                          child: Text(
                            'See all >',
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontStyle: FontStyle.italic,
                              color: const Color(0xFF133E87),
                              decoration:
                                  TextDecoration.underline, // ใต้เส้นแบบลิงก์
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 5),
                    Align(
                      alignment: Alignment.bottomLeft,
                      child: Text(
                        'Document History',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.w400,
                          color: const Color(0xFF133E87),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),
        // 🟦 Submission Box
        Container(
          height: 200,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
          decoration: BoxDecoration(
            color: const Color(0xFF133E87),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Submission details',
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: 14,
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: TextField(
                        controller: _searchController,
                        style: GoogleFonts.inter(fontSize: 13),
                        textAlignVertical: TextAlignVertical.center,
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          hintText: 'Search...',
                          isCollapsed: true,
                          contentPadding: EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: _onSearch,
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: const BoxDecoration(
                        color: Color(0xFFCBDCEB),
                        shape: BoxShape.circle,
                      ),
                      child: SvgPicture.asset(
                        'assets/icons/search.svg',
                        width: 30,
                        height: 30,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // ✅ เลือกใช้แบบ scroll ได้ หรือ static ได้
              scrollable
                  ? SizedBox(
                      height: 98,
                      child: _buildScrollableList(scrollable),
                    )
                  : ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 98),
                      child: _buildScrollableList(scrollable),
                    ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // 🔘 Return Button
        SizedBox(
          width: double.infinity,
          height: 45,
          child: ElevatedButton(
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const TeacherHomeScreen()),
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
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildScrollableList(bool scrollable) {
    final controller = scrollable
        ? _submissionScrollControllerScrollable
        : _submissionScrollControllerStatic;

    if (filteredSubmissions.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: Text(
            'Not found',
            style: GoogleFonts.inter(fontSize: 13, color: Colors.white),
          ),
        ),
      );
    }

    return ScrollbarTheme(
      data: ScrollbarThemeData(
        thumbColor: MaterialStateProperty.all(const Color(0xFF608BC1)),
        radius: const Radius.circular(10),
        thickness: MaterialStateProperty.all(4),
      ),
      child: Scrollbar(
        controller: controller,
        thumbVisibility: true,
        child: ListView.builder(
          controller: controller,
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: filteredSubmissions.length,
          itemBuilder: (context, index) {
            final data = filteredSubmissions[index];
            return GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => SubmitDetailScreen(
                      studentName: data['studentName'],
                      studentId: data['studentId'], // ต้องมี key 'id' ด้วย
                      subject: data['subject'],
                      dateSubmit: DateFormat(
                        'dd MMM yyyy, HH:mm',
                      ).format(data['timestamp']),
                    ),
                  ),
                );
              },

              child: Padding(
                padding: const EdgeInsets.only(right: 15, bottom: 10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF3F9),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          data['studentName'],
                          style: GoogleFonts.notoSansThai(
                            fontSize: 12,
                            color: const Color(0xFF133E87),
                          ),
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '|  ${formatDate(data['timestamp'])} ${formatTime(data['timestamp'])}',
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              color: const Color(0xFF133E87),
                            ),
                          ),
                          const SizedBox(width: 0),
                          Transform.rotate(
                            angle: 1.5,
                            child: SvgPicture.asset(
                              'assets/icons/arrow_next.svg',
                              width: 20,
                              height: 20,
                              color: const Color(0xFF133E87),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildDataCell(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 1),
      child: Center(
        child: Text(
          text,
          style: GoogleFonts.inter(
            fontSize: 10,
            fontWeight: FontWeight.w300,
            color: const Color(0xFF133E87),
          ),
        ),
      ),
    );
  }
}
