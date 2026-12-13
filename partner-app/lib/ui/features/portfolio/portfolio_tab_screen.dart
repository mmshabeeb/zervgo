import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/zervgo_theme.dart';
import '../../../data/repositories/partner_repository.dart';
import '../../core/partner_state.dart';
import '../../core/widgets/zervgo_widgets.dart';

class PortfolioTabScreen extends ConsumerStatefulWidget {
  const PortfolioTabScreen({super.key});

  @override
  ConsumerState<PortfolioTabScreen> createState() => _PortfolioTabScreenState();
}

class _PortfolioTabScreenState extends ConsumerState<PortfolioTabScreen> {
  String _reviewFilter = 'all';

  Future<void> _replyDialog(String reviewId) async {
    final ctrl = TextEditingController();
    String? error;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Reply to review', style: TextStyle(fontWeight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ctrl,
                maxLines: 3,
                maxLength: 300,
                decoration: const InputDecoration(hintText: 'Write a public reply (max 300 chars)'),
              ),
              if (error != null)
                Text(error!, style: const TextStyle(color: ZervGoColors.red, fontSize: 12)),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                try {
                  ref.read(partnerControllerProvider.notifier).replyToReview(reviewId, ctrl.text);
                  Navigator.pop(ctx);
                } on PartnerException catch (e) {
                  setDialogState(() => error = e.message);
                }
              },
              child: const Text('Post reply'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(partnerControllerProvider);
    final profile = state.profile;
    final ctrl = ref.read(partnerControllerProvider.notifier);

    final filteredReviews = state.reviews.where((r) {
      if (_reviewFilter == 'needs_reply') return r.partnerReply == null;
      if (_reviewFilter == 'photos') return r.hasPhotos;
      if (_reviewFilter == 'reported') return r.reported;
      return true;
    }).toList();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [ZervGoColors.navy, ZervGoColors.red]),
              ),
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Portfolio', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                        TextButton.icon(
                          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Cover photo picker ready')),
                          ),
                          icon: const Icon(Icons.camera_alt_outlined, color: Colors.white, size: 16),
                          label: const Text('Change cover', style: TextStyle(color: Colors.white, fontSize: 12)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(color: ZervGoColors.navy2, borderRadius: BorderRadius.circular(16)),
                          alignment: Alignment.center,
                          child: const Text('SK', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(profile.name, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                              Text(
                                'AC Technician · ${profile.yearsExperience} yrs · ${profile.baseAddress.split(',').last.trim()}',
                                style: const TextStyle(color: Colors.white70, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList.list(
              children: [
                const Wrap(
                  spacing: 8,
                  children: [
                    VerifiedBadgeChip(label: 'ID Verified'),
                    VerifiedBadgeChip(label: 'Background Checked'),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => context.push('/setup/profile'),
                        child: const Text('Edit portfolio'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Previewing public customer-facing profile')),
                        ),
                        child: const Text('Preview as customer'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _StatCol(value: '${profile.jobsCompleted}', label: 'Jobs done'),
                        _StatCol(value: '${profile.ratingAvg}', label: 'Rating'),
                        _StatCol(value: '${profile.repeatRatePercent}%', label: 'Repeat'),
                        _StatCol(value: '${profile.medianResponseMinutes} min', label: 'Response'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Work gallery', style: Theme.of(context).textTheme.titleMedium),
                    TextButton(
                      onPressed: () => context.push('/setup/profile'),
                      child: const Text('+ Add work', style: TextStyle(color: ZervGoColors.red, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: state.gallery.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                  ),
                  itemBuilder: (context, idx) {
                    final item = state.gallery[idx];
                    return Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Color(item.colorHex),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Spacer(),
                          const Icon(Icons.photo_outlined, color: Colors.white70),
                          const Spacer(),
                          Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 18),
                Text('Ratings and reviews', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    ('all', 'All'),
                    ('needs_reply', 'Needs reply'),
                    ('photos', 'With photos'),
                    ('reported', 'Reported'),
                  ].map((chip) {
                    final (key, label) = chip;
                    final active = _reviewFilter == key;
                    return ChoiceChip(
                      label: Text(label),
                      selected: active,
                      selectedColor: ZervGoColors.red,
                      labelStyle: TextStyle(
                        color: active ? Colors.white : Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                      onSelected: (_) => setState(() => _reviewFilter = key),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                ...filteredReviews.map((rev) => Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: ZervGoColors.navy2,
                                  radius: 16,
                                  child: Text(rev.customerInitials, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(rev.customerName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                                      Text(rev.dateLabel, style: const TextStyle(fontSize: 11, color: ZervGoColors.textMuted)),
                                    ],
                                  ),
                                ),
                                Text('★ ${rev.rating}', style: const TextStyle(color: ZervGoColors.warning, fontWeight: FontWeight.w800)),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(rev.text, style: const TextStyle(fontSize: 13)),
                            if (rev.partnerReply != null) ...[
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: ZervGoColors.navy2.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Your reply', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                                    const SizedBox(height: 2),
                                    Text(rev.partnerReply!, style: const TextStyle(fontSize: 12.5)),
                                  ],
                                ),
                              ),
                            ] else ...[
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  TextButton(
                                    onPressed: () => _replyDialog(rev.id),
                                    child: const Text('Reply', style: TextStyle(color: ZervGoColors.red, fontWeight: FontWeight.w800)),
                                  ),
                                  TextButton(
                                    onPressed: rev.reported
                                        ? null
                                        : () {
                                            ctrl.reportReview(rev.id);
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              const SnackBar(content: Text('Review reported for admin moderation')),
                                            );
                                          },
                                    child: Text(rev.reported ? 'Reported' : 'Report'),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCol extends StatelessWidget {
  const _StatCol({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 11, color: ZervGoColors.textMuted)),
      ],
    );
  }
}
