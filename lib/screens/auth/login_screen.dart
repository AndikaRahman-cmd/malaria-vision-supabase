import 'package:flutter/material.dart';

import '../../core/app_config.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import 'auth_layout.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await AuthService.signIn(email: _email.text, password: _password.text);
      // AuthGate akan otomatis mengganti halaman setelah sesi aktif.
    } catch (e) {
      if (mounted) showSnack(context, cleanError(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _forgotPassword() async {
    final ctrl = TextEditingController(text: _email.text);
    final email = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Password', style: AppTheme.titleMedium),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Masukkan email akunmu. Kami kirim tautan untuk mengatur ulang password.',
              style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.emailAddress,
              decoration: appInputDecoration('Email', icon: Icons.mail_outline),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Kirim'),
          ),
        ],
      ),
    );
    if (email == null || email.trim().isEmpty) return;
    try {
      await AuthService.sendPasswordReset(email);
      if (mounted)
        showSnack(context, 'Tautan reset password dikirim ke $email');
    } catch (e) {
      if (mounted) showSnack(context, cleanError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      title: 'Selamat Datang',
      subtitle: 'Masuk untuk menyimpan riwayat analisis sel darah malariamu.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
              decoration: appInputDecoration('Email', icon: Icons.mail_outline),
              validator: validateEmail,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _password,
              obscureText: _obscure,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: appInputDecoration(
                'Password',
                icon: Icons.lock_outline,
                suffix: IconButton(
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 19,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: validatePassword,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _forgotPassword,
                child: const Text('Lupa password?'),
              ),
            ),
            const SizedBox(height: 4),
            PrimaryButton(
              label: 'Masuk',
              loading: _loading,
              onPressed: _submit,
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Belum punya akun?',
                  style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                ),
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const RegisterScreen()),
                  ),
                  child: const Text('Daftar'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (AppConfig.useDummyData) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.primaryTealLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.science_outlined,
                      size: 17,
                      color: AppTheme.primaryTealDark,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Mode demo (data dummy).\nAkun: ${AppConfig.demoEmail} / ${AppConfig.demoPassword}',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.primaryTealDark,
                          height: 1.4,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        _email.text = AppConfig.demoEmail;
                        _password.text = AppConfig.demoPassword;
                      },
                      child: const Text('Isi otomatis'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            const DisclaimerBanner(),
          ],
        ),
      ),
    );
  }
}
