import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/dependencies.dart';
import '../../../../app/routes.dart';
import '../../../../core/bloc/form_cubit.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/validation/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/auth_repository.dart';
import '../../domain/user.dart';
import '../session_bloc.dart';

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
                      const Wordmark(size: 72),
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

/// Validates as the member types and shows the message under the field.
class _Field extends StatelessWidget {
  const _Field(
    this.field, {
    required this.label,
    required this.icon,
    required this.validator,
    this.keyboard,
    this.formatters,
    this.action = TextInputAction.next,
    this.autofill,
  });
  final String field, label;
  final IconData icon;
  final FormFieldValidator<String> validator;
  final TextInputType? keyboard;
  final List<TextInputFormatter>? formatters;
  final TextInputAction action;
  final String? autofill;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      key: ValueKey(field),
      initialValue: context.read<FormCubit>().state[field],
      keyboardType: keyboard,
      textInputAction: action,
      autocorrect: false,
      inputFormatters: formatters,
      autofillHints: autofill == null ? null : [autofill!],
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: validator,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon), errorMaxLines: 2),
      onChanged: (v) => context.read<FormCubit>().set(field, v),
    ),
  );
}

class _PasswordField extends StatefulWidget {
  const _PasswordField(this.field, {this.label = 'Password', required this.validator, this.action = TextInputAction.done});
  final String field, label;
  final FormFieldValidator<String> validator;
  final TextInputAction action;

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      key: ValueKey(widget.field),
      initialValue: context.read<FormCubit>().state[widget.field],
      obscureText: _hidden,
      autocorrect: false,
      enableSuggestions: false,
      textInputAction: widget.action,
      inputFormatters: [Formatters.max(64)],
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: widget.validator,
      onChanged: (v) => context.read<FormCubit>().set(widget.field, v),
      decoration: InputDecoration(
        labelText: widget.label,
        errorMaxLines: 2,
        prefixIcon: const Icon(Icons.lock_outline_rounded),
        suffixIcon: IconButton(
          tooltip: _hidden ? 'Show password' : 'Hide password',
          icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
          onPressed: () => setState(() => _hidden = !_hidden),
        ),
      ),
    ),
  );
}

class _Strength extends StatelessWidget {
  const _Strength(this.password);
  final String password;

  @override
  Widget build(BuildContext context) {
    final score = Validators.passwordStrength(password);
    if (score == 0) return const SizedBox.shrink();
    final (label, color) = const [
      ('Weak', AppColors.danger),
      ('Fair', AppColors.warning),
      ('Good', AppColors.peach),
      ('Strong', AppColors.success),
    ][score - 1];
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(value: score / 4, minHeight: 6, color: color, backgroundColor: AppColors.card),
            ),
          ),
          const SizedBox(width: 10),
          Text(label, style: TextStyle(color: color, fontSize: 12)),
        ],
      ),
    );
  }
}

class _FormError extends StatelessWidget {
  const _FormError(this.error);
  final String? error;

  @override
  Widget build(BuildContext context) => error == null
      ? const SizedBox.shrink()
      : Semantics(
          liveRegion: true,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.danger)),
          ),
        );
}

/// A page with its own [FormCubit].
class _FormPage extends StatelessWidget {
  const _FormPage({required this.title, required this.subtitle, required this.builder});
  final String title, subtitle;
  final List<Widget> Function(BuildContext context, FormData form) builder;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => FormCubit(),
    child: BlocBuilder<FormCubit, FormData>(
      builder: (context, form) => _AuthScaffold(title: title, subtitle: subtitle, children: builder(context, form)),
    ),
  );
}

void _open(BuildContext context, Widget page) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => AppBackground(child: page)));

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  Future<void> _signIn(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final cubit = context.read<FormCubit>();
    final auth = context.read<Dependencies>().auth;
    final session = context.read<SessionBloc>();
    final email = Validators.normalizeEmail(cubit.state['email']);
    User? user;
    await cubit.submit(() async => user = await auth.login(email, cubit.state['password']));
    if (user != null) session.add(SignedIn(user!));
  }

  @override
  Widget build(BuildContext context) => _FormPage(
    title: 'Welcome back',
    subtitle: 'Sign in to your private circle',
    builder: (context, form) {
      // Only presence is checked here: older passwords must still be able to sign in.
      final valid = Validators.email(form['email']) == null && form['password'].isNotEmpty;
      // Why the last session ended, until the member starts typing.
      final notice = form.values.isEmpty ? context.read<SessionBloc>().state.error : null;
      return [
        const _Field(
          'email',
          label: 'Email',
          icon: Icons.alternate_email_rounded,
          keyboard: TextInputType.emailAddress,
          autofill: AutofillHints.username,
          validator: Validators.email,
        ),
        _PasswordField('password', validator: (v) => (v ?? '').isEmpty ? 'Enter your password' : null),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(onPressed: () => _open(context, const ForgotPasswordPage()), child: const Text('Forgot password?')),
        ),
        _FormError(form.error ?? notice),
        AppButton('Sign in', busy: form.busy, onTap: valid ? () => _signIn(context) : null),
        const SizedBox(height: 18),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('New to Golden Match?'),
            TextButton(onPressed: () => _open(context, const RegisterPage()), child: const Text('Create account')),
          ],
        ),
      ];
    },
  );
}

