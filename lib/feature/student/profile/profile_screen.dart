// lib/feature/student/profile/profile_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_app/feature/student/home/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mobile_app/feature/auth/view/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  File? _profileImage;

  // state ที่ใช้แสดง (คง layout เดิม)
  String name = '-';
  String email = '-';
  String faculty = '-';
  String mobile = '-';
  String location = '-';
  String job = '-';
  String department = '-';
  String address = '-';

  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadFromDb();
  }

  Future<void> _loadFromDb() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final role = prefs.getString('role');
      final studentId = prefs.getString('student_id');

      // ถ้าไม่ได้เป็น student หรือไม่พบ student_id -> กลับไป login
      if (role != 'student' || studentId == null || studentId.isEmpty) {
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (_) => false,
        );
        return;
      }

      // ✅ ดึงเฉพาะคอลัมน์ที่มีจริงในตาราง users: name_thai, email, tel
      final row = await Supabase.instance.client
          .from('users')
          .select('name_eng, email, tel')
          .eq('student_id', studentId)
          .maybeSingle();

      if (row != null) {
        name   = (row['name_eng'] as String?)?.trim().isNotEmpty == true ? row['name_eng'] : name;
        email  = (row['email'] as String?)?.trim().isNotEmpty == true ? row['email'] : email;
        mobile = (row['tel'] as String?)?.trim().isNotEmpty == true ? row['tel'] : mobile;

        // ✅ faculty ตามที่ต้องการ
        faculty = 'Computer Engineering';

        // ฟิลด์อื่นๆ ไม่มีใน schema -> คงค่าเดิม/เครื่องหมาย '-'
        job        = job.isNotEmpty ? job : 'Student';
        location   = location;
        department = 'Computer Engineering';
        address    = address;
      }
    } catch (e) {
      debugPrint('student profile load error: $e');
    } finally {
      if (mounted) setState(() => loading = false);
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

  @override
  Widget build(BuildContext context) {
    // ไม่เปลี่ยน layout — แค่โชว์โหลดตอนกำลังดึง DB
    if (loading) {
      return const Scaffold(
        body: SafeArea(child: Center(child: CircularProgressIndicator())),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFFFEF9),
      body: SafeArea(
        child: Column(
          children: [
            // ส่วนหัว Profile (เดิม)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Text('Profile',
                      style: GoogleFonts.inter(
                        fontSize: 32,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF133E87),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // กล้อง + ข้อมูล (เดิม)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onTap: () => _onCameraTap(context),
                        child: _profileImage != null
                            ? Container(
                                width: 75, height: 75,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  image: DecorationImage(image: FileImage(_profileImage!), fit: BoxFit.cover),
                                ),
                              )
                            : Container(
                                width: 75, height: 75,
                                decoration: const BoxDecoration(color: Color(0xFFE2E2E2), shape: BoxShape.circle),
                                child: Center(
                                  child: SvgPicture.asset('assets/icons/camera_add.svg', width: 35, height: 35, color: const Color(0xFF133E87)),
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
                              Text(name,
                                style: GoogleFonts.inter(
                                  fontSize: 16,
                                  fontStyle: FontStyle.italic,
                                  fontWeight: FontWeight.w900,
                                  color: const Color(0xFF608BC1),
                                ),
                              ),
                              const SizedBox(height: 0),
                              Text(email,
                                style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF000000)),
                              ),
                              const SizedBox(height: 2),
                              Text(faculty,
                                style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF000000)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 30),

                  // การ์ดสถานะ (คงเดิม — ยังเป็น static text)
                  SizedBox(
                    width: double.infinity,
                    height: 102,
                    child: Container(
                      padding: const EdgeInsets.only(left: 20),
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBDCEB).withOpacity(0.4),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFF447BC4), width: 1),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            children: [
                              SvgPicture.asset('assets/icons/check_circle.svg', width: 21, height: 21, color: const Color(0xFF28A745)),
                              const SizedBox(width: 6),
                              Text('Available • Free on Feb 10',
                                style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.black87),
                              ),
                            ],
                          ),
                          Text('       Work hours: 11:00 PM - 8:00 AM',
                            style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w400, color: Colors.black87),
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
                              Text('1:00 PM - Your local time',
                                style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w400, color: Colors.black87),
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
                    child: Text('Contact information',
                      style: TextStyle(fontSize: 15, fontStyle: FontStyle.italic, fontWeight: FontWeight.w900, color: Color(0xFF565656)),
                    ),
                  ),
                ],
              ),
            ),

            // รายละเอียด (เดิม)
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

            // ปุ่มกลับหน้า Home (เดิม)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 16),
              child: SizedBox(
                width: double.infinity,
                height: 45,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const StudentHomeScreen()),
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
                      Text('Return to Home Page',
                        style: GoogleFonts.inter(fontSize: 14, fontStyle: FontStyle.italic, fontWeight: FontWeight.w600, color: const Color(0xFF133E87)),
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
