import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/brand.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import '../../state/providers.dart';

/// Arguments passed to /auth/otp.
class OtpArgs {
  const OtpArgs({required this.phone, this.purpose = 'login', this.name = '', this.email = ''});
  final String phone; // 10 digits
  final String purpose; // login | signup
  final String name;
  final String email;
}

/// Arguments passed to /auth/signup when the phone is already verified
/// (new user arriving from login OTP) or a social profile is prefilled.
class SignupArgs {
  const SignupArgs({this.verifiedPhone, this.name = '', this.email = '', this.provider});
  final String? verifiedPhone;
  final String name;
  final String email;
  final String? provider;
}

class _PhoneField extends StatelessWidget {
  const _PhoneField(
      {required this.controller, this.error, this.enabled = true, this.onChanged});
  final TextEditingController controller;
  final String? error;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.phone,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(10)
      ],
      onChanged: onChanged,
      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: z.text),
      decoration: InputDecoration(
        hintText: '98765 43210',
        errorText: error,
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 14, right: 10),
          child: Center(
            widthFactor: 1,
            child: Text('+91',
                style: TextStyle(
                    fontWeight: FontWeight.w800, fontSize: 16, color: z.text)),
          ),
        ),
      ),
    );
  }
}

/// 5. Login
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _phone = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final err = Validators.mobile(_phone.text);
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(backendProvider).sendOtp(_phone.text);
      if (!mounted) return;
      context.push('/auth/otp', extra: OtpArgs(phone: _phone.text));
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _social(String provider) async {
    setState(() => _busy = true);
    try {
      final r = await ref.read(backendProvider).social(provider);
      if (!mounted) return;
      if (r.isNewUser) {
        // BR-AUTH-04: phone number is mandatory — collect + verify it.
        context.push('/auth/signup',
            extra: SignupArgs(
                provider: provider, name: 'Aarav Mehta', email: 'aarav@example.com'));
      }
    } catch (e) {
      if (mounted) showToast(context, errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final showApple = defaultTargetPlatform == TargetPlatform.iOS;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SizedBox(height: 28),
            const ZLogo(width: 130),
            const SizedBox(height: 36),
            Text('Welcome back',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: z.text)),
            const SizedBox(height: 6),
            Text('Log in with your mobile number. We will send a one-time code.',
                style: TextStyle(fontSize: 14.5, height: 1.4, color: z.textSecondary)),
            const SizedBox(height: 28),
            Text('Mobile number',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: z.textSecondary)),
            const SizedBox(height: 8),
            _PhoneField(
                controller: _phone,
                error: _error,
                onChanged: (_) => setState(() => _error = null)),
            const SizedBox(height: 18),
            PrimaryButton(label: 'Send OTP', loading: _busy, onPressed: _send),
            const SizedBox(height: 22),
            Row(children: [
              Expanded(child: Divider(color: z.line)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text('or continue with',
                    style: TextStyle(fontSize: 12.5, color: z.textMuted)),
              ),
              Expanded(child: Divider(color: z.line)),
            ]),
            const SizedBox(height: 18),
            SecondaryButton(
                label: 'Continue with Google',
                icon: Icons.g_mobiledata_rounded,
                onPressed: _busy ? null : () => _social('google')),
            if (showApple) ...[
              const SizedBox(height: 12),
              SecondaryButton(
                  label: 'Continue with Apple',
                  icon: Icons.apple,
                  onPressed: _busy ? null : () => _social('apple')),
            ],
            const SizedBox(height: 24),
            Center(
              child: TextButton(
                onPressed: () => context.push('/auth/signup'),
                child: Text.rich(TextSpan(
                    text: 'New to ZervGo? ',
                    style: TextStyle(color: z.textSecondary, fontWeight: FontWeight.w500),
                    children: [
                      TextSpan(
                          text: 'Sign up',
                          style: TextStyle(color: z.accent, fontWeight: FontWeight.w800))
                    ])),
              ),
            ),
            Center(
              child: Text('By continuing you agree to our Terms and Privacy Policy.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11.5, color: z.textMuted)),
            ),
            const SizedBox(height: 20),
          ]),
        ),
      ),
    );
  }
}

