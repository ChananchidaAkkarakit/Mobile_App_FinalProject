import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_app/feature/teacher/home/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile_app/data/repo/teacher_profile_repo.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ProfileScreen.dart (เฉพาะฝั่งอาจารย์)
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  File? _profileImage;

  // state โปรไฟล์
  String name = '-';
  String email = '-';         // แค่ไว้แสดง (ถ้ามี)
  String faculty = '-';
  String mobile = '-';
  String location = '-';
  String job = '-';
  String department = '-';
  String address = '-';

  String cupboardId = '-';
  String slotId = '-';
  DateTime? lastUpdate;

  String? teacherId;          // << มาจาก SharedPreferences เท่านั้น
  bool loading = true;

  final _repo = TeacherProfileRepo();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // 1) ดึงตัวตนจาก SharedPreferences ที่เซ็ตตอน login
      final role = prefs.getString('role');           // 'teacher' | 'student'
      teacherId = prefs.getString('teacher_id');      // เซ็ตตอน login แล้ว

      // ถ้าไม่ใช่อาจารย์ ก็แจ้งเลย
      if (role != 'teacher') {
        if (!mounted) return;
        setState(() => loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('บัญชีนี้ไม่ใช่อาจารย์')),
        );
        return;
      }

      // ถ้ายังไม่มี teacher_id → บอกให้กลับไปล็อกอินใหม่
      if (teacherId == null || teacherId!.isEmpty) {
        if (!mounted) return;
        setState(() => loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ไม่พบ teacher_id ของผู้ใช้ กรุณาเข้าสู่ระบบใหม่')),
        );
        return;
      }

      // (ถ้าอยากกันพลาด) cache ชื่อที่ได้จาก login มา render ก่อน
      name = prefs.getString('name_thai') ?? name;
      email = prefs.getString('email') ?? email;

      // 2) โหลดโปรไฟล์ตาม teacher_id
      final p = await _repo.fetchByTeacherId(teacherId!);
      name       = p.name;
      email      = p.email;        // ถ้าไม่ใช้ก็ปล่อย '-'
      faculty    = p.faculty;
      mobile     = p.mobile;
      location   = p.location;
      job        = p.job;
      department = p.department;
      address    = p.address;

      // 3) โหลดช่อง/ตู้
      await _loadSlotAndLastUpdate();

      if (!mounted) return;
      setState(() => loading = false);
    } catch (e) {
      debugPrint('load profile error: $e');
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  Future<void> _loadSlotAndLastUpdate() async {
    if (teacherId == null || teacherId!.isEmpty) {
      setState(() {
        slotId = '-';
        cupboardId = '-';
        lastUpdate = null;
      });
      return;
    }
    try {
      final sb = Supabase.instance.client;
      final row = await sb
          .from('slots')
          .select('slot_id, cupboard_id, last_sensor_at, last_seen_at, created_at')
          .eq('teacher_id', teacherId!)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (row == null) {
        setState(() {
          slotId = '-';
          cupboardId = '-';
          lastUpdate = null;
        });
        return;
      }

      slotId = (row['slot_id'] as String?) ?? '-';
      cupboardId = (row['cupboard_id'] as String?) ?? '-';

      DateTime? pickFirst(List<String?> xs) {
        for (final s in xs) {
          if (s != null && s.isNotEmpty) return DateTime.parse(s);
        }
        return null;
      }
      lastUpdate = pickFirst([
        row['last_sensor_at'] as String?,
        row['last_seen_at'] as String?,
        row['created_at'] as String?,
      ]);

      if (cupboardId == '-' || cupboardId.isEmpty) {
        final qr = await sb
            .from('qrcodes')
            .select('cupboard_id')
            .eq('slot_id', slotId)
            .order('updated_at', ascending: false)
            .limit(1)
            .maybeSingle();
        cupboardId = (qr?['cupboard_id'] as String?) ?? '-';
      }

      setState(() {});
    } catch (e, st) {
      debugPrint('load slot & lastUpdate error: $e\n$st');
      setState(() {
        slotId = '-';
        cupboardId = '-';
        lastUpdate = null;
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: source);
    if (image != null) {
      setState(() {
        _profileImage = File(image.path);
      });
    }
  }

  void _onCameraTap(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: SvgPicture.asset('assets/icons/take_photo.svg', width: 24, height: 24, color: Colors.black),
                title: Text('Take photo', style: GoogleFonts.inter(fontSize: 15, color: Colors.black)),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: SvgPicture.asset('assets/icons/select_photo.svg', width: 24, height: 24, color: Colors.black),
                title: Text('Select form gallery', style: GoogleFonts.inter(fontSize: 15, color: Colors.black)),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              if (_profileImage != null)
                ListTile(
                  leading: SvgPicture.asset('assets/icons/bin.svg', width: 24, height: 24, color: const Color(0xFFC72F25)),
                  title: Text('Delete photo', style: GoogleFonts.inter(fontSize: 15, color: const Color(0xFFC72F25))),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() => _profileImage = null);
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  String _tzOffsetString(Duration o) {
    final sign = o.isNegative ? '-' : '+';
    final h = o.inHours.abs().toString().padLeft(2, '0');
    return 'GMT$sign$h';
  }

  String _formatWithTz(DateTime? dt) {
    if (dt == null) return '-';
    final local = dt.toLocal();
    final hhmm = DateFormat('HH:mm').format(local);
    final tz = _tzOffsetString(local.timeZoneOffset);
    return '$hhmm ($tz)';
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Text(
                      'Profile',
                      style: GoogleFonts.inter(
                        fontSize: 32,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF133E87),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // รูป + ข้อมูลย่อ
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onTap: () => _onCameraTap(context),
                        child: _profileImage != null
                            ? Container(
                                width: 75,
                                height: 75,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  image: DecorationImage(
                                    image: FileImage(_profileImage!),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              )
                            : Container(
                                width: 75,
                                height: 75,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFE2E2E2),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: SvgPicture.asset(
                                    'assets/icons/camera_add.svg',
                                    width: 35,
                                    height: 35,
                                    color: const Color(0xFF133E87),
                                  ),
                                ),
                              ),
                      ),
                      const SizedBox(width: 16),
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                style: GoogleFonts.inter(
                                  fontSize: 16,
                                  fontStyle: FontStyle.italic,
                                  fontWeight: FontWeight.w900,
                                  color: const Color(0xFF608BC1),
                                ),
                              ),
                              const SizedBox(height: 0),
                              Text(
                                email,
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF000000),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                department == '-' ? '-' : department,
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF000000),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 30),
                  SizedBox(
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: const Color(0xFFCBDCEB).withOpacity(0.4),
                          width: 1,
                        ),
                      ),
                    ),
                  ),

                  // การ์ดสถานะ
                  SizedBox(
                    width: double.infinity,
                    height: 102,
                    child: Container(
                      padding: const EdgeInsets.only(left: 20),
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBDCEB).withOpacity(0.4),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: const Color(0xFF447BC4),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            children: [
                              SvgPicture.asset(
                                'assets/icons/check_circle.svg',
                                width: 21,
                                height: 21,
                                color: const Color(0xFF28A745),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Cupboard: $cupboardId • Slot: $slotId',
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            '       Last updated time: ${_formatWithTz(lastUpdate)}',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Padding(
                            padding: EdgeInsets.only(right: 20),
                            child: Divider(color: Color(0xFFCBDCEB), thickness: 2),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              SvgPicture.asset('assets/icons/clock.svg', width: 18, height: 18, color: Colors.black),
                              const SizedBox(width: 6),
                              Text(
                                'Local time: ${_formatWithTz(DateTime.now())}',
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 15),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 5),
                    child: Text(
                      'Contact information',
                      style: TextStyle(
                        fontSize: 15,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF565656),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // รายละเอียด
            Expanded(
              child: ScrollbarTheme(
                data: ScrollbarThemeData(
                  thumbColor: MaterialStateProperty.all(const Color(0xFFCBDCEB).withOpacity(0.5)),
                  trackColor: MaterialStateProperty.all(Colors.blue.shade100),
                  thickness: MaterialStateProperty.all(4),
                  radius: const Radius.circular(5),
                ),
                child: Padding(
                  padding: const EdgeInsets.only(right: 35),
                  child: Scrollbar(
                    thumbVisibility: true,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 25),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _infoRow('Email', email, 'assets/icons/letter.svg'),
                          const SizedBox(height: 10),
                          _infoRow('Mobile', mobile, 'assets/icons/phone_calling.svg'),
                          const SizedBox(height: 10),
                          _infoRow('Location', location, 'assets/icons/location.svg'),
                          const SizedBox(height: 10),
                          _infoRow('Job Title', job, 'assets/icons/job_title.svg'),
                          const SizedBox(height: 10),
                          _infoRow('Department', department, 'assets/icons/department.svg'),
                          const SizedBox(height: 10),
                          _infoRow('Business Address', address, 'assets/icons/location.svg'),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // ปุ่มกลับหน้า Home
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 16),
              child: SizedBox(
                width: double.infinity,
                height: 45,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (context) => TeacherHomeScreen()),
                      (route) => false,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFCBDCEB),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                  ),
                  child: Row(
                    children: [
                      Transform.rotate(
                        angle: 3.1416,
                        child: SvgPicture.asset('assets/icons/arrow_filled.svg', width: 16, height: 32, color: const Color(0xFF133E87)),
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
    );
  }

  Widget _infoRow(String label, String value, String iconAsset) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SvgPicture.asset(iconAsset, width: 20, height: 20, color: Colors.black),
          const SizedBox(width: 15),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              Text(value.isEmpty ? '-' : value, style: const TextStyle(fontSize: 13, color: Colors.black87)),
            ],
          ),
        ],
      ),
    );
  }
}
