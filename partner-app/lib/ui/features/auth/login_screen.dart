import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/zervgo_theme.dart';
import '../../../data/repositories/partner_repository.dart';
import '../../core/partner_state.dart';
import '../../core/widgets/zervgo_widgets.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _phoneController = TextEditingController(text: '9876543210');
  String? _error;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  void _sendOtp() {
    setState(() => _error = null);
    try {
      ref.read(partnerControllerProvider.notifier).requestOtp(_phoneController.text);
      context.push('/auth/otp');
    } on PartnerException catch (e) {
      setState(() => _error = e.message);
    }
  }

  void _googleSignIn() {
    ref.read(partnerControllerProvider.notifier).signInWithGoogleDemo();
    context.go('/setup');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final line = isDark ? ZervGoColors.lineDark : ZervGoColors.lineLight;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 16),
              const ZervGoLogo(height: 76),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                decoration: BoxDecoration(
                  color: ZervGoColors.red,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Text(
                  'PARTNER',
                  style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 22),
              Text('Log in or sign up', style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 6),
              Text(
                'Use your mobile number. We will send a one-time code.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13.5),
              ),
              const SizedBox(height: 24),
              Align(
                alignment: Alignment.centerLeft,
                child: Text('Mobile number', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 13)),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    height: 52,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardTheme.color,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: line),
                    ),
                    alignment: Alignment.center,
                    child: const Text('+91', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      decoration: const InputDecoration(
                        counterText: '',
                        hintText: '98765 43210',
                      ),
                    ),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _error!,
                    style: const TextStyle(color: ZervGoColors.red, fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              ElevatedButton(onPressed: _sendOtp, child: const Text('Send OTP')),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(child: Divider(color: line)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text('or continue with', style: Theme.of(context).textTheme.bodySmall),
                  ),
                  Expanded(child: Divider(color: line)),
                ],
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _googleSignIn,
                icon: const Text('G', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                label: const Text('Continue with Google'),
              ),
              const SizedBox(height: 44),
              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: Theme.of(context).textTheme.bodySmall,
                  children: const [
                    TextSpan(text: 'By continuing you agree to our '),
                    TextSpan(text: 'Terms', style: TextStyle(color: ZervGoColors.red, fontWeight: FontWeight.w700)),
                    TextSpan(text: ' and '),
                    TextSpan(text: 'Privacy Policy.', style: TextStyle(color: ZervGoColors.red, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