/// 6. Sign up
class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key, this.args});
  final SignupArgs? args;
  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  late final _name = TextEditingController(text: widget.args?.name ?? '');
  late final _phone = TextEditingController(text: widget.args?.verifiedPhone ?? '');
  late final _email = TextEditingController(text: widget.args?.email ?? '');
  bool _agree = false;
  bool _busy = false;
  String? _nameErr, _phoneErr, _emailErr, _formErr;

  bool get _phoneVerified => widget.args?.verifiedPhone != null;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _nameErr = Validators.name(_name.text);
      _phoneErr = Validators.mobile(_phone.text);
      _emailErr = Validators.emailOptional(_email.text);
      _formErr = null;
    });
    if (_nameErr != null || _phoneErr != null || _emailErr != null) return;
    setState(() => _busy = true);
    try {
      final b = ref.read(backendProvider);
      if (_phoneVerified) {
        final u = await b.signup(
            name: _name.text, phone10: _phone.text, email: _email.text);
        await ref.read(sessionProvider.notifier).setUser(u);
        if (mounted) context.go('/location-permission');
      } else {
        await b.sendOtp(_phone.text, purpose: 'signup');
        if (!mounted) return;
        context.push('/auth/otp',
            extra: OtpArgs(
                phone: _phone.text,
                purpose: 'signup',
                name: _name.text,
                email: _email.text));
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => e.code == 'account_exists' ? _phoneErr = e.message : _formErr = e.message);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final canSubmit = _agree && !_busy;
    return Scaffold(
      appBar: zAppBar(context, ''),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Create account',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: z.text)),
            const SizedBox(height: 6),
            Text('Book trusted professionals in a few taps.',
                style: TextStyle(fontSize: 14.5, color: z.textSecondary)),
            const SizedBox(height: 24),
            _label(z, 'Full name'),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              inputFormatters: [LengthLimitingTextInputFormatter(60)],
              decoration: InputDecoration(hintText: 'Aarav Mehta', errorText: _nameErr),
            ),
            const SizedBox(height: 16),
            _label(z, 'Mobile number'),
            _PhoneField(controller: _phone, error: _phoneErr, enabled: !_phoneVerified),
            if (_phoneVerified)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(children: [
                  Icon(Icons.check_circle, size: 16, color: z.success),
                  const SizedBox(width: 6),
                  Text('Number verified',
                      style: TextStyle(fontSize: 12.5, color: z.success, fontWeight: FontWeight.w700)),
                ]),
              ),
            const SizedBox(height: 16),
            _label(z, 'Email (optional)'),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(hintText: 'aarav@example.com', errorText: _emailErr),
            ),
            const SizedBox(height: 14),
            InkWell(
              onTap: () => setState(() => _agree = !_agree),
              child: Row(children: [
                Checkbox(value: _agree, onChanged: (v) => setState(() => _agree = v ?? false)),
                Expanded(
                    child: Text.rich(TextSpan(
                        text: 'I agree to the ',
                        style: TextStyle(fontSize: 13, color: z.textSecondary),
                        children: [
                      TextSpan(
                          text: 'Terms and Privacy Policy.',
                          style: TextStyle(color: z.accent, fontWeight: FontWeight.w700))
                    ]))),
              ]),
            ),
            if (_formErr != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(_formErr!, style: TextStyle(color: z.danger, fontSize: 13)),
              ),
            const SizedBox(height: 8),
            PrimaryButton(
                label: 'Create account', loading: _busy, onPressed: canSubmit ? _submit : null),
            const SizedBox(height: 18),
            Center(
              child: TextButton(
                onPressed: () => context.go('/auth/login'),
                child: Text.rich(TextSpan(
                    text: 'Already have an account? ',
                    style: TextStyle(color: z.textSecondary, fontWeight: FontWeight.w500),
                    children: [
                      TextSpan(
                          text: 'Log in',
                          style: TextStyle(color: z.accent, fontWeight: FontWeight.w800))
                    ])),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _label(ZPalette z, String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(t,
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: z.textSecondary)),
      );
}

