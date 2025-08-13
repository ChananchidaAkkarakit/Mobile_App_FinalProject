import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'forget_password_screen.dart';
import 'package:mobile_app/feature/student/home/home_screen.dart';
import 'package:mobile_app/feature/teacher/home/home_screen.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final usernameController = TextEditingController();
    final passwordController = TextEditingController();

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
                width: double.infinity,
                height: 45,
                child: TextField(
                  controller: usernameController,
                  style: GoogleFonts.inter(fontSize: 15),
                  decoration: InputDecoration(
                    hintText: 'Username',
                    hintStyle: GoogleFonts.inter(),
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
                width: double.infinity,
                height: 45,
                child: TextField(
                  controller: passwordController,
                  obscureText: true,
                  style: GoogleFonts.inter(fontSize: 15),
                  decoration: InputDecoration(
                    hintText: 'Password',
                    hintStyle: GoogleFonts.inter(),
                    filled: true,
                    fillColor: const Color(0xFFCBDCEB),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                    ), //ปรับคำใน Textbox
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
                  onPressed: () {
                    final username = usernameController.text.trim();
                    if (username == "1") {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const TeacherHomeScreen(),
                        ),
                      );
                    } else if (username == "2") {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const StudentHomeScreen(),
                        ),
                      );
                    } else {
                      // ถ้าไม่ใช่ 1 หรือ 2
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text("Invalid Username"),
                          content: const Text(
                            "Please enter username... \n1 for Teacher. or 2 for Student.",
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text("OK"),
                            ),
                          ],
                        ),
                      );
                    }
                  },

                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF133E87),
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                  ),
                  child: Text(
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
                    Text(
                      'Forget Password ? ',
                      style: GoogleFonts.inter(fontSize: 13),
                    ),
                    MouseRegion(
                      cursor: SystemMouseCursors
                          .click, // เปลี่ยน cursor เป็น pointer
                      child: GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const ForgetPasswordScreen(),
                            ),
                          );
                          print('Click here tapped!');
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
