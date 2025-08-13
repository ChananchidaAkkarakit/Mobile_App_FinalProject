import 'package:flutter/material.dart';
import '../feature/auth/view/login_screen.dart';
import '../feature/student/home/home_screen.dart';

final Map<String, WidgetBuilder> appRoutes = {
  '/': (context) => const LoginScreen(),
  '/notification': (context) => const StudentHomeScreen(),  
};