class RegisterPage extends StatelessWidget {
  const RegisterPage({super.key});

  Future<void> _create(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final cubit = context.read<FormCubit>();
    final auth = context.read<Dependencies>().auth;
    final email = Validators.normalizeEmail(cubit.state['email']);
    final phone = Validators.normalizePhone(cubit.state['phone']);
    final password = cubit.state['password'];
    final error = await cubit.submit(() => auth.sendOtp(email));
    if (error == null && context.mounted) _open(context, OtpPage(email: email, phone: phone, password: password));
  }

  @override
  Widget build(BuildContext context) => _FormPage(
    title: 'Create account',
    subtitle: 'For adults 18 and over',
    builder: (context, form) {
      final password = form['password'];
      final accepted = form['terms'] == 'yes';
      final valid = Validators.email(form['email']) == null &&
          Validators.phone(form['phone']) == null &&
          Validators.password(password) == null &&
          form['confirm'] == password &&
          accepted;
      return [
        _Field(
          'email',
          label: 'Email',
          icon: Icons.alternate_email_rounded,
          keyboard: TextInputType.emailAddress,
          autofill: AutofillHints.email,
          formatters: [Formatters.noSpaces, Formatters.max(254)],
          validator: Validators.email,
        ),
        _Field(
          'phone',
          label: 'Phone with country code',
          icon: Icons.phone_iphone_rounded,
          keyboard: TextInputType.phone,
          autofill: AutofillHints.telephoneNumber,
          formatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d+ -]')), Formatters.max(20)],
          validator: Validators.phone,
        ),
        const _PasswordField('password', validator: Validators.password, action: TextInputAction.next),
        _Strength(password),
        _PasswordField('confirm', label: 'Confirm password', validator: (v) => v == password ? null : 'Passwords do not match'),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: accepted,
          onChanged: (v) => context.read<FormCubit>().set('terms', v! ? 'yes' : ''),
          title: const Text('I am 18 or older and accept the Terms and Privacy Policy', style: TextStyle(fontSize: 13)),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            TextButton(onPressed: () => Navigator.pushNamed(context, Routes.legal), child: const Text('Terms')),
            TextButton(onPressed: () => Navigator.pushNamed(context, Routes.privacy), child: const Text('Privacy Policy')),
          ],
        ),
        _FormError(form.error),
        AppButton('Create account', busy: form.busy, onTap: valid ? () => _create(context) : null),
        const SizedBox(height: 10),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('I already have an account')),
      ];
    },
  );
}

/// Seconds left before another code may be asked for, or [sending].
class ResendCubit extends Cubit<int> {
  ResendCubit([this.seconds = 60]) : super(0) {
    restart();
  }
  static const sending = -1;
  final int seconds;
  Timer? _timer;

  /// The wait starts again only when a code was really sent.
  Future<void> send(Future<void> Function() action) async {
    emit(sending);
    try {
      await action();
      if (!isClosed) restart();
    } catch (_) {
      if (!isClosed) emit(0);
      rethrow;
    }
  }

  void restart() {
    _timer?.cancel();
    emit(seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      emit(state - 1);
      if (state <= 0) t.cancel();
    });
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}

class _CodeField extends StatelessWidget {
  const _CodeField();

  @override
  Widget build(BuildContext context) => const _Field(
    'code',
    label: '4-digit code',
    icon: Icons.pin_outlined,
    keyboard: TextInputType.number,
    autofill: AutofillHints.oneTimeCode,
    validator: Validators.otp,
    formatters: _codeFormatters,
  );
}

const _codeFormatters = [_DigitsOnly()];

