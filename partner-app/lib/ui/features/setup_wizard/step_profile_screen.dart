import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/zervgo_theme.dart';
import '../../../data/repositories/partner_repository.dart';
import '../../core/partner_state.dart';
import '../../core/widgets/zervgo_widgets.dart';

class StepProfileScreen extends ConsumerStatefulWidget {
  const StepProfileScreen({super.key});

  @override
  ConsumerState<StepProfileScreen> createState() => _StepProfileScreenState();
}

class _StepProfileScreenState extends ConsumerState<StepProfileScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _expCtrl;
  late final TextEditingController _aboutCtrl;
  late List<String> _languages;
  late List<String> _photos;

  @override
  void initState() {
    super.initState();
    final p = ref.read(partnerControllerProvider).profile;
    _nameCtrl = TextEditingController(text: p.name);
    _expCtrl = TextEditingController(text: '${p.yearsExperience}');
    _aboutCtrl = TextEditingController(text: p.about);
    _languages = List.of(p.languages);
    _photos = List.of(p.workPhotoLabels);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _expCtrl.dispose();
    _aboutCtrl.dispose();
    super.dispose();
  }

  void _save({required bool next}) {
    try {
      ref.read(partnerControllerProvider.notifier).saveProfile(
            name: _nameCtrl.text,
            yearsExperience: int.tryParse(_expCtrl.text.trim()) ?? 0,
            about: _aboutCtrl.text,
            languages: _languages,
            workPhotos: _photos,
          );
      if (next) {
        context.push('/setup/area');
      } else {
        context.go('/home');
      }
    } on PartnerException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(partnerControllerProvider).profile;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final line = isDark ? ZervGoColors.lineDark : ZervGoColors.lineLight;

    return WizardStepScaffold(
      stepNumber: 2,
      completenessPercent: profile.completenessPercent,
      title: 'Set up your profile',
      subtitle: 'A clear photo and good work pictures help customers choose you.',
      primaryLabel: 'Continue',
      onPrimary: () => _save(next: true),
      onDoItLater: () => context.go('/home'),
      onBack: () => context.pop(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    color: ZervGoColors.navy2,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'SK',
                    style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                ),
                Positioned(
                  bottom: -4,
                  right: -4,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: ZervGoColors.red,
                      shape: BoxShape.circle,
                      border: Border.all(color: Theme.of(context).scaffoldBackgroundColor, width: 2),
                    ),
                    child: const Icon(Icons.camera_alt_outlined, size: 14, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text('Full name', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          TextField(controller: _nameCtrl),
          const SizedBox(height: 14),
          Text('Years of experience', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          TextField(
            controller: _expCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(suffixText: 'years'),
          ),
          const SizedBox(height: 14),
          Text('About you', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          TextField(controller: _aboutCtrl, maxLines: 3, maxLength: 400),
          const SizedBox(height: 10),
          Text('Languages', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['Hindi', 'English', 'Kannada', 'Tamil', 'Telugu'].map((lang) {
              final active = _languages.contains(lang);
              return ChoiceChip(
                label: Text(lang),
                selected: active,
                selectedColor: ZervGoColors.red,
                labelStyle: TextStyle(
                  color: active ? Colors.white : Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                onSelected: (_) {
                  setState(() {
                    if (active && _languages.length > 1) {
                      _languages.remove(lang);
                    } else if (!active) {
                      _languages.add(lang);
                    }
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Text(
            'Work photos (add at least 3 · ${_photos.length} added)',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 4,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemBuilder: (context, idx) {
              if (idx < _photos.length) {
                return Container(
                  decoration: BoxDecoration(
                    color: ZervGoColors.navy2.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: line),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.photo_outlined, size: 22),
                      const SizedBox(height: 4),
                      Text(
                        _photos[idx],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                );
              }
              return InkWell(
                onTap: () => setState(() => _photos.add('Work #${_photos.length + 1}')),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: ZervGoColors.red, style: BorderStyle.solid),
                  ),
                  child: const Icon(Icons.add, color: ZervGoColors.red),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
