
import 'package:flutter/material.dart';
import 'package:photo_editor/presentation/home.dart';
import 'package:photo_editor/presentation/signin_screen.dart';
import 'package:photo_editor/presentation/signup_screen.dart';
import 'data/auth_service.dart';

class AppRouter {
  Route? generateRoute(RouteSettings settings) {
    final authService = AuthService();
    
    switch (settings.name) {
      case 'home':
        // Check if user is logged in
        if (authService.isLoggedIn) {
          return MaterialPageRoute(builder: (context) => const Home());
        } else {
          return MaterialPageRoute(builder: (context) => const SignInScreen());
        }
      case 'signin':
        return MaterialPageRoute(builder: (context) => const SignInScreen());
      case 'signup':
        return MaterialPageRoute(builder: (context) => const SignUpScreen());
      default:
        if (authService.isLoggedIn) {
          return MaterialPageRoute(builder: (context) => const Home());
        } else {
          return MaterialPageRoute(builder: (context) => const SignInScreen());
        }
    }
  }
}