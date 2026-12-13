import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/zervgo_theme.dart';
import '../../../data/repositories/partner_repository.dart';
import '../../core/partner_state.dart';

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  String _digits = '482';
  int _resendSeconds = 24;
  Timer? _timer;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _resendSeconds = 24);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_resendSeconds <= 0) {
        t.cancel();
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _pressDigit(String d) {
    if (_digits.length >= 4) return;
    setState(() {
      _error = null;
      _digits += d;
    });
    if (_digits.length == 4) {
      _verify();
    }
  }

  void _backspace() {
    if (_digits.isEmpty) return;
    setState(() {
      _error = null;
      _digits = _digits.substring(0, _digits.length - 1);
    });
  }

  void _verify() {
    try {
      ref.read(partnerControllerProvider.notifier).verifyLoginOtp(_digits);
      context.go('/setup');
    } on PartnerException catch (e) {
      setState(() {
        _error = e.message;
        _digits = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final phone = ref.watch(partnerControllerProvider).pendingPhone;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final line = isDark ? ZervGoColors.lineDark : ZervGoColors.lineLight;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Verify number'),
        leading: IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: (constraints.maxHeight - 28).clamp(0, double.infinity)),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: ZervGoColors.navy2.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.smartphone_outlined, color: ZervGoColors.navy2),
                        ),
                        const SizedBox(height: 16),
                        Text('Enter the 4-digit code', style: Theme.of(context).textTheme.headlineMedium),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Text('We sent a code to +91 $phone. ', style: Theme.of(context).textTheme.bodySmall),
                            GestureDetector(
                              onTap: () => context.pop(),
                              child: const Text(
                                'Edit',
                                style: TextStyle(color: ZervGoColors.red, fontWeight: FontWeight.w700, fontSize: 12.5),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        Row(
                          children: List.generate(4, (i) {
                            final char = i < _digits.length ? _digits[i] : '';
                            final isCurrent = i == _digits.length;
                            return Expanded(
                              child: Container(
                                height: 58,
                                margin: EdgeInsets.only(right: i == 3 ? 0 : 10),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).cardTheme.color,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: isCurrent ? ZervGoColors.red : line,
                                    width: isCurrent ? 1.8 : 1,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  char,
                                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                                ),
                              ),
                            );
                          }),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 8),
                          Text(_error!, style: const TextStyle(color: ZervGoColors.red, fontSize: 12.5, fontWeight: FontWeight.w600)),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            GestureDetector(
                              onTap: _resendSeconds == 0 ? _startTimer : null,
                              child: Text(
                                _resendSeconds > 0
                                    ? 'Resend code in 00:${_resendSeconds.toString().padLeft(2, '0')}'
                                    : 'Resend code now',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: _resendSeconds == 0 ? ZervGoColors.red : ZervGoColors.textMuted,
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Voice OTP call requested')),
                              ),
                              child: const Text(
                                'Use call instead',
                                style: TextStyle(color: ZervGoColors.red, fontSize: 12.5, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        ElevatedButton(
                          onPressed: _digits.length == 4 ? _verify : null,
                          child: const Text('Verify and continue'),
                        ),
                        const SizedBox(height: 18),
                      ],
                    ),
                    // Custom numeric keypad matching UI export
                    _NumericPad(onDigit: _pressDigit, onBackspace: _backspace),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _NumericPad extends StatelessWidget {
  const _NumericPad({required this.onDigit, required this.onBackspace});
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;

  @override
  Widget build(BuildContext context) {
    final rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['', '0', 'del'],
    ];
    return Column(
      children: rows.map((row) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: row.map((key) {
              if (key.isEmpty) return const Expanded(child: SizedBox(height: 52));
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Material(
                    color: Theme.of(context).cardTheme.color,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: key == 'del' ? onBackspace : () => onDigit(key),
                      child: SizedBox(
                        height: 52,
                        child: Center(
                          child: key == 'del'
                              ? const Icon(Icons.backspace_outlined, size: 20)
                              : Text(key, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }
}
