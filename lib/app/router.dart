import 'package:flutter/material.dart';
import '../feature/auth/view/login_screen.dart';
import '../feature/student/home/home_screen.dart';      // เปลี่ยนตาม path จริง
// เพิ่มหน้าครูถ้าต้อง
// import '../feature/teacher/home/teacher_home_screen.dart';

final Map<String, WidgetBuilder> appRoutes = {
  '/': (context) => const LoginScreen(),
  '/notification': (context) => const StudentHomeScreen(),
  // '/teacher': (context) => const TeacherHomeScreen(),
};
