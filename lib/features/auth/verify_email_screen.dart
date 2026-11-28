import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/api_constants.dart';
import '../../core/services/api_service.dart';
import '../../core/services/auth_service.dart';
import '../../features/dashboard/dashboard_screen.dart';
import 'login_screen.dart';
import '../../core/models/user.dart';
import '../../shared/navigation/main_navigation.dart';

class VerifyEmailScreen extends StatefulWidget {
  final String email;
  const VerifyEmailScreen({super.key, required this.email});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  bool _loading  = false;
  bool _checking = false;
  String? _message;
  bool _isError  = false;

  Future<void> _resendEmail() async {
    setState(() { _loading = true; _message = null; });
    try {
      final res = await ApiService.post(ApiConstants.resendVerification);
      setState(() {
        _message = res.data['message'];
        _isError = false;
      });
    } on DioException catch (e) {
      setState(() {
        _message = e.response?.data?['message'] ?? 'Erreur lors de l\'envoi.';
        _isError = true;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

 Future<void> _checkVerification() async {
  setState(() { _checking = true; _message = null; });
  try {
    final response = await ApiService.get(ApiConstants.me);
    final verified = response.data['email_verified'] ?? false;

    if (verified) {
      final user = UserModel.fromJson(response.data['user']); // ← parse user
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => MainNavigation(user: user)), // ← MainNavigation
        (_) => false,
      );
    } else {
      setState(() {
        _message = 'Email pas encore vérifié. Vérifiez votre boîte mail.';
        _isError = true;
      });
    }
  } catch (_) {
    setState(() {
      _message = 'Erreur de connexion.';
      _isError = true;
    });
  } finally {
    if (mounted) setState(() => _checking = false);
  }
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Vérification email'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () async {
            await AuthService.deleteToken();
            if (!context.mounted) return;
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (_) => false,
            );
          },
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Icon
            Container(
              width: 100, height: 100,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.mark_email_unread_outlined,
                  size: 52, color: AppColors.primary),
            ),
            const SizedBox(height: 28),

            const Text('Vérifiez votre email',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),

            Text(
              'Un email de vérification a été envoyé à\n${widget.email}\n\nCliquez sur le lien dans l\'email puis revenez ici.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 32),

            // Message banner
            if (_message != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: (_isError ? AppColors.danger : AppColors.success)
                      .withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: (_isError ? AppColors.danger : AppColors.success)
                        .withOpacity(0.3),
                  ),
                ),
                child: Row(children: [
                  Icon(
                    _isError ? Icons.error_outline : Icons.check_circle_outline,
                    color: _isError ? AppColors.danger : AppColors.success,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(_message!,
                      style: TextStyle(
                        color: _isError ? AppColors.danger : AppColors.success,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 20),
            ],

            // Check verification button
            ElevatedButton.icon(
              onPressed: _checking ? null : _checkVerification,
              icon: _checking
                  ? const SizedBox(
                      width: 18, height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : const Icon(Icons.check_circle_outline),
              label: const Text('J\'ai vérifié mon email'),
            ),
            const SizedBox(height: 12),

            // Resend button
            OutlinedButton.icon(
              onPressed: _loading ? null : _resendEmail,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                side: const BorderSide(color: AppColors.primary),
              ),
              icon: _loading
                  ? const SizedBox(
                      width: 18, height: 18,
                      child: CircularProgressIndicator(
                          color: AppColors.primary, strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh, color: AppColors.primary),
              label: const Text('Renvoyer l\'email',
                style: TextStyle(color: AppColors.primary)),
            ),
          ],
        ),
      ),
    );
  }
}