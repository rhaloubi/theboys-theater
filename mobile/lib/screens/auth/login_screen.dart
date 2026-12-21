import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../state/auth_controller.dart';
import '../../widgets/buttons.dart';
import '../../widgets/fields.dart';
import 'auth_scaffold.dart';
import 'pending_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.initialEmail});
  final String? initialEmail;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  final _password = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _error = context.read<AuthController>().consumeNotice();
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    final auth = context.read<AuthController>();
    try {
      final outcome = await auth.login(_email.text, _password.text);
      if (!mounted) return;
      switch (outcome) {
        case LoginOutcome.success:
          break; // The app root swaps to the home screen.
        case LoginOutcome.pending:
          Navigator.of(context).pushReplacement(MaterialPageRoute(
            builder: (_) => PendingScreen(email: _email.text.trim(), password: _password.text),
          ));
        case LoginOutcome.rejected:
          setState(() => _error = 'Your access request was declined by an admin.');
        case LoginOutcome.suspended:
          setState(() => _error = 'This account is suspended. Contact the admin.');
      }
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
          title: 'Welcome back',
          subtitle: 'Sign in to pick up where you left off.',
          children: [
            NoticeBanner(message: _error),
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
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              validator: (v) => (v == null || v.isEmpty) ? 'Enter your password' : null,
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 28),
            GradientButton(label: 'Sign in', icon: Icons.login_rounded, loading: _loading, onPressed: _submit),
            const SizedBox(height: 20),
            Center(
              child: TextButton(
                onPressed: () => Navigator.of(context)
                    .pushReplacement(MaterialPageRoute(builder: (_) => const RegisterScreen())),
                child: const Text.rich(TextSpan(children: [
                  TextSpan(text: 'New here? ', style: TextStyle(color: AppColors.textMuted)),
                  TextSpan(text: 'Request access', style: TextStyle(color: AppColors.pink, fontWeight: FontWeight.w700)),
                ])),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
