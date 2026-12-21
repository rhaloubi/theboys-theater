import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../state/auth_controller.dart';
import '../../widgets/buttons.dart';
import '../../widgets/fields.dart';
import 'auth_scaffold.dart';
import 'login_screen.dart';
import 'pending_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _note = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _confirm, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await context.read<AuthController>().register(
            displayName: _name.text,
            email: _email.text,
            password: _password.text,
            note: _note.text,
          );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => PendingScreen(email: _email.text.trim(), password: _password.text, justRegistered: true),
      ));
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: AutofillGroup(
        child: AuthScaffold(
          title: 'Request access',
          subtitle: 'Create your account. An admin reviews every request before you can get in.',
          children: [
            NoticeBanner(message: _error),
            AppTextField(
              controller: _name,
              label: 'Display name',
              icon: Icons.person_rounded,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              maxLength: 32,
              validator: (v) => (v == null || v.trim().length < 2) ? 'At least 2 characters' : null,
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _email,
              label: 'Email',
              icon: Icons.alternate_email_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              validator: validateEmail,
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _password,
              label: 'Password',
              icon: Icons.lock_rounded,
              obscure: true,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              onChanged: (_) => setState(() {}),
              validator: (v) => (v == null || v.length < 8) ? 'At least 8 characters' : null,
            ),
            const SizedBox(height: 10),
            _StrengthMeter(password: _password.text),
            const SizedBox(height: 14),
            AppTextField(
              controller: _confirm,
              label: 'Confirm password',
              icon: Icons.lock_reset_rounded,
              obscure: true,
              textInputAction: TextInputAction.next,
              validator: (v) => v != _password.text ? "Passwords don't match" : null,
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _note,
              label: 'Note for the admin (optional)',
              icon: Icons.chat_bubble_outline_rounded,
              maxLines: 3,
              maxLength: 280,
            ),
            const SizedBox(height: 28),
            GradientButton(label: 'Send request', icon: Icons.send_rounded, loading: _loading, onPressed: _submit),
            const SizedBox(height: 20),
            Center(
              child: TextButton(
                onPressed: () => Navigator.of(context)
                    .pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen())),
                child: const Text.rich(TextSpan(children: [
                  TextSpan(text: 'Already approved? ', style: TextStyle(color: AppColors.textMuted)),
                  TextSpan(text: 'Sign in', style: TextStyle(color: AppColors.pink, fontWeight: FontWeight.w700)),
                ])),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StrengthMeter extends StatelessWidget {
  const _StrengthMeter({required this.password});
  final String password;

  int get _score {
    var s = 0;
    if (password.length >= 8) s++;
    if (password.length >= 12) s++;
    if (RegExp(r'[A-Z]').hasMatch(password) && RegExp(r'[a-z]').hasMatch(password)) s++;
    if (RegExp(r'\d').hasMatch(password)) s++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(password)) s++;
    return s.clamp(0, 4);
  }

  @override
  Widget build(BuildContext context) {
    final score = password.isEmpty ? 0 : _score;
    const labels = ['Too short', 'Weak', 'Okay', 'Strong', 'Excellent'];
    const colors = [AppColors.textFaint, AppColors.pink, AppColors.warning, AppColors.success, AppColors.success];
    return Row(children: [
      ...List.generate(4, (i) => Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: 4,
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(
                color: i < score ? colors[score] : AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          )),
      const SizedBox(width: 6),
      SizedBox(
        width: 70,
        child: Text(password.isEmpty ? '' : labels[score],
            style: TextStyle(fontSize: 12, color: colors[score], fontWeight: FontWeight.w600)),
      ),
    ]);
  }
}
