import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/session_bloc.dart';

String? validateContact(String? v) {
  final s = (v ?? '').trim();
  if (s.isEmpty) return 'Enter your email or phone number';
  final email = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$').hasMatch(s);
  final phone = RegExp(r'^\+?[\d\s-]{10,15}$').hasMatch(s);
  return email || phone ? null : 'Enter a valid email or phone number';
}

String? validatePassword(String? v) => (v ?? '').length < 6 ? 'Password needs at least 6 characters' : null;

class _AuthScaffold extends StatelessWidget {
  const _AuthScaffold({required this.title, required this.subtitle, required this.children});
  final String title, subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: SystemUiOverlayStyle.light,
    child: Scaffold(
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          children: [
            SizedBox(
              width: double.infinity,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 30),
                  child: Column(
                    children: [
                      if (Navigator.canPop(context))
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: BackButton(color: Colors.white),
                        ),
                      const Wordmark(size: 80),
                      const SizedBox(height: 14),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: display(30, weight: FontWeight.w400),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        subtitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.peach),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: FadeSlideIn(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _PasswordField extends StatefulWidget {
  const _PasswordField({required this.controller});
  final TextEditingController controller;
  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: widget.controller,
    obscureText: _hidden,
    validator: validatePassword,
    decoration: InputDecoration(
      labelText: 'Password',
      prefixIcon: const Icon(Icons.lock_outline_rounded),
      suffixIcon: IconButton(
        icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
        onPressed: () => setState(() => _hidden = !_hidden),
      ),
    ),
  );
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _contact = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _contact.dispose();
    _password.dispose();
    super.dispose();
  }

  void _enter() {
    final contact = _contact.text.trim();
    if (contact.isNotEmpty) context.read<SessionBloc>().add(SignedIn(contact));
    Navigator.pushNamedAndRemoveUntil(context, Routes.shell, (_) => false);
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => AuthBloc(),
    child: BlocConsumer<AuthBloc, AuthStatus>(
      listener: (context, s) {
        if (s == AuthStatus.success) _enter();
      },
      builder: (context, status) => Form(
        key: _form,
        child: _AuthScaffold(
          title: 'Welcome back',
          subtitle: 'Sign in to your private circle',
          children: [
            TextFormField(
              controller: _contact,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: validateContact,
              decoration: const InputDecoration(labelText: 'Email or phone', prefixIcon: Icon(Icons.alternate_email_rounded)),
            ),
            const SizedBox(height: 14),
            _PasswordField(controller: _password),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => showToast(context, 'Demo mode: a reset link would be sent to you', icon: Icons.mail_outline_rounded),
                child: const Text('Forgot password?'),
              ),
            ),
            AppButton(
              'Sign in',
              busy: status == AuthStatus.loading,
              onTap: () {
                if (_form.currentState!.validate()) context.read<AuthBloc>().add(AuthSubmitted());
              },
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Row(
                children: [
                  Expanded(child: Divider()),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text('or continue with', style: TextStyle(color: AppColors.muted)),
                  ),
                  Expanded(child: Divider()),
                ],
              ),
            ),
            Row(
              children: [
                for (final (label, icon) in const [
                  ('Google', Icons.g_mobiledata_rounded),
                  ('Apple', Icons.apple_rounded),
                  ('Phone', Icons.phone_iphone_rounded),
                ])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: AppButton(
                        label,
                        icon: icon,
                        tone: ButtonTone.outline,
                        height: 50,
                        onTap: () => context.read<AuthBloc>().add(AuthSubmitted()),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('New to Golden Match?'),
                TextButton(onPressed: () => Navigator.pushReplacementNamed(context, Routes.onboarding), child: const Text('Create account')),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

