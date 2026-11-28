import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/api_constants.dart';
import '../../core/constants/app_avatars.dart';
import '../../core/models/user.dart';
import '../../core/services/api_service.dart';
import '../../core/services/auth_service.dart';
import '../auth/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  final UserModel user;
  final Function(UserModel) onUserUpdated;

  const ProfileScreen({
    super.key,
    required this.user,
    required this.onUserUpdated,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late UserModel _user;

  @override
  void initState() {
    super.initState();
    _user = widget.user;
  }

  Future<void> _logout() async {
    try { await ApiService.post(ApiConstants.logout); } catch (_) {}
    await AuthService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Future<void> _cancelEmailChange() async {
    try {
      final response = await ApiService.delete(ApiConstants.cancelEmailChange);
      final updated = UserModel.fromJson(response.data['user']);
      setState(() => _user = updated);
      widget.onUserUpdated(updated);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Changement d\'email annulé.'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (_) {}
  }

  void _showEditProfile() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditProfileSheet(
        user: _user,
        onSaved: (updated) {
          setState(() => _user = updated);
          widget.onUserUpdated(updated);
        },
        onEmailPending: (pendingEmail, updatedUser) {
          setState(() => _user = updatedUser);
          widget.onUserUpdated(updatedUser);
          // Open the email pending sheet
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            isDismissible: false,
            enableDrag: false,
            backgroundColor: Colors.transparent,
            builder: (_) => _EmailPendingSheet(
              pendingEmail: pendingEmail,
              onLogout: _logout,
            ),
          );
        },
      ),
    );
  }

  void _showAvatarPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AvatarPickerSheet(
        currentKey: _user.avatar,
        onSelected: (key) async {
          try {
            final response = await ApiService.put(
              ApiConstants.profile,
              data: {'avatar': key},
            );
            final updated = UserModel.fromJson(response.data['user']);
            setState(() => _user = updated);
            widget.onUserUpdated(updated);
          } catch (_) {}
        },
      ),
    );
  }

  void _showChangePassword() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _ChangePasswordSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              // ── Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                decoration: const BoxDecoration(
                  color: AppColors.primaryDark,
                  borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(28)),
                ),
                child: Column(
                  children: [
                    const Text('Mon Profil',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 24),
                    GestureDetector(
                      onTap: _showAvatarPicker,
                      child: Stack(
                        children: [
                          Container(
                            width: 90, height: 90,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withOpacity(0.15),
                              border: Border.all(
                                  color: AppColors.accent, width: 3),
                            ),
                            child: Center(
                              child: Text(
                                AppAvatars.getEmoji(_user.avatar),
                                style: const TextStyle(fontSize: 44),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 0, right: 0,
                            child: Container(
                              width: 28, height: 28,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.accent,
                                border: Border.all(
                                    color: Colors.white, width: 2),
                              ),
                              child: const Icon(Icons.edit,
                                  color: Colors.white, size: 14),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(_user.name,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(_user.email,
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: _user.role == 'admin'
                            ? AppColors.warning.withOpacity(0.2)
                            : AppColors.accent.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _user.role == 'admin'
                            ? '👑 Admin' : '👤 Utilisateur',
                        style: TextStyle(
                          color: _user.role == 'admin'
                              ? AppColors.warning : AppColors.accent,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Pending email banner
              if (_user.pendingEmail != null) ...[
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: AppColors.warning.withOpacity(0.4)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.mark_email_unread_outlined,
                            color: AppColors.warning, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Changement d\'email en attente',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(_user.pendingEmail!,
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: _cancelEmailChange,
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            tapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text('Annuler',
                            style: TextStyle(
                                color: AppColors.danger,
                                fontWeight: FontWeight.w600,
                                fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 20),

              // ── Settings list
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    _section('Compte', [
                      _settingItem(
                        icon: Icons.person_outline,
                        iconColor: AppColors.primary,
                        title: 'Modifier le profil',
                        subtitle: 'Nom et adresse email',
                        onTap: _showEditProfile,
                      ),
                      _settingItem(
                        icon: Icons.emoji_emotions_outlined,
                        iconColor: AppColors.accent,
                        title: 'Changer l\'avatar',
                        subtitle:
                            '${AppAvatars.getEmoji(_user.avatar)} Avatar actuel',
                        onTap: _showAvatarPicker,
                      ),
                      _settingItem(
                        icon: Icons.lock_outline,
                        iconColor: AppColors.warning,
                        title: 'Changer le mot de passe',
                        subtitle: 'Modifier votre mot de passe',
                        onTap: _showChangePassword,
                      ),
                    ]),

                    const SizedBox(height: 16),

                    _section('Application', [
                      _settingItem(
                        icon: Icons.notifications_outlined,
                        iconColor: const Color(0xFF9C27B0),
                        title: 'Notifications',
                        subtitle: 'Alertes budget et rappels',
                        trailing: Switch(
                          value: true,
                          onChanged: (_) {},
                          activeColor: AppColors.primary,
                        ),
                      ),
                      _settingItem(
                        icon: Icons.language_outlined,
                        iconColor: const Color(0xFF2196F3),
                        title: 'Langue',
                        subtitle: 'Français',
                        onTap: () {},
                      ),
                    ]),

                    const SizedBox(height: 16),

                    _section('À propos', [
                      _settingItem(
                        icon: Icons.info_outline,
                        iconColor: AppColors.textSecondary,
                        title: 'À propos de ReceiptAI',
                        subtitle: 'Version 1.0.0 — Sprint 2',
                        onTap: () {},
                      ),
                    ]),

                    const SizedBox(height: 24),

                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _logout,
                        icon: const Icon(Icons.logout,
                            color: AppColors.danger),
                        label: const Text('Se déconnecter',
                          style: TextStyle(
                              color: AppColors.danger,
                              fontWeight: FontWeight.w600),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding:
                              const EdgeInsets.symmetric(vertical: 14),
                          side:
                              const BorderSide(color: AppColors.danger),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(title,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(children: items),
        ),
      ],
    );
  }

  Widget _settingItem({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(subtitle,
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            trailing ?? const Icon(Icons.chevron_right,
                color: AppColors.textSecondary, size: 20),
          ],
        ),
      ),
    );
  }
}

// ── Email Pending Sheet ────────────────────────────────────────────────────
class _EmailPendingSheet extends StatefulWidget {
  final String pendingEmail;
  final VoidCallback onLogout;
  const _EmailPendingSheet({
    required this.pendingEmail,
    required this.onLogout,
  });

  @override
  State<_EmailPendingSheet> createState() => _EmailPendingSheetState();
}

class _EmailPendingSheetState extends State<_EmailPendingSheet> {
  bool _resending = false;
  String? _resendMessage;

  Future<void> _resend() async {
    setState(() { _resending = true; _resendMessage = null; });
    try {
      await ApiService.put(ApiConstants.profile, data: {
        'email': widget.pendingEmail,
      });
      setState(() => _resendMessage = 'Email renvoyé avec succès !');
    } catch (_) {
      setState(() => _resendMessage = 'Erreur lors du renvoi.');
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,  // prevent swipe dismiss
      child: Container(
        padding: const EdgeInsets.all(28),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 28),

            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.mark_email_unread_outlined,
                  size: 40, color: AppColors.primary),
            ),
            const SizedBox(height: 20),

            const Text('Vérifiez votre nouvel email',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),

            Text(
              'Un lien de confirmation a été envoyé à\n${widget.pendingEmail}\n\nCliquez sur le lien pour confirmer votre nouvelle adresse.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 8),

            const Text(
              'Votre ancien email reste actif jusqu\'à confirmation.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.warning,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),

            if (_resendMessage != null) ...[
              const SizedBox(height: 16),
              Text(_resendMessage!,
                style: const TextStyle(
                    color: AppColors.success,
                    fontWeight: FontWeight.w500)),
            ],

            const SizedBox(height: 28),

            // Logout button (primary action)
            ElevatedButton.icon(
              onPressed: widget.onLogout,
              icon: const Icon(Icons.logout),
              label: const Text('Se déconnecter'),
            ),
            const SizedBox(height: 12),

            // Resend button
            OutlinedButton.icon(
              onPressed: _resending ? null : _resend,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                side: const BorderSide(color: AppColors.primary),
              ),
              icon: _resending
                  ? const SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppColors.primary))
                  : const Icon(Icons.refresh, color: AppColors.primary),
              label: const Text('Renvoyer l\'email',
                style: TextStyle(color: AppColors.primary)),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

// ── Edit Profile Sheet ─────────────────────────────────────────────────────
class _EditProfileSheet extends StatefulWidget {
  final UserModel user;
  final Function(UserModel) onSaved;
  final Function(String pendingEmail, UserModel updatedUser) onEmailPending;

  const _EditProfileSheet({
    required this.user,
    required this.onSaved,
    required this.onEmailPending,
  });

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  late TextEditingController _nameCtrl;
  late TextEditingController _emailCtrl;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameCtrl  = TextEditingController(text: widget.user.name);
    _emailCtrl = TextEditingController(text: widget.user.email);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) return;
    setState(() { _loading = true; _error = null; });
    try {
      final response = await ApiService.put(ApiConstants.profile, data: {
        'name':  _nameCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
      });

      final emailPending = response.data['email_pending'] ?? false;

      if (emailPending) {
        final pendingEmail = response.data['pending_email'] as String;
        final updatedUser  = UserModel.fromJson(response.data['user']);
        if (!mounted) return;
        Navigator.of(context).pop();  // close this sheet
        widget.onEmailPending(pendingEmail, updatedUser);
      } else {
        final updated = UserModel.fromJson(response.data['user']);
        widget.onSaved(updated);
        if (mounted) Navigator.of(context).pop();
      }
    } on DioException catch (e) {
      try {
        dynamic data = e.response?.data;
        if (data is String) data = jsonDecode(data);
        setState(() => _error = data?['message']?.toString()
            ?? 'Erreur lors de la mise à jour.');
      } catch (_) {
        setState(() => _error = 'Erreur lors de la mise à jour.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Modifier le profil',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 20),

            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.danger.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: AppColors.danger.withOpacity(0.3)),
                ),
                child: Text(_error!,
                  style: const TextStyle(
                      color: AppColors.danger, fontSize: 13)),
              ),
              const SizedBox(height: 16),
            ],

            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nom complet',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Si vous changez l\'email, un lien de confirmation sera envoyé à la nouvelle adresse.',
              style: TextStyle(
                  color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loading ? null : _save,
              child: _loading
                  ? const SizedBox(width: 20, height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Avatar Picker Sheet ────────────────────────────────────────────────────
class _AvatarPickerSheet extends StatefulWidget {
  final String? currentKey;
  final Function(String) onSelected;
  const _AvatarPickerSheet({this.currentKey, required this.onSelected});

  @override
  State<_AvatarPickerSheet> createState() => _AvatarPickerSheetState();
}

class _AvatarPickerSheetState extends State<_AvatarPickerSheet> {
  late String? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.currentKey;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Choisir un avatar',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 20),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 5,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
            ),
            itemCount: AppAvatars.avatars.length,
            itemBuilder: (_, i) {
              final avatar = AppAvatars.avatars[i];
              final isSelected = _selected == avatar['key'];
              return GestureDetector(
                onTap: () {
                  setState(() => _selected = avatar['key']);
                  widget.onSelected(avatar['key']!);
                  Navigator.of(context).pop();
                },
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected
                        ? AppColors.primary.withOpacity(0.15)
                        : AppColors.background,
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primary : AppColors.border,
                      width: isSelected ? 2.5 : 1,
                    ),
                  ),
                  child: Center(
                    child: Text(avatar['emoji']!,
                        style: const TextStyle(fontSize: 26)),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

// ── Change Password Sheet ──────────────────────────────────────────────────
class _ChangePasswordSheet extends StatefulWidget {
  const _ChangePasswordSheet();

  @override
  State<_ChangePasswordSheet> createState() => _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends State<_ChangePasswordSheet> {
  final _currentCtrl = TextEditingController();
  final _newCtrl     = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscure  = true;
  bool _loading  = false;
  bool _success  = false;
  String? _error;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_newCtrl.text != _confirmCtrl.text) {
      setState(() => _error = 'Les mots de passe ne correspondent pas.');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await ApiService.post(ApiConstants.changePassword, data: {
        'current_password':      _currentCtrl.text,
        'password':              _newCtrl.text,
        'password_confirmation': _confirmCtrl.text,
      });
      setState(() => _success = true);
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) Navigator.of(context).pop();
    } on DioException catch (e) {
      try {
        dynamic data = e.response?.data;
        if (data is String) data = jsonDecode(data);
        setState(() => _error = data?['message']?.toString()
            ?? 'Erreur lors du changement.');
      } catch (_) {
        setState(() => _error = 'Erreur lors du changement.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Changer le mot de passe',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 20),

            if (_success) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(children: [
                  Icon(Icons.check_circle, color: AppColors.success),
                  SizedBox(width: 8),
                  Text('Mot de passe modifié !',
                    style: TextStyle(
                        color: AppColors.success,
                        fontWeight: FontWeight.w600)),
                ]),
              ),
            ] else ...[
              if (_error != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(_error!,
                    style: const TextStyle(
                        color: AppColors.danger, fontSize: 13)),
                ),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _currentCtrl,
                obscureText: _obscure,
                decoration: InputDecoration(
                  labelText: 'Mot de passe actuel',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(_obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined),
                    onPressed: () =>
                        setState(() => _obscure = !_obscure),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _newCtrl,
                obscureText: _obscure,
                decoration: const InputDecoration(
                  labelText: 'Nouveau mot de passe',
                  prefixIcon: Icon(Icons.lock_outline),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _confirmCtrl,
                obscureText: _obscure,
                decoration: const InputDecoration(
                  labelText: 'Confirmer le nouveau mot de passe',
                  prefixIcon: Icon(Icons.lock_outline),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _loading ? null : _save,
                child: _loading
                    ? const SizedBox(width: 20, height: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Text('Changer le mot de passe'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}