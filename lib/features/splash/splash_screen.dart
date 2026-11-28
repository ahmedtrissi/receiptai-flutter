import 'package:flutter/material.dart';
import 'package:receiptai_flutter/core/models/user.dart';
import 'package:receiptai_flutter/shared/navigation/main_navigation.dart';
import 'dart:math' as math;
import '../../core/constants/app_colors.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/api_service.dart';
import '../../core/constants/api_constants.dart';
import '../auth/login_screen.dart';
import '../auth/verify_email_screen.dart';
import '../dashboard/dashboard_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {

  // ── Animation controllers ────────────────────────────────────────
  late AnimationController _logoController;
  late AnimationController _pulseController;
  late AnimationController _progressController;
  late AnimationController _fadeController;

  // ── Animations ───────────────────────────────────────────────────
  late Animation<double> _logoScale;
  late Animation<double> _logoFade;
  late Animation<double> _pulse;
  late Animation<double> _progress;
  late Animation<double> _textFade;
  late Animation<Offset> _textSlide;
  late Animation<double> _screenFade;

  String _statusText = 'Initialisation...';

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _startSequence();
  }

  void _setupAnimations() {
    // Logo entrance — scale + fade in
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _logoScale = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.elasticOut),
    );
    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _logoController,
          curve: const Interval(0.0, 0.6, curve: Curves.easeIn)),
    );

    // Pulse ring animation — infinite
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
    _pulse = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOut),
    );

    // Progress bar
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _progress = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _progressController, curve: Curves.easeInOut),
    );

    // Text fade + slide up
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _textFade = Tween<double>(begin: 0.0, end: 1.0).animate(_fadeController);
    _textSlide = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _fadeController, curve: Curves.easeOut));

    // Screen fade out at the end
    _screenFade = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeIn),
    );
  }

  Future<void> _startSequence() async {
    // 1. Animate logo in
    await _logoController.forward();

    // 2. Fade in text
    _fadeController.forward();

    // 3. Start progress bar + check auth in parallel
    _progressController.forward();
    final destination = await _checkAuthStatus();

    // 4. Make sure progress reaches 100% before navigating
    await _progressController.forward();
    await Future.delayed(const Duration(milliseconds: 300));

    // 5. Navigate
    if (mounted) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, animation, __) => destination,
          transitionsBuilder: (_, animation, __, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 500),
        ),
      );
    }
  }

Future<Widget> _checkAuthStatus() async {
  try {
    final isLoggedIn = await AuthService.isLoggedIn();
    if (!isLoggedIn) {
      _updateStatus('Prêt !');
      return const LoginScreen();
    }
    _updateStatus('Vérification du compte...');
    final response = await ApiService.get(ApiConstants.me);
    final emailVerified = response.data['email_verified'] ?? false;
    final email  = response.data['user']['email']?.toString() ?? '';
    final user   = UserModel.fromJson(response.data['user']);
    _updateStatus('Prêt !');
    if (emailVerified) {
      return MainNavigation(user: user);
    } else {
      return VerifyEmailScreen(email: email);
    }
  } catch (_) {
    await AuthService.deleteToken();
    _updateStatus('Prêt !');
    return const LoginScreen();
  }
}

  void _updateStatus(String text) {
    if (mounted) setState(() => _statusText = text);
  }

  @override
  void dispose() {
    _logoController.dispose();
    _pulseController.dispose();
    _progressController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: Stack(
        children: [
          // ── Background gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.primaryDark,
                  const Color(0xFF0D2137),
                  AppColors.primaryDark,
                ],
              ),
            ),
          ),

          // ── Animated background circles (decorative)
          ...List.generate(3, (i) => _buildBackgroundCircle(i)),

          // ── Main content
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // ── Pulse ring + Logo
                AnimatedBuilder(
                  animation: Listenable.merge([
                    _logoController, _pulseController
                  ]),
                  builder: (_, __) {
                    return SizedBox(
                      width: 160,
                      height: 160,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Pulse ring
                          Opacity(
                            opacity: (1 - _pulse.value).clamp(0.0, 1.0),
                            child: Transform.scale(
                              scale: 0.6 + (_pulse.value * 0.8),
                              child: Container(
                                width: 140,
                                height: 140,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.accent.withOpacity(0.4),
                                    width: 2,
                                  ),
                                ),
                              ),
                            ),
                          ),

                          // Second pulse ring (offset)
                          Opacity(
                            opacity: ((1 - _pulse.value) * 0.5).clamp(0.0, 1.0),
                            child: Transform.scale(
                              scale: 0.5 + (_pulse.value * 1.1),
                              child: Container(
                                width: 140,
                                height: 140,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.primary.withOpacity(0.3),
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                          ),

                          // Logo container
                          FadeTransition(
                            opacity: _logoFade,
                            child: ScaleTransition(
                              scale: _logoScale,
                              child: Container(
                                width: 110,
                                height: 110,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      AppColors.primary,
                                      AppColors.primaryDark,
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primary.withOpacity(0.5),
                                      blurRadius: 30,
                                      spreadRadius: 5,
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.receipt_long,
                                  size: 52,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),

                const SizedBox(height: 32),

                // ── App name + tagline
                SlideTransition(
                  position: _textSlide,
                  child: FadeTransition(
                    opacity: _textFade,
                    child: Column(
                      children: [
                        const Text(
                          'ReceiptAI',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Vos dépenses, intelligentes.',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white.withOpacity(0.6),
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 60),

                // ── Progress bar
                FadeTransition(
                  opacity: _textFade,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 60),
                    child: Column(
                      children: [
                        AnimatedBuilder(
                          animation: _progressController,
                          builder: (_, __) {
                            return Column(
                              children: [
                                // Progress bar
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Stack(
                                    children: [
                                      // Background track
                                      Container(
                                        height: 4,
                                        color: Colors.white.withOpacity(0.1),
                                      ),
                                      // Animated fill
                                      FractionallySizedBox(
                                        widthFactor: _progress.value,
                                        child: Container(
                                          height: 4,
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                AppColors.accent,
                                                AppColors.primary,
                                              ],
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            boxShadow: [
                                              BoxShadow(
                                                color: AppColors.accent
                                                    .withOpacity(0.6),
                                                blurRadius: 8,
                                              )
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                // Status text
                                Text(
                                  _statusText,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.white.withOpacity(0.5),
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Version tag at the bottom
          Positioned(
            bottom: 32,
            left: 0,
            right: 0,
            child: FadeTransition(
              opacity: _textFade,
              child: Text(
                'v1.0.0 — Sprint 1',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.white.withOpacity(0.25),
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackgroundCircle(int index) {
    final sizes = [300.0, 200.0, 150.0];
    final opacities = [0.04, 0.03, 0.05];
    final positions = [
      const Offset(-80, -80),
      const Offset(250, 500),
      const Offset(280, 100),
    ];

    return Positioned(
      left: positions[index].dx,
      top: positions[index].dy,
      child: Container(
        width: sizes[index],
        height: sizes[index],
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withOpacity(opacities[index]),
            width: 1,
          ),
        ),
      ),
    );
  }
}