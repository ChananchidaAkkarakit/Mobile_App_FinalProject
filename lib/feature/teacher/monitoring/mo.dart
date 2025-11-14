// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:flutter_svg/flutter_svg.dart';
// import 'package:intl/intl.dart';
// import 'package:percent_indicator/percent_indicator.dart';
// import 'package:mobile_app/feature/teacher/document_history/document_history_screen.dart';
// import 'package:mobile_app/feature/teacher/home/home_screen.dart';
// import 'package:mobile_app/feature/teacher/submit_detail/submit_detail_screen.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'package:mqtt_client/mqtt_client.dart';
// import 'package:mqtt_client/mqtt_server_client.dart';
// // ADD
// import 'dart:convert';

// // ใช้ DB
// import 'package:mobile_app/data/repo/monitoring_repo.dart';

// class MonitoringScreen extends StatefulWidget {
//   const MonitoringScreen({super.key});

//   @override
//   State<MonitoringScreen> createState() => _MonitoringScreenState();
// }

// class _MonitoringScreenState extends State<MonitoringScreen> {
//   final TextEditingController _searchController = TextEditingController();
//   final _submissionScrollControllerStatic = ScrollController();
//   final _submissionScrollControllerScrollable = ScrollController();

//   final repo = MonitoringRepo();

//   // เปลี่ยนเป็น slot_id จริงของคุณ
//   final String slotId = 'SC001';

//   double currentValue = 0;
//   double maxValue = 100;

//   List<Map<String, dynamic>> allSubmissions = [];
//   List<Map<String, dynamic>> filteredSubmissions = [];
//   List<Map<String, dynamic>> sensorLogs = [];

//   bool loading = true;
//   bool isOpen = false;
//   bool sendingOpen = false;
//   bool awaitingClose = false;

//   MqttServerClient? client;

//   void _connectMqtt() async {
//     final broker = 'ee38d9fe513a4afb8bb50ae73c6adc3a.s1.eu.hivemq.cloud';
//     final port = 8883; // TCP over TLS
//     final username = 'web_app';
//     final password = 'Web_1234';
//     final nodeId = 'C01';

//     client = MqttServerClient(broker, 'flutter_teacher_$slotId');
//     client!.port = port; // เปลี่ยนจาก 8884 → 8883
//     client!.logging(on: true);
//     client!.keepAlivePeriod = 20;
//     client!.secure = true; // ใช้ TLS
//     client!.connectionMessage = MqttConnectMessage()
//         .withClientIdentifier('flutter_teacher_$slotId')
//         .authenticateAs(username, password);

//     try {
//       await client!.connect();
//       debugPrint('MQTT connected');

//       // subscribe status topic
//       final statusTopic = 'smartlocker/$nodeId/slot_id/$slotId/status';
//       client!.subscribe(statusTopic, MqttQos.atMostOnce);

//       client!.updates!.listen((messages) {
//         if (messages == null || messages.isEmpty) return;
//         final msg = messages[0].payload as MqttPublishMessage;
//         final payload = MqttPublishPayload.bytesToStringAsString(
//           msg.payload.message!,
//         );
//         debugPrint('Received status: $payload');

//         // อัปเดต UI isOpen แบบ real-time
//         if (payload.contains('"is_open":true')) {
//           setState(() => isOpen = true);
//         } else if (payload.contains('"is_open":false')) {
//           setState(() => isOpen = false);
//         }
//       });
//     } catch (e) {
//       debugPrint('MQTT connection failed: $e');
//       client!.disconnect();
//     }
//   }

//   void _openCupboard() {
//     if (client == null) return;

//     final nodeId = 'C01'; // จาก environment
//     final topic = 'smartlocker/$nodeId/slot_id/$slotId/command_open/door';
//     final builder = MqttClientPayloadBuilder();
//     builder.addString('{"role":"teacher"}'); // payload สำหรับ HW
//     client!.publishMessage(topic, MqttQos.atMostOnce, builder.payload!);

//     debugPrint('Sent open command to $topic');
//   }