/// Digits only, four at most.
class _DigitsOnly extends TextInputFormatter {
  const _DigitsOnly();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      RegExp(r'^\d{0,4}$').hasMatch(newValue.text) ? newValue : oldValue;
}

class _Resend extends StatelessWidget {
  const _Resend(this.send);
  final Future<void> Function(AuthRepository auth) send;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ResendCubit(),
    child: BlocBuilder<ResendCubit, int>(
      builder: (context, left) => TextButton(
        onPressed: left != 0
            ? null
            : () async {
                final auth = context.read<Dependencies>().auth;
                final form = context.read<FormCubit>()..showError(null);
                try {
                  await context.read<ResendCubit>().send(() => send(auth));
                  if (context.mounted) showToast(context, 'A new code is on its way', icon: Icons.mark_email_read_outlined);
                } catch (e) {
                  if (!form.isClosed) form.showError(e);
                }
              },
        child: Text(switch (left) {
          ResendCubit.sending => 'Sending…',
          0 => 'Resend code',
          _ => 'Resend code in ${left}s',
        }),
      ),
    ),
  );
}

class OtpPage extends StatelessWidget {
  const OtpPage({super.key, required this.email, required this.phone, required this.password});
  final String email, phone, password;

  Future<void> _verify(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final cubit = context.read<FormCubit>();
    final auth = context.read<Dependencies>().auth;
    final session = context.read<SessionBloc>();
    User? user;
    await cubit.submit(() async => user = await auth.register(email: email, phone: phone, password: password, otp: cubit.state['code']));
    if (user != null) session.add(SignedIn(user!));
  }

  @override
  Widget build(BuildContext context) => _FormPage(
    title: 'Enter the code',
    subtitle: 'We sent 4 digits to $email. They work for 10 minutes.\nNo email? You may already have an account.',
    builder: (context, form) => [
      const _CodeField(),
      _FormError(form.error),
      AppButton('Verify', busy: form.busy, onTap: Validators.otp(form['code']) == null ? () => _verify(context) : null),
      const SizedBox(height: 8),
      _Resend((auth) => auth.sendOtp(email)),
    ],
  );
}

class ForgotPasswordPage extends StatelessWidget {
  const ForgotPasswordPage({super.key});

  Future<void> _send(BuildContext context) async {
    final cubit = context.read<FormCubit>();
    final auth = context.read<Dependencies>().auth;
    final email = Validators.normalizeEmail(cubit.state['email']);
    final error = await cubit.submit(() => auth.forgotPassword(email));
    if (error == null && context.mounted) _open(context, ResetPasswordPage(email: email));
  }

  @override
  Widget build(BuildContext context) => _FormPage(
    title: 'Reset password',
    subtitle: 'We will send you a code',
    builder: (context, form) => [
      const _Field(
        'email',
        label: 'Email',
        icon: Icons.alternate_email_rounded,
        keyboard: TextInputType.emailAddress,
        validator: Validators.email,
        action: TextInputAction.done,
      ),
      _FormError(form.error),
      AppButton('Send code', busy: form.busy, onTap: Validators.email(form['email']) == null ? () => _send(context) : null),
    ],
  );
}

class ResetPasswordPage extends StatelessWidget {
  const ResetPasswordPage({super.key, required this.email});
  final String email;

  Future<void> _reset(BuildContext context) async {
    final cubit = context.read<FormCubit>();
    final auth = context.read<Dependencies>().auth;
    final error = await cubit.submit(() => auth.resetPassword(email: email, otp: cubit.state['code'], newPassword: cubit.state['password']));
    if (error != null || !context.mounted) return;
    showToast(context, 'Password changed. Sign in with the new one.');
    Navigator.popUntil(context, (r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) => _FormPage(
    title: 'New password',
    subtitle: 'Enter the code sent to $email. It works for 10 minutes.',
    builder: (context, form) {
      final password = form['password'];
      final valid = Validators.otp(form['code']) == null && Validators.password(password) == null && form['confirm'] == password;
      return [
        const _CodeField(),
        const _PasswordField('password', label: 'New password', validator: Validators.password, action: TextInputAction.next),
        _Strength(password),
        _PasswordField('confirm', label: 'Confirm password', validator: (v) => v == password ? null : 'Passwords do not match'),
        _FormError(form.error),
        AppButton('Change password', busy: form.busy, onTap: valid ? () => _reset(context) : null),
        const SizedBox(height: 8),
        _Resend((auth) => auth.forgotPassword(email)),
      ];
    },
  );
}