/// 7. OTP verification
class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key, required this.args});
  final OtpArgs args;
  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen>
    with SingleTickerProviderStateMixin {
  String _code = '';
  String? _error;
  bool _busy = false;
  int _secondsLeft = 30; // resend enabled after 30 s
  int _resends = 0; // max 3
  Timer? _timer;
  late final AnimationController _shake =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 380));

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _secondsLeft = 30;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() {
        if (_secondsLeft > 0) _secondsLeft--;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _shake.dispose();
    super.dispose();
  }

  void _key(String k) {
    if (_busy) return;
    if (k == '<') {
      if (_code.isNotEmpty) setState(() => _code = _code.substring(0, _code.length - 1));
      return;
    }
    if (_code.length >= 4) return;
    HapticFeedback.selectionClick();
    setState(() {
      _code += k;
      _error = null;
    });
    if (_code.length == 4) _verify(); // auto-submit
  }

  Future<void> _verify() async {
    if (_code.length != 4) return;
    setState(() => _busy = true);
    final a = widget.args;
    try {
      final b = ref.read(backendProvider);
      final r = await b.verifyOtp(a.phone, _code);
      if (!mounted) return;
      final session = ref.read(sessionProvider.notifier);
      if (r.isNewUser) {
        if (a.purpose == 'signup') {
          final u = await b.signup(name: a.name, phone10: a.phone, email: a.email);
          await session.setUser(u);
          if (mounted) context.go('/location-permission');
        } else {
          // Unknown number on login: collect the name, number already verified.
          context.pushReplacement('/auth/signup',
              extra: SignupArgs(verifiedPhone: a.phone));
        }
      } else {
        await session.setUser(r.user!);
        if (!mounted) return;
        final asked = ref.read(sharedPrefsProvider).getBool(PrefKeys.locationPermAsked) ?? false;
        context.go(asked ? '/home' : '/location-permission');
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _code = '';
      });
      _shake.forward(from: 0);
      HapticFeedback.heavyImpact();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend({bool voice = false}) async {
    if (_resends >= 3) {
      showToast(context, 'You have reached the resend limit. Try again later.', error: true);
      return;
    }
    try {
      await ref.read(backendProvider).sendOtp(widget.args.phone, purpose: widget.args.purpose);
      if (!mounted) return;
      setState(() {
        _resends++;
        _code = '';
        _error = null;
      });
      _startTimer();
      showToast(context, voice ? 'You will receive a call with your code.' : 'A new code has been sent.');
    } catch (e) {
      if (mounted) showToast(context, errorText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final a = widget.args;
    final canResend = _secondsLeft == 0 && _resends < 3;
    return Scaffold(
      appBar: zAppBar(context, ''),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Verify number',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: z.accent)),
                const SizedBox(height: 6),
                Text('Enter the 4-digit code',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: z.text)),
                const SizedBox(height: 8),
                Row(children: [
                  Flexible(
                    child: Text('We sent a code to +91 ${a.phone.substring(0, 5)} ${a.phone.substring(5)}.',
                        style: TextStyle(fontSize: 14, color: z.textSecondary)),
                  ),
                  TextButton(
                      onPressed: () => context.pop(),
                      style: TextButton.styleFrom(
                          minimumSize: const Size(44, 44), padding: const EdgeInsets.symmetric(horizontal: 8)),
                      child: const Text('Edit')),
                ]),
                const SizedBox(height: 18),
                AnimatedBuilder(
                  animation: _shake,
                  builder: (_, child) {
                    final dx = (1 - _shake.value) * 12 * (((_shake.value * 12).floor() % 2 == 0) ? 1 : -1);
                    return Transform.translate(
                        offset: Offset(_shake.isAnimating ? dx : 0, 0), child: child);
                  },
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    for (var i = 0; i < 4; i++)
                      Container(
                        width: 62,
                        height: 70,
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: z.surface,
                          borderRadius: BorderRadius.circular(ZRadius.card - 4),
                          border: Border.all(
                              color: _error != null
                                  ? z.danger
                                  : (i == _code.length ? ZColors.red : z.line),
                              width: i == _code.length || _error != null ? 1.8 : 1),
                        ),
                        child: Text(i < _code.length ? _code[i] : '',
                            style: TextStyle(
                                fontSize: 28, fontWeight: FontWeight.w800, color: z.text)),
                      ),
                  ]),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Center(
                        child: Text(_error!,
                            style: TextStyle(
                                color: z.danger, fontWeight: FontWeight.w700, fontSize: 13.5))),
                  ),
                const SizedBox(height: 18),
                Center(
                  child: TextButton(
                    onPressed: canResend ? _resend : null,
                    child: Text(
                        canResend
                            ? 'Resend code'
                            : _resends >= 3
                                ? 'Resend limit reached'
                                : 'Resend code in ${Fmt.mmss(Duration(seconds: _secondsLeft))}',
                        style: TextStyle(
                            color: canResend ? z.accent : z.textMuted,
                            fontWeight: FontWeight.w700)),
                  ),
                ),
                Center(
                  child: TextButton(
                    onPressed: canResend ? () => _resend(voice: true) : null,
                    child: Text('Use call instead',
                        style: TextStyle(color: canResend ? z.accent : z.textMuted)),
                  ),
                ),
                Center(
                  child: Text('Demo code: ${'1234'}',
                      style: TextStyle(fontSize: 11.5, color: z.textMuted)),
                ),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: PrimaryButton(
                label: 'Verify and continue',
                loading: _busy,
                onPressed: _code.length == 4 ? _verify : null),
          ),
          _Keypad(onKey: _key),
        ]),
      ),
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({required this.onKey});
  final ValueChanged<String> onKey;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    Widget key(String k) => Expanded(
          child: Semantics(
            button: true,
            label: k == '<' ? 'Delete' : k,
            child: InkWell(
              onTap: k.isEmpty ? null : () => onKey(k),
              child: SizedBox(
                height: 54,
                child: Center(
                  child: k == '<'
                      ? Icon(Icons.backspace_outlined, color: z.text)
                      : Text(k,
                          style: TextStyle(
                              fontSize: 24, fontWeight: FontWeight.w700, color: z.text)),
                ),
              ),
            ),
          ),
        );
    return Container(
      color: z.surface,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(children: [
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
          ['', '0', '<']
        ])
          Row(children: [for (final k in row) key(k)]),
      ]),
    );
  }
}

/// First-login location permission step.
class LocationPermissionScreen extends ConsumerWidget {
  const LocationPermissionScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final z = context.z;
    Future<void> done() async {
      await ref.read(sharedPrefsProvider).setBool(PrefKeys.locationPermAsked, true);
      if (context.mounted) context.go('/home');
    }

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            const Spacer(),
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                  color: z.surface, shape: BoxShape.circle, border: Border.all(color: z.line)),
              child: const Icon(Icons.location_on_outlined, size: 56, color: ZColors.red),
            ),
            const SizedBox(height: 28),
            Text('Find professionals near you',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: z.text)),
            const SizedBox(height: 10),
            Text(
                'Allow location access to show who can reach you fastest. You can also choose an address manually.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14.5, height: 1.5, color: z.textSecondary)),
            const Spacer(),
            PrimaryButton(label: 'Allow location', onPressed: done),
            const SizedBox(height: 10),
            SecondaryButton(label: 'Enter address manually', onPressed: done),
          ]),
        ),
      ),
    );
  }
}
