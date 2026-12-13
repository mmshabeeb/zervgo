import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/zervgo_theme.dart';
import '../../../data/repositories/partner_repository.dart';
import '../../core/partner_state.dart';
import '../../core/widgets/zervgo_widgets.dart';

class StepCategoriesScreen extends ConsumerStatefulWidget {
  const StepCategoriesScreen({super.key});

  @override
  ConsumerState<StepCategoriesScreen> createState() => _StepCategoriesScreenState();
}

class _StepCategoriesScreenState extends ConsumerState<StepCategoriesScreen> {
  late Set<String> _selected;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _selected = ref.read(partnerControllerProvider).profile.selectedCategoryIds.toSet();
  }

  void _save({required bool next}) {
    try {
      ref.read(partnerControllerProvider.notifier).saveCategories(_selected.toList());
      if (next) {
        context.push('/setup/profile');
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

    final filtered = kAllServiceCategories
        .where((c) => c.name.toLowerCase().contains(_search.toLowerCase()))
        .toList();

    return WizardStepScaffold(
      stepNumber: 1,
      completenessPercent: profile.completenessPercent,
      title: 'What work do you do?',
      subtitle: 'Choose one or more categories (max 5). Customers will find you in each of them.',
      primaryLabel: 'Continue',
      onPrimary: () => _save(next: true),
      onDoItLater: () => context.go('/home'),
      onBack: () => context.pop(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            onChanged: (v) => setState(() => _search = v),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search, size: 20),
              hintText: 'Search categories',
            ),
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: filtered.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 5,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.78,
            ),
            itemBuilder: (context, idx) {
              final cat = filtered[idx];
              final isSelected = _selected.contains(cat.id);
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      setState(() {
                        if (isSelected) {
                          _selected.remove(cat.id);
                        } else if (_selected.length < 5) {
                          _selected.add(cat.id);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Maximum 5 categories allowed')),
                          );
                        }
                      });
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardTheme.color,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected ? ZervGoColors.red : line,
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(cat.icon, color: ZervGoColors.red, size: 22),
                          const SizedBox(height: 6),
                          Text(
                            cat.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, height: 1.15),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (isSelected)
                    Positioned(
                      top: -4,
                      right: -4,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: const BoxDecoration(color: ZervGoColors.red, shape: BoxShape.circle),
                        child: const Icon(Icons.check, size: 12, color: Colors.white),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          Center(
            child: Text(
              '${_selected.length} categories selected',
              style: const TextStyle(color: ZervGoColors.red, fontSize: 12.5, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
