// import 'dart:io';
// import 'package:flutter/material.dart';
// import 'package:qr/qr.dart';
// import 'package:path_provider/path_provider.dart';
// import 'package:permission_handler/permission_handler.dart';
// import 'package:path/path.dart' as path;
// import 'package:flutter/foundation.dart' show kIsWeb;
// import 'dart:html' as html;
// import 'dart:typed_data';
// import 'package:url_launcher/url_launcher.dart';
// import 'package:app_links/app_links.dart';
// import 'FormPage_screen.dart';
// import 'package:qr_flutter/qr_flutter.dart'; 

// void main() {
//   runApp(MyApp());
// }

// class MyApp extends StatelessWidget {
//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(title: 'Generate QR Code as SVG', home: QRCodePage());
//   }
// }

// class QRCodePage extends StatefulWidget {
//   @override
//   _QRCodePageState createState() => _QRCodePageState();
// }

// class _QRCodePageState extends State<QRCodePage> {
//   final TextEditingController _idController = TextEditingController();
//   String? _svgCode;
//   String? _url;

// String generateUrl(String id) {
//   return 'myapp://form?id=$id'; // ✅ ให้แอปมือถือจัดการเปิด
// }

//   String generateQrSvg(String data) {
//     final qr = QrCode(4, QrErrorCorrectLevel.L);
//     qr.addData(data);
//     qr.make();

//     const int pixelSize = 10;
//     final int size = qr.moduleCount * pixelSize;

//     final StringBuffer buffer = StringBuffer();
//     buffer.writeln(
//       '<svg viewBox="0 0 $size $size" xmlns="http://www.w3.org/2000/svg">',
//     );
//     buffer.writeln('<rect width="100%" height="100%" fill="white"/>');

//     for (int x = 0; x < qr.moduleCount; x++) {
//       for (int y = 0; y < qr.moduleCount; y++) {
//         if (qr.isDark(y, x)) {
//           buffer.writeln(
//             '<rect x="${x * pixelSize}" y="${y * pixelSize}" '
//             'width="$pixelSize" height="$pixelSize" fill="black"/>',
//           );
//         }
//       }
//     }

//     buffer.writeln('</svg>');
//     return buffer.toString();
//   }

//   Future<void> saveSvgFile(String svgContent, String fileName) async {
//     try {
//       if (!kIsWeb && Platform.isAndroid) {
//         var status = await Permission.storage.request();
//         if (!status.isGranted) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(content: Text('ไม่ได้รับสิทธิ์ในการบันทึกไฟล์')),
//           );
//           return;
//         }
//       }

//       if (kIsWeb) {
//         // บน Web ให้ดาวน์โหลดไฟล์แทน (ใช้วิธีสร้างลิงก์ดาวน์โหลด)
//         final bytes = Uint8List.fromList(svgContent.codeUnits);
//         final blob = html.Blob([bytes], 'image/svg+xml');
//         final url = html.Url.createObjectUrlFromBlob(blob);
//         final anchor = html.document.createElement('a') as html.AnchorElement
//           ..href = url
//           ..download = fileName
//           ..style.display = 'none';
//         html.document.body!.append(anchor);
//         anchor.click();
//         anchor.remove();
//         html.Url.revokeObjectUrl(url);

//         ScaffoldMessenger.of(
//           context,
//         ).showSnackBar(SnackBar(content: Text('ดาวน์โหลดไฟล์เสร็จแล้ว')));
//       } else {
//         final directory = await getApplicationDocumentsDirectory();
//         final filePath = path.join(directory.path, fileName);
//         final file = File(filePath);

//         await file.writeAsString(svgContent);

//         ScaffoldMessenger.of(
//           context,
//         ).showSnackBar(SnackBar(content: Text('บันทึกไฟล์แล้วที่: $filePath')));
//       }
//     } catch (e) {
//       ScaffoldMessenger.of(
//         context,
//       ).showSnackBar(SnackBar(content: Text('เกิดข้อผิดพลาด: $e')));
//     }
//   }

//   void _launchURL(String url) async {
//     final uri = Uri.parse(url);
//     if (await canLaunchUrl(uri)) {
//       await launchUrl(uri);
//     } else {
//       ScaffoldMessenger.of(
//         context,
//       ).showSnackBar(SnackBar(content: Text('ไม่สามารถเปิดลิงก์ได้')));
//     }
//   }

//   @override
//   void initState() {
//     super.initState();
//     if (!kIsWeb) {
//       handleIncomingLinks();
//     }
//   }

//   void handleIncomingLinks() {
//     if (kIsWeb) return;

//     final appLinks = AppLinks();

//     appLinks.uriLinkStream.listen((Uri? uri) {
//       if (uri != null && uri.scheme == 'myapp') {
//         final id = uri.queryParameters['id'];
//         if (id != null && context.mounted) {
//           Navigator.push(
//             context,
//             MaterialPageRoute(builder: (_) => FormPage(id: id)),
//           );
//         }
//       }
//     });
//   }
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: Text('สร้าง QR Code .svg จากรหัสประจำตัว')),
//       body: Padding(

//   padding: EdgeInsets.all(16),
//   child: SingleChildScrollView(  // เพิ่มตรงนี้
//     child: Column(
//       crossAxisAlignment: CrossAxisAlignment.stretch,
//       children: [
//         TextField(
//           controller: _idController,
//           decoration: InputDecoration(labelText: 'กรุณาใส่รหัสประจำตัว'),
//         ),
//         SizedBox(height: 20),
//         ElevatedButton(
//           onPressed: () async {
//             final id = _idController.text.trim();
//             if (id.isEmpty) {
//               ScaffoldMessenger.of(context).showSnackBar(
//                 SnackBar(content: Text('กรุณาใส่รหัสประจำตัว')),
//               );
//               return;
//             }
//             final url = generateUrl(id);
//             final svg = generateQrSvg(url);

//             setState(() {
//               _url = url;
//               _svgCode = svg;
//             });
//           },
//           child: Text('สร้าง QR Code'),
//         ),
//         SizedBox(height: 20), 

// // ใน build() แทนแสดง SelectableText(_svgCode!) ด้วย
// if (_svgCode != null) ...[
//   GestureDetector(
//     onTap: () {
//       final id = _idController.text.trim();
//       // if (id.isNotEmpty) {
//       //   Navigator.push(
//       //     context,
//       //     MaterialPageRoute(builder: (_) => FormPage(id: id)),
//       //   );
//       // }
//     },
//     child: Text(
//       'URL: $_url',
//       style: TextStyle(
//         color: Colors.blue,
//         decoration: TextDecoration.underline,
//         fontSize: 16,
//       ),
//     ),
//   ),
//   SizedBox(height: 10),

//   // แสดง QR Code เป็นภาพ
//   Center(
//     child: QrImage(
//       data: _url ?? '',
//       size: 200,
//       backgroundColor: Colors.white,
//       errorCorrectionLevel: QrErrorCorrectLevel.L,
//     ),
//   ),

//   SizedBox(height: 20),
//   ElevatedButton(
//     onPressed: () async {
//       await saveSvgFile(
//         _svgCode!,
//         'qrcode_${_idController.text}.svg',
//       );
//     },
//     child: Text('บันทึกเป็นไฟล์ .svg'),
//   ),
// ],

//       ],
//     ),
//   ),
// ),

//     );
//   }
// } 