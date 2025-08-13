import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:qr_code_scanner/qr_code_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:mobile_app/feature/student/home/home_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mobile_app/feature/student/qrcode_from/FormPage_screen.dart';

class TurnInScreen extends StatefulWidget {
  final String? errorMessage; // ✅ เพิ่มตรงนี้

  const TurnInScreen({Key? key, this.errorMessage}) : super(key: key);

  @override
  State<TurnInScreen> createState() => _TurnInScreenState();
}

class _TurnInScreenState extends State<TurnInScreen>
    with WidgetsBindingObserver {
  final GlobalKey qrKey = GlobalKey(debugLabel: 'QR');
  QRViewController? controller;
  String? qrText;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _requestCameraPermission();

    // แสดง Alert ถ้ามี errorMessage
    if (widget.errorMessage != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('ข้อผิดพลาด'),
            content: Text(widget.errorMessage!),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('ตกลง'),
              ),
            ],
          ),
        );
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this); // ลบ observer
    controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (controller != null) {
      if (state == AppLifecycleState.paused) {
        controller!.pauseCamera();
      } else if (state == AppLifecycleState.resumed) {
        controller!.resumeCamera();
      }
    }
  }

  Future<void> _requestCameraPermission() async {
    var status = await Permission.camera.status;
    if (!status.isGranted) {
      await Permission.camera.request();
    }
  }

  void _onQRViewCreated(QRViewController controller) {
    this.controller = controller;
    controller.scannedDataStream.listen((scanData) {
      if (qrText == null) {
        setState(() {
          qrText = scanData.code;
        });

        controller.pauseCamera();

        final scanned = qrText!;

        // ✅ แปลงเป็น URI แล้วดึง id จาก query parameters
        final uri = Uri.tryParse(scanned);
        final id = uri?.queryParameters['id'];

        if (id != null) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => FormPage(id: id)),
          ).then((_) {
            controller.resumeCamera();
            setState(() => qrText = null);
          });
        } else {
          // fallback: ถ้าไม่ใช่ลิงก์ query ก็ใช้ค่าดิบตรง ๆ (เช่น QR เขียนแค่ "01")
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => FormPage(id: scanned)),
          ).then((_) {
            controller.resumeCamera();
            setState(() => qrText = null);
          });
        }
      }
    });
  }

  // Future<void> _launchURL(String url) async {
  //   if (!url.startsWith('http://') && !url.startsWith('https://')) {
  //     url = 'https://$url';
  //   }

  //   final Uri uri = Uri.parse(url);
  //   if (await canLaunchUrl(uri)) {
  //     try {
  //       bool launched = await launchUrl(
  //         uri,
  //         mode: LaunchMode.externalApplication,
  //       );
  //       if (!launched) {
  //         if (!await launchUrl(uri, mode: LaunchMode.platformDefault)) {
  //           ScaffoldMessenger.of(context).showSnackBar(
  //             SnackBar(content: Text('ไม่สามารถเปิดลิงก์ได้: $url')),
  //           );
  //         }
  //       }
  //     } catch (e) {
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         SnackBar(content: Text('เกิดข้อผิดพลาดในการเปิดลิงก์: $e')),
  //       );
  //     }
  //   } else {
  //     ScaffoldMessenger.of(
  //       context,
  //     ).showSnackBar(SnackBar(content: Text('ไม่รองรับ URL: $url')));
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(top: 60, left: 25, right: 25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Text(
                  'Scan QR code',
                  style: GoogleFonts.inter(
                    fontSize: 32,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF133E87),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 30),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Text(
                    'Place the QR code properly inside the area\nScanning will start automatically',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF608BC1),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 50),

              Center(
                child: SizedBox(
                  width: 270,
                  height: 270,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      QRView( 
                        key: qrKey,
                        onQRViewCreated: _onQRViewCreated,
                        overlay: QrScannerOverlayShape(
                          borderColor: Colors.transparent,
                          borderRadius: 0,
                          borderLength: 0,
                          borderWidth: 0,
                          cutOutSize: 250,
                          overlayColor: Colors.transparent,
                        ),
                      ),

                      // วาง SVG กรอบไว้ตรงกลาง
                      SizedBox(
                        width: 450,
                        height: 450,
                        child: SvgPicture.string(
                          '''
          <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">
            <path fill="none" stroke="#133E87" stroke-linecap="round" stroke-linejoin="round" stroke-width="0.4" d="M4 8V6a2 2 0 0 1 2-2h2M4 16v2a2 2 0 0 0 2 2h2m8-16h2a2 2 0 0 1 2 2v2m-4 12h2a2 2 0 0 0 2-2v-2M7 12h10" />
          </svg>
          ''',
                          color: const Color(0xFFCBDCEB),
                          fit: BoxFit.contain,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                flex: 1,
                child: Center(
                  child: qrText != null
                      ? Text(
                          'Result: $qrText',
                          style: GoogleFonts.inter(fontSize: 16),
                        )
                      : Text(
                          'Scan a QR code',
                          style: GoogleFonts.inter(fontSize: 16),
                        ),
                ),
              ),
              SizedBox(
                width: double.infinity,
                height: 40,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const StudentHomeScreen(),
                      ),
                      (route) => false,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFCBDCEB),
                    minimumSize: const Size(380, 50),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.centerLeft,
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
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