//   @override
//   void initState() {
//     super.initState();
//     _bootstrap();
//     _submissionScrollControllerScrollable.addListener(() {});
//     _connectMqtt();
//   }

//   Future<void> _bootstrap() async {
//     try {
//       final prefs = await SharedPreferences.getInstance();
//       final teacherId = prefs.getString('teacher_id');
//       if (teacherId == null || teacherId.isEmpty) {
//         setState(() => loading = false);
//         return;
//       }

//       // 1) ลิสต์งาน (ไว้แสดงลิสต์ด้านล่าง)
//       final subs = await repo.fetchSubmissionsByTeacher(teacherId: teacherId);

//       // 2) ช่องแรกของอาจารย์ (ใช้สถานะ/ประวัติ/ความจุจาก "ช่องเดียว")
//       final firstSlotId = await repo.fetchFirstSlotIdByTeacher(teacherId);

//       bool open = false;
//       double used = 0; // ใช้ไปแล้วของ "ช่องนี้"
//       double max = 100; // max ต่อช่อง = 100 (สเกล 0..100)
//       var logs = <SensorLikeLogRow>[];

//       if (firstSlotId != null) {
//         final slot = await repo.fetchSlotInfo(firstSlotId);
//         open = slot.isOpen;

//         // 👇 ตีความ capacity ในตาราง slots = จำนวนที่ใช้ไปแล้วของ "ช่องนี้"
//         used = (slot.capacity).toDouble();
//         max = 100;

//         logs = await repo.fetchActivationLogs(slotId: firstSlotId);

//         // debug ตรวจค่า
//         debugPrint(
//           'slot=$firstSlotId used=$used max=$max -> ${(max > 0 ? (used / max * 100) : 0).toStringAsFixed(2)}%',
//         );
//       }

//       setState(() {
//         allSubmissions = subs.map((e) => e.toMap()).toList();
//         filteredSubmissions = List.from(allSubmissions);

//         sensorLogs = logs.map((e) => e.toMap()).toList();
//         isOpen = open;

//         currentValue = used; // เช่น 20
//         maxValue = max; // 100

//         loading = false;
//       });
//     } catch (e) {
//       setState(() => loading = false);
//       debugPrint('monitoring load error: $e');
//     }
//   }

//   void _onSearch() {
//     final q = _searchController.text.trim().toLowerCase();
//     setState(() {
//       filteredSubmissions = q.isEmpty
//           ? List.from(allSubmissions)
//           : allSubmissions
//                 .where(
//                   (e) => e['studentName'].toString().toLowerCase().contains(q),
//                 )
//                 .toList();
//     });
//   }

//   String formatDate(DateTime ts) => DateFormat('dd MMM yyyy').format(ts);
//   String formatTime(DateTime ts) => DateFormat('HH:mm').format(ts);

//   @override
//   Widget build(BuildContext context) {
//     final keyboardVisible = MediaQuery.of(context).viewInsets.bottom > 0;

//     if (loading) {
//       return const Scaffold(
//         body: SafeArea(child: Center(child: CircularProgressIndicator())),
//       );
//     }

