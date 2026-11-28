import 'package:flutter/material.dart';
import 'core/constants/app_theme.dart';
import 'core/models/user.dart';
import 'core/services/auth_service.dart';
import 'core/services/api_service.dart';
import 'core/constants/api_constants.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/verify_email_screen.dart';
import 'features/splash/splash_screen.dart';
import 'shared/navigation/main_navigation.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ReceiptAIApp());
}

class ReceiptAIApp extends StatelessWidget {
  const ReceiptAIApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ReceiptAI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const SplashScreen(),
    );
  }
}