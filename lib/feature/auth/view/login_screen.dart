import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_app/services/db_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'forget_password_screen.dart';
import 'package:mobile_app/feature/student/home/home_screen.dart';
import 'package:mobile_app/feature/teacher/home/home_screen.dart';

// ⭐ Supabase
import 'package:supabase_flutter/supabase_flutter.dart';
final supabase = Supabase.instance.client;

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final usernameController = TextEditingController();
  final passwordController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    usernameController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  /* ----------------------------------------------------------
      ⭐ Insert Login Log → login_logs (เหมือนเว็บ)
  ----------------------------------------------------------- */
/* ==========================================================
   ⭐ Insert Login Log → ใช้ user.userId เป็นตัวอ้างอิงเหมือนเว็บ
========================================================== */
Future<void> insertLoginLog({
  required String userId,  // u010
  required String role,    // teacher / student
  required bool success,
}) async {
  try {
    await supabase.from("login_logs").insert({
      "auth_user_id": userId,   // FK → public.users.user_id
      "user_id": userId,
      "role": role,
      "action": "login",
      "success": success,
    });

    debugPrint("✅ Login log inserted (mobile)");
  } catch (e) {
    debugPrint("❌ Insert login log failed: $e");
  }
}


  /* ----------------------------------------------------------
      ⭐ MAIN LOGIN
  ----------------------------------------------------------- */
  Future<void> _onLogin() async {
  final id = usernameController.text.trim();  // teacher_id หรือ student_id
  final password = passwordController.text;

  if (id.isEmpty || password.isEmpty) {
    showDialog(
      context: context,
      builder: (_) => const AlertDialog(
        title: Text('กรอกข้อมูลไม่ครบ'),
        content: Text('กรุณากรอกไอดี และรหัสผ่าน'),
      ),
    );
    return;
  }

  FocusManager.instance.primaryFocus?.unfocus();
  setState(() => _submitting = true);

  try {
    final user = await DbAuth.loginWithIdAndPassword(id, password);

    if (!mounted) return;
    setState(() => _submitting = false);

    /* ---------- ❌ LOGIN FAIL ---------- */
    if (user == null) {
      await insertLoginLog(
        userId: id,    // log id ที่พิมพ์เข้ามาเลย
        role: "unknown",
        success: false,
      );

      showDialog(
        context: context,
        builder: (_) => const AlertDialog(
          title: Text('เข้าสู่ระบบไม่สำเร็จ'),
          content: Text('ข้อมูลเข้าระบบไม่ถูกต้อง'),
        ),
      );
      return;
    }

    /* ---------- 🟦 Determine Role ---------- */
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    final role = user.role ??
        (user.teacherId != null
            ? "teacher"
            : user.studentId != null
                ? "student"
                : "unknown");

    await prefs.setString("role", role);
    await prefs.setString("user_id", user.userId!);

    if (user.teacherId != null) {
      await prefs.setString("teacher_id", user.teacherId!);
    }
    if (user.studentId != null) {
      await prefs.setString("student_id", user.studentId!);
    }
    if (user.nameThai != null) {
      await prefs.setString("name_thai", user.nameThai!);
    }
    if (user.email != null) {
      await prefs.setString("email", user.email!);
    }

    /* ---------- 🟩 Log Success ---------- */
    await insertLoginLog(
      userId: user.userId!, // << เหมือน admin
      role: role,
      success: true,
    );

    /* ---------- 🟦 Navigate ---------- */
    if (role == "teacher") {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const TeacherHomeScreen()),
        (_) => false,
      );
    } else if (role == "student") {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const StudentHomeScreen()),
        (_) => false,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ยังไม่รองรับ role นี้')),
      );
    }
  } catch (e) {
    if (!mounted) return;
    setState(() => _submitting = false);

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Login error'),
        content: Text(e.toString()),
      ),
    );
  }
}


  /* ----------------------------------------------------------
      UI
  ----------------------------------------------------------- */
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'DropPoint.',
                style: GoogleFonts.inter(
                  fontStyle: FontStyle.italic,
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFF133E87),
                ),
              ),
              const SizedBox(height: 15),
              Text(
                'Log in on DropPoint',
                style: GoogleFonts.inter(fontSize: 16, color: Colors.black54),
              ),
              const SizedBox(height: 30),

              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.asset(
                  'assets/images/login_banner.png',
                  height: 167,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 40),

              SizedBox(
                height: 45,
                child: TextField(
                  controller: usernameController,
                  style: GoogleFonts.inter(fontSize: 15),
                  decoration: InputDecoration(
                    hintText: 'TeacherID/StudentID',
                    filled: true,
                    fillColor: const Color(0xFFCBDCEB),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(26),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              SizedBox(
                height: 45,
                child: TextField(
                  controller: passwordController,
                  obscureText: true,
                  style: GoogleFonts.inter(fontSize: 15),
                  decoration: InputDecoration(
                    hintText: 'Password',
                    filled: true,
                    fillColor: const Color(0xFFCBDCEB),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(26),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 15),

              SizedBox(
                width: double.infinity,
                height: 45,
                child: ElevatedButton(
                  onPressed: _submitting ? null : _onLogin,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF133E87),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                  ),
                  child: _submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          'Log in',
                          style: GoogleFonts.inter(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 15),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Text('Forget Password ? ', style: GoogleFonts.inter(fontSize: 13)),
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ForgetPasswordScreen()),
                        );
                      },
                      child: Text(
                        'Click here!',
                        style: GoogleFonts.inter(
                          color: const Color(0xFF1A3E80),
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