//     return Scaffold(
//       backgroundColor: Colors.white,
//       body: SafeArea(
//         child: Stack(
//           children: [
//             // Static
//             Offstage(
//               offstage: keyboardVisible,
//               child: Padding(
//                 padding: const EdgeInsets.only(top: 30, left: 25, right: 25),
//                 child: _buildContent(scrollable: false),
//               ),
//             ),
//             // Scroll when keyboard shown
//             Offstage(
//               offstage: !keyboardVisible,
//               child: SingleChildScrollView(
//                 padding: EdgeInsets.only(
//                   top: 30,
//                   left: 25,
//                   right: 25,
//                   bottom: MediaQuery.of(context).viewInsets.bottom + 24,
//                 ),
//                 child: ConstrainedBox(
//                   constraints: BoxConstraints(
//                     minHeight:
//                         MediaQuery.of(context).size.height -
//                         MediaQuery.of(context).viewInsets.bottom,
//                   ),
//                   child: _buildContent(scrollable: true),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildContent({required bool scrollable}) {
//     return Column(
//       mainAxisSize: MainAxisSize.min,
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Center(
//           child: Text(
//             'Monitoring',
//             style: GoogleFonts.inter(
//               fontSize: 32,
//               fontStyle: FontStyle.italic,
//               fontWeight: FontWeight.w900,
//               color: const Color(0xFF133E87),
//               height: 1.3,
//             ),
//           ),
//         ),
//         const SizedBox(height: 20),

//         // Box status
//         Container(
//           margin: const EdgeInsets.only(bottom: 16),
//           padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
//           decoration: BoxDecoration(
//             color: const Color(0xFFEFF3F9),
//             borderRadius: BorderRadius.circular(35),
//           ),
//           child: Row(
//             children: [
//               Container(
//                 padding: const EdgeInsets.all(10),
//                 decoration: BoxDecoration(
//                   color: const Color(0xFFFFFFFF),
//                   borderRadius: BorderRadius.circular(30),
//                 ),
//                 child: SvgPicture.asset('assets/icons/box.svg', width: 32),
//               ),
//               const SizedBox(width: 10),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       'Cupboard Door Status',
//                       style: GoogleFonts.inter(
//                         fontSize: 14,
//                         fontWeight: FontWeight.w600,
//                         fontStyle: FontStyle.italic,
//                         color: const Color(0xFF133E87),
//                       ),
//                     ),
//                     const SizedBox(height: 4),
//                     // ปุ่มเปิดตู้
//                     ElevatedButton(
//                       onPressed: sendingOpen || awaitingClose || isOpen
//                           ? null
//                           : () {
//                               _openCupboard(); // ส่งคำสั่ง MQTT เปิดตู้
//                               setState(() => sendingOpen = true);

//                               // snack bar แจ้งผู้ใช้
//                               ScaffoldMessenger.of(context).showSnackBar(
//                                 const SnackBar(
//                                   content: Text('Opening cupboard...'),
//                                 ),
//                               );

//                               // ตั้ง timeout ป้องกันปุ่มค้าง
//                               Future.delayed(const Duration(seconds: 12), () {
//                                 if (mounted && sendingOpen) {
//                                   setState(() => sendingOpen = false);
//                                 }
//                               });
//                             },
//                       style: ElevatedButton.styleFrom(
//                         backgroundColor: sendingOpen || awaitingClose
//                             ? Colors.blue
//                             : null, // สีปุ่มตามสถานะ
//                         minimumSize: const Size(120, 36),
//                       ),
//                       child: Text(
//                         sendingOpen
//                             ? "OPENING..."
//                             : awaitingClose
//                             ? "WAITING FOR CLOSE"
//                             : isOpen
//                             ? "OPENED"
//                             : "OPEN",
//                         style: const TextStyle(fontWeight: FontWeight.bold),
//                       ),
//                     ),
//                     const SizedBox(height: 4),
//                     Text(
//                       'Status : ${isOpen ? 'Open' : 'Closed'}',
//                       style: GoogleFonts.inter(
//                         fontSize: 12,
//                         color: Colors.black87,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),

//               CircleAvatar(
//                 radius: 7,
//                 backgroundColor: isOpen
//                     ? Colors.green
//                     : const Color(0xFFC72F25),
//               ),
//             ],
//           ),
//         ),

//         Row(
//           children: [
//             // Capacity
//             Expanded(
//               child: Container(
//                 height: 210,
//                 padding: const EdgeInsets.all(10),
//                 decoration: BoxDecoration(
//                   color: const Color(0xFFCBDCEB),
//                   borderRadius: BorderRadius.circular(20),
//                 ),
//                 child: Column(
//                   children: [
//                     Align(
//                       alignment: Alignment.centerRight,
//                       child: Container(
//                         padding: const EdgeInsets.all(3),
//                         decoration: BoxDecoration(
//                           color: Colors.white.withOpacity(0.33),
//                           borderRadius: BorderRadius.circular(11),
//                         ),
//                         child: SvgPicture.asset(
//                           'assets/icons/capacity.svg',
//                           width: 30,
//                           color: const Color(0xFF608BC1),
//                         ),
//                       ),
//                     ),
//                     const SizedBox(height: 10),
//                     Stack(
//                       alignment: Alignment.center,
//                       children: [
//                         SizedBox(
//                           height: 110,
//                           width: 110,
//                           child: CircularPercentIndicator(
//                             radius: 45,
//                             lineWidth: 7.0,
//                             percent: (maxValue == 0)
//                                 ? 0
//                                 : (currentValue / maxValue).clamp(0, 1),
//                             backgroundColor: Colors.white,
//                             progressColor: const Color(0xFF133E87),
//                             circularStrokeCap: CircularStrokeCap.round,
//                             center: Text(
//                               '${currentValue.toInt()} / ${maxValue.toInt()}',
//                               style: GoogleFonts.inter(
//                                 fontSize: 14,
//                                 fontWeight: FontWeight.w400,
//                                 color: const Color(0xFF608BC1),
//                               ),
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                     const Spacer(),
//                     Align(
//                       alignment: Alignment.bottomLeft,
//                       child: Text(
//                         'Capacity',
//                         style: GoogleFonts.inter(
//                           fontSize: 14,
//                           fontStyle: FontStyle.italic,
//                           fontWeight: FontWeight.w400,
//                           color: const Color(0xFF133E87),
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//             const SizedBox(width: 15),

//             // Document History จาก activation_logs
//             Expanded(
//               child: Container(
//                 height: 210,
//                 padding: const EdgeInsets.all(10),
//                 decoration: BoxDecoration(
//                   border: Border.all(color: const Color(0xFFCBDCEB)),
//                   borderRadius: BorderRadius.circular(20),
//                   color: Colors.white,
//                 ),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.stretch,
//                   children: [
//                     Align(
//                       alignment: Alignment.centerRight,
//                       child: Container(
//                         padding: const EdgeInsets.all(5),
//                         decoration: BoxDecoration(
//                           color: const Color(0xFFCBDCEB),
//                           borderRadius: BorderRadius.circular(11),
//                         ),
//                         child: SvgPicture.asset(
//                           'assets/icons/dochistory.svg',
//                           width: 25,
//                           color: const Color(0xFF608BC1),
//                         ),
//                       ),
//                     ),
//                     const SizedBox(height: 8),
//                     Row(
//                       children: [
//                         const SizedBox(width: 14),
//                         Expanded(
//                           child: Center(
//                             child: Text(
//                               'Date',
//                               style: GoogleFonts.inter(
//                                 fontWeight: FontWeight.bold,
//                                 fontSize: 14,
//                                 color: const Color(0xFF133E87),
//                               ),
//                             ),
//                           ),
//                         ),
//                         const SizedBox(width: 15),
//                         Expanded(
//                           child: Center(
//                             child: Text(
//                               'Time',
//                               style: GoogleFonts.inter(
//                                 fontWeight: FontWeight.bold,
//                                 fontSize: 14,
//                                 color: const Color(0xFF133E87),
//                               ),
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                     const Divider(height: 1, color: Color(0xFFCBDCEB)),
//                     Expanded(
//                       child: SingleChildScrollView(
//                         child: Table(
//                           columnWidths: const {
//                             0: FlexColumnWidth(1.5),
//                             1: FlexColumnWidth(1),
//                           },
//                           border: TableBorder(
//                             verticalInside: BorderSide(
//                               color: Colors.blue.shade100,
//                               width: 0.5,
//                             ),
//                           ),
//                           children: sensorLogs.take(3).map((entry) {
//                             final ts = entry['timestamp'] as DateTime;
//                             return TableRow(
//                               children: [
//                                 _buildDataCell(formatDate(ts)),
//                                 _buildDataCell(formatTime(ts)),
//                               ],
//                             );
//                           }).toList(),
//                         ),
//                       ),
//                     ),
//                     Align(
//                       alignment: Alignment.bottomRight,
//                       child: MouseRegion(
//                         cursor: SystemMouseCursors.click,
//                         child: GestureDetector(
//                           onTap: () {
//                             final mapped = sensorLogs
//                                 .map(
//                                   (e) => {
//                                     'timestamp': (e['timestamp'] as DateTime)
//                                         .toIso8601String(),
//                                   },
//                                 )
//                                 .toList();
//                             Navigator.push(
//                               context,
//                               MaterialPageRoute(
//                                 builder: (context) => DocumentHistoryScreen(
//                                   fromScreen: 'monitoring',
//                                   submissionData: mapped,
//                                 ),
//                               ),
//                             );
//                           },
//                           child: Text(
//                             'See all >',
//                             style: GoogleFonts.inter(
//                               fontSize: 10,
//                               fontStyle: FontStyle.italic,
//                               color: const Color(0xFF133E87),
//                               decoration: TextDecoration.underline,
//                             ),
//                           ),
//                         ),
//                       ),
//                     ),
//                     const SizedBox(height: 5),
//                     Align(
//                       alignment: Alignment.bottomLeft,
//                       child: Text(
//                         'Document History',
//                         style: GoogleFonts.inter(
//                           fontSize: 14,
//                           fontStyle: FontStyle.italic,
//                           fontWeight: FontWeight.w400,
//                           color: const Color(0xFF133E87),
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//           ],
//         ),

//         const SizedBox(height: 15),

//         // Submission details
//         Container(
//           height: 200,
//           padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
//           decoration: BoxDecoration(
//             color: const Color(0xFF133E87),
//             borderRadius: BorderRadius.circular(20),
//           ),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(
//                 'Submission details',
//                 style: GoogleFonts.inter(
//                   color: Colors.white,
//                   fontSize: 14,
//                   fontStyle: FontStyle.italic,
//                 ),
//               ),
//               const SizedBox(height: 10),
//               Row(
//                 children: [
//                   Expanded(
//                     child: Container(
//                       height: 40,
//                       padding: const EdgeInsets.symmetric(horizontal: 12),
//                       decoration: BoxDecoration(
//                         color: Colors.white.withOpacity(0.7),
//                         borderRadius: BorderRadius.circular(20),
//                       ),
//                       child: TextField(
//                         controller: _searchController,
//                         style: GoogleFonts.inter(fontSize: 13),
//                         textAlignVertical: TextAlignVertical.center,
//                         decoration: const InputDecoration(
//                           border: InputBorder.none,
//                           hintText: 'Search...',
//                           isCollapsed: true,
//                           contentPadding: EdgeInsets.symmetric(vertical: 10),
//                         ),
//                         onSubmitted: (_) => _onSearch(),
//                       ),
//                     ),
//                   ),
//                   const SizedBox(width: 10),
//                   GestureDetector(
//                     onTap: _onSearch,
//                     child: Container(
//                       padding: const EdgeInsets.all(5),
//                       decoration: const BoxDecoration(
//                         color: Color(0xFFCBDCEB),
//                         shape: BoxShape.circle,
//                       ),
//                       child: SvgPicture.asset(
//                         'assets/icons/search.svg',
//                         width: 30,
//                         height: 30,
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 12),

