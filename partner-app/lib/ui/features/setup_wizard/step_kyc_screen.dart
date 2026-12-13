import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/zervgo_theme.dart';
import '../../../data/repositories/partner_repository.dart';
import '../../core/partner_state.dart';
import '../../core/widgets/zervgo_widgets.dart';

class StepKycScreen extends ConsumerStatefulWidget {
  const StepKycScreen({super.key});

  @override
  ConsumerState<StepKycScreen> createState() => _StepKycScreenState();
}

class _StepKycScreenState extends ConsumerState<StepKycScreen> {
  // Valid Verhoeff 12-digit test Aadhaar number: 234123412346
  late final TextEditingController _aadhaarCtrl;
  late bool _frontUploaded;
  late bool _backUploaded;
  late bool _consent;

  @override
  void initState() {
    super.initState();
    final p = ref.read(partnerControllerProvider).profile;
    _aadhaarCtrl = TextEditingController(text: '234123412346');
    _frontUploaded = p.kycFrontUploaded;
    _backUploaded = p.kycBackUploaded;
    _consent = p.kycConsent;
  }

  @override
  void dispose() {
    _aadhaarCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    try {
      ref.read(partnerControllerProvider.notifier).submitKyc(
            aadhaarNumber: _aadhaarCtrl.text,
            frontUploaded: _frontUploaded,
            backUploaded: _backUploaded,
            consent: _consent,
          );
      context.go('/verification');
    } on PartnerException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(partnerControllerProvider).profile;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final line = isDark ? ZervGoColors.lineDark : ZervGoColors.lineLight;
    final success = isDark ? ZervGoColors.successDark : ZervGoColors.successLight;

    return WizardStepScaffold(
      stepNumber: 7,
      completenessPercent: profile.completenessPercent,
      title: 'Verify your identity (KYC)',
      subtitle: 'Upload your Aadhaar card. This earns you the ID Verified badge.',
      primaryLabel: 'Submit for verification',
      onPrimary: _submit,
      onDoItLater: () => context.go('/home'),
      onBack: () => context.pop(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: Text('Aadhaar number', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700))),
          const SizedBox(height: 6),
          TextField(
            controller: _aadhaarCtrl,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 12,
            decoration: const InputDecoration(counterText: '', hintText: '12-digit Aadhaar number'),
          ),
          const SizedBox(height: 14),
          _UploadCard(
            title: 'Aadhaar card, front side',
            uploadedSubtitle: 'aadhaar-front.jpg · uploaded',
            emptySubtitle: 'Take a photo or upload. JPG or PNG, up to 5 MB',
            uploaded: _frontUploaded,
            successColor: success,
            lineColor: line,
            onTap: () => setState(() => _frontUploaded = true),
          ),
          const SizedBox(height: 12),
          _UploadCard(
            title: 'Aadhaar card, back side',
            uploadedSubtitle: 'aadhaar-back.jpg · uploaded',
            emptySubtitle: 'Take a photo or upload. JPG or PNG, up to 5 MB',
            uploaded: _backUploaded,
            successColor: success,
            lineColor: line,
            onTap: () => setState(() => _backUploaded = true),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: ZervGoColors.navy2.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              children: [
                Icon(Icons.lock_outline, size: 18, color: ZervGoColors.navy2),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Your documents are encrypted and used only for verification. Reviews usually take under 24 hours.',
                    style: TextStyle(fontSize: 12, height: 1.35),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: ZervGoColors.red,
            value: _consent,
            onChanged: (v) => setState(() => _consent = v ?? false),
            title: const Text(
              'I confirm these documents are mine and agree to a background check.',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _UploadCard extends StatelessWidget {
  const _UploadCard({
    required this.title,
    required this.uploadedSubtitle,
    required this.emptySubtitle,
    required this.uploaded,
    required this.successColor,
    required this.lineColor,
    required this.onTap,
  });

  final String title;
  final String uploadedSubtitle;
  final String emptySubtitle;
  final bool uploaded;
  final Color successColor;
  final Color lineColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: uploaded ? successColor : lineColor, width: uploaded ? 1.5 : 1),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: (uploaded ? successColor : ZervGoColors.navy2).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                uploaded ? Icons.check : Icons.upload_outlined,
                color: uploaded ? successColor : ZervGoColors.navy2,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                  const SizedBox(height: 2),
                  Text(
                    uploaded ? uploadedSubtitle : emptySubtitle,
                    style: const TextStyle(fontSize: 11.5, color: ZervGoColors.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