//               // list
//               scrollable
//                   ? SizedBox(
//                       height: 98,
//                       child: _buildScrollableList(scrollable),
//                     )
//                   : ConstrainedBox(
//                       constraints: const BoxConstraints(maxHeight: 98),
//                       child: _buildScrollableList(scrollable),
//                     ),
//             ],
//           ),
//         ),

//         const SizedBox(height: 24),

//         // Back
//         SizedBox(
//           width: double.infinity,
//           height: 45,
//           child: ElevatedButton(
//             onPressed: () {
//               Navigator.pushAndRemoveUntil(
//                 context,
//                 MaterialPageRoute(
//                   builder: (context) => const TeacherHomeScreen(),
//                 ),
//                 (route) => false,
//               );
//             },
//             style: ElevatedButton.styleFrom(
//               backgroundColor: const Color(0xFFCBDCEB),
//               shape: RoundedRectangleBorder(
//                 borderRadius: BorderRadius.circular(8),
//               ),
//               alignment: Alignment.centerLeft,
//               padding: const EdgeInsets.symmetric(horizontal: 20),
//             ),
//             child: Row(
//               children: [
//                 Transform.rotate(
//                   angle: 3.1416,
//                   child: SvgPicture.asset(
//                     'assets/icons/arrow_filled.svg',
//                     width: 16,
//                     height: 32,
//                     color: const Color(0xFF133E87),
//                   ),
//                 ),
//                 const SizedBox(width: 8),
//                 Text(
//                   'Return to Home Page',
//                   style: GoogleFonts.inter(
//                     fontSize: 14,
//                     fontStyle: FontStyle.italic,
//                     fontWeight: FontWeight.w600,
//                     color: const Color(0xFF133E87),
//                   ),
//                 ),
//                 const SizedBox(height: 40),
//               ],
//             ),
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildScrollableList(bool scrollable) {
//     final controller = scrollable
//         ? _submissionScrollControllerScrollable
//         : _submissionScrollControllerStatic;

//     if (filteredSubmissions.isEmpty) {
//       return Center(
//         child: Padding(
//           padding: const EdgeInsets.only(bottom: 10),
//           child: Text(
//             'Not found',
//             style: GoogleFonts.inter(fontSize: 13, color: Colors.white),
//           ),
//         ),
//       );
//     }

//     return ScrollbarTheme(
//       data: ScrollbarThemeData(
//         thumbColor: MaterialStateProperty.all(const Color(0xFF608BC1)),
//         radius: const Radius.circular(10),
//         thickness: MaterialStateProperty.all(4),
//       ),
//       child: Scrollbar(
//         controller: controller,
//         thumbVisibility: true,
//         child: ListView.builder(
//           controller: controller,
//           physics: const AlwaysScrollableScrollPhysics(),
//           itemCount: filteredSubmissions.length,
//           itemBuilder: (context, index) {
//             final data = filteredSubmissions[index];
//             final dt = data['timestamp'] as DateTime;
//             return GestureDetector(
//               onTap: () {
//                 Navigator.push(
//                   context,
//                   MaterialPageRoute(
//                     builder: (context) => SubmitDetailScreen(
//                       studentName: data['studentName'],
//                       studentId: data['studentId'],
//                       subject: data['subject'],
//                       dateSubmit: DateFormat('dd MMM yyyy, HH:mm').format(dt),
//                     ),
//                   ),
//                 );
//               },
//               child: Padding(
//                 padding: const EdgeInsets.only(right: 15, bottom: 10),
//                 child: Container(
//                   padding: const EdgeInsets.symmetric(
//                     horizontal: 12,
//                     vertical: 8,
//                   ),
//                   decoration: BoxDecoration(
//                     color: const Color(0xFFEFF3F9),
//                     borderRadius: BorderRadius.circular(10),
//                   ),
//                   child: Row(
//                     children: [
//                       Expanded(
//                         child: Text(
//                           data['studentName'],
//                           style: GoogleFonts.notoSansThai(
//                             fontSize: 12,
//                             color: const Color(0xFF133E87),
//                           ),
//                         ),
//                       ),
//                       Row(
//                         mainAxisSize: MainAxisSize.min,
//                         children: [
//                           Text(
//                             '|  ${formatDate(dt)} ${formatTime(dt)}',
//                             style: GoogleFonts.inter(
//                               fontSize: 10,
//                               color: const Color(0xFF133E87),
//                             ),
//                           ),
//                           const SizedBox(width: 0),
//                           Transform.rotate(
//                             angle: 1.5,
//                             child: SvgPicture.asset(
//                               'assets/icons/arrow_next.svg',
//                               width: 20,
//                               height: 20,
//                               color: const Color(0xFF133E87),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ],
//                   ),
//                 ),
//               ),
//             );
//           },
//         ),
//       ),
//     );
//   }

//   Widget _buildDataCell(String text) {
//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 1),
//       child: Center(
//         child: Text(
//           text,
//           style: GoogleFonts.inter(
//             fontSize: 10,
//             fontWeight: FontWeight.w300,
//             color: const Color(0xFF133E87),
//           ),
//         ),
//       ),
//     );
//   }
// }
