import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/cards.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import '../../state/providers.dart';

/// 10. Partner profile
class PartnerProfileScreen extends ConsumerWidget {
  const PartnerProfileScreen({super.key, required this.partnerId});
  final String partnerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final res = ref.watch(partnerProvider(partnerId));
    return res.when(
      loading: () => Scaffold(
          appBar: zAppBar(context, ''),
          body: const Padding(padding: EdgeInsets.all(16), child: SkeletonCardList(count: 4, height: 120))),
      error: (e, _) => Scaffold(
          appBar: zAppBar(context, ''),
          body: ErrorState(error: e, onRetry: () => ref.invalidate(partnerProvider(partnerId)))),
      data: (v) => _Body(view: v),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.view});
  final PartnerView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final z = context.z;
    final p = view.partner;
    final fav = ref.watch(favoritesProvider).contains(p.id);
    final reviews = ref.watch(reviewsProvider(p.id));
    final cat = ref.watch(categoriesProvider).value?.where((c) => c.id == p.categoryId).firstOrNull;

    if (p.suspended) return _Unavailable(partner: p);

    final outside = !view.inRange;
    final canBookNow = p.isAvailableNow;

    return Scaffold(
      body: Column(children: [
        Expanded(
          child: ListView(padding: EdgeInsets.zero, children: [
            HeroBox(
              padding: EdgeInsets.fromLTRB(
                  ZSpace.screenPad, MediaQuery.paddingOf(context).top + 8, ZSpace.screenPad, 64),
              child: Column(children: [
                Row(children: [
                  _CircleBtn(
                      icon: Icons.chevron_left,
                      label: 'Back',
                      onTap: () => context.canPop() ? context.pop() : context.go('/home')),
                  const Spacer(),
                  _CircleBtn(
                    icon: fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    label: fav ? 'Remove from favorites' : 'Add to favorites',
                    color: fav ? ZColors.redOnDark : Colors.white,
                    onTap: () async {
                      try {
                        final on = await ref.read(favoritesProvider.notifier).toggle(p.id);
                        if (context.mounted) {
                          showToast(context, on ? 'Added to favorites' : 'Removed from favorites');
                        }
                      } catch (e) {
                        if (context.mounted) showToast(context, errorText(e), error: true);
                      }
                    },
                  ),
                ]),
                const SizedBox(height: 4),
                Avatar(p.name, size: 84, large: true),
                const SizedBox(height: 12),
                Text(p.name,
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w800, fontSize: 22)),
                const SizedBox(height: 2),
                Text('${cat?.name ?? p.skillLabel} · ${p.years} yrs experience',
                    style: TextStyle(color: Colors.white.withValues(alpha: .8), fontSize: 13)),
                const SizedBox(height: 6),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.star_rounded, color: ZColors.warning, size: 18),
                  const SizedBox(width: 4),
                  Text('${p.rating.toStringAsFixed(1)} (${p.reviewCount} reviews)',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                ]),
              ]),
            ),
            Transform.translate(
              offset: const Offset(0, -38),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: ZSpace.screenPad),
                child: ZCard(
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
                  child: Row(children: [
                    _Stat('${p.jobs}', 'Jobs done'),
                    _Stat('${p.years} yrs', 'Experience'),
                    _Stat('${view.distanceKm.toStringAsFixed(1)} km', 'Away'),
                    _Stat('~${view.etaMin} min', 'Arrival'),
                  ]),
                ),
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -26),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: ZSpace.screenPad),
                  child: Wrap(spacing: 8, runSpacing: 8, children: [
                    TrustBadges(verified: p.verified, background: p.backgroundChecked),
                    StatusBadge(p.isAvailableNow ? 'Available now' : 'Not available now',
                        kind: p.isAvailableNow ? BadgeKind.success : BadgeKind.pending),
                  ]),
                ),
                if (outside)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(ZSpace.screenPad, 14, ZSpace.screenPad, 0),
                    child: ZCard(
                      color: z.danger.withValues(alpha: .08),
                      borderColor: z.danger.withValues(alpha: .4),
                      child: Row(children: [
                        Icon(Icons.location_off_outlined, color: z.danger),
                        const SizedBox(width: 10),
                        Expanded(
                            child: Text(
                                'Outside service area. ${p.name.split(' ').first} serves up to ${p.radiusKm} km from their base.',
                                style: TextStyle(fontSize: 13, color: z.text))),
                      ]),
                    ),
                  ),
                const SectionHeader('About'),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: ZSpace.screenPad),
                  child: Text(p.about,
                      style: TextStyle(fontSize: 14, height: 1.5, color: z.textSecondary)),
                ),
                const SectionHeader('Skills'),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: ZSpace.screenPad),
                  child: Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final s in p.skills) PillChip(s),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(ZSpace.screenPad, 14, ZSpace.screenPad, 0),
                  child: Text('Speaks ${p.languages.join(', ')}',
                      style: TextStyle(fontSize: 12.5, color: z.textSecondary)),
                ),
                const SectionHeader('Work gallery'),
                SizedBox(
                  height: 96,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: ZSpace.screenPad),
                    itemCount: p.galleryCount.clamp(0, 6),
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (_, i) => Semantics(
                      button: true,
                      label: 'Open work photo ${i + 1}',
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(
                            fullscreenDialog: true,
                            builder: (_) => _GalleryViewer(count: p.galleryCount, initial: i))),
                        child: Container(
                          width: 112,
                          decoration: BoxDecoration(
                            color: z.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: z.line),
                          ),
                          child: Icon(Icons.image_outlined, color: z.textMuted, size: 30),
                        ),
                      ),
                    ),
                  ),
                ),
                SectionHeader('Reviews',
                    action: 'See all', onAction: () => context.push('/partners/${p.id}/reviews')),
                reviews.when(
                  loading: () => const SkeletonCardList(count: 2, height: 84),
                  error: (e, _) => ErrorState(error: e),
                  data: (list) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: ZSpace.screenPad),
                    child: Column(children: [
                      for (final r in list.take(2))
                        Padding(padding: const EdgeInsets.only(bottom: 10), child: ReviewTile(r)),
                    ]),
                  ),
                ),
                const SizedBox(height: 24),
              ]),
            ),
          ]),
        ),
        StickyBar(
          child: Row(children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text.rich(TextSpan(children: [
                TextSpan(
                    text: Money.rupees(p.hourlyPaise),
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: z.text)),
                TextSpan(text: '/hr', style: TextStyle(fontSize: 12, color: z.textSecondary)),
              ])),
              Text('${Money.rupees(p.dailyPaise)}/day',
                  style: TextStyle(fontSize: 12, color: z.textSecondary)),
            ]),
            const SizedBox(width: 20),
            Expanded(
              child: PrimaryButton(
                label: outside ? 'Outside service area' : (canBookNow ? 'Book now' : 'Schedule'),
                onPressed: outside
                    ? null
                    : () {
                        ref.read(bookingDraftProvider.notifier).start(p);
                        context.push('/book/${p.id}');
                      },
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _Unavailable extends ConsumerWidget {
  const _Unavailable({required this.partner});
  final Partner partner;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final similar = ref.watch(partnersProvider(PartnerQuery(categoryId: partner.categoryId)));
    return Scaffold(
      appBar: zAppBar(context, partner.name),
      body: ListView(padding: const EdgeInsets.all(ZSpace.screenPad), children: [
        const SizedBox(height: 24),
        const SizedBox(
          height: 200,
          child: EmptyState(
              icon: Icons.person_off_outlined,
              title: 'No longer available',
              message: 'This professional is not taking bookings right now. Here are similar professionals.'),
        ),
        similar.when(
          loading: () => const PartnerSkeletons(),
          error: (e, _) => ErrorState(error: e),
          data: (list) => Column(children: [
            for (final v in list.where((e) => e.partner.id != partner.id).take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: PartnerCard(
                  view: v,
                  onTap: () => context.pushReplacement('/partners/${v.partner.id}'),
                  onBook: () => context.pushReplacement('/partners/${v.partner.id}'),
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}

class _CircleBtn extends StatelessWidget {
  const _CircleBtn(
      {required this.icon, required this.label, required this.onTap, this.color = Colors.white});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: label,
        onPressed: onTap,
        style: IconButton.styleFrom(
            backgroundColor: Colors.white.withValues(alpha: .14),
            minimumSize: const Size(44, 44)),
        icon: Icon(icon, color: color),
      );
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Expanded(
      child: Column(children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: z.text)),
        ),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 11, color: z.textSecondary)),
      ]),
    );
  }
}

class ReviewTile extends StatelessWidget {
  const ReviewTile(this.r, {super.key});
  final Review r;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return ZCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Text(r.author,
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: z.text))),
          RatingText(r.rating.toDouble(), size: 12.5),
        ]),
        const SizedBox(height: 6),
        Text(r.text, style: TextStyle(fontSize: 13.5, height: 1.4, color: z.textSecondary)),
        if (r.hasPhotos)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(children: [
              Icon(Icons.photo_outlined, size: 14, color: z.textMuted),
              const SizedBox(width: 4),
              Text('With photos', style: TextStyle(fontSize: 11.5, color: z.textMuted)),
            ]),
          ),
        if (r.partnerReply != null)
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: z.bg, borderRadius: BorderRadius.circular(ZRadius.input)),
            child: Text('Reply: ${r.partnerReply}',
                style: TextStyle(fontSize: 12.5, color: z.textSecondary)),
          ),
        const SizedBox(height: 6),
        Text(DateFormat('d MMM yyyy').format(r.at),
            style: TextStyle(fontSize: 11, color: z.textMuted)),
      ]),
    );
  }
}

/// Complete reviews list with filters (5, 4, 3, with photos).
class ReviewsScreen extends ConsumerStatefulWidget {
  const ReviewsScreen({super.key, required this.partnerId});
  final String partnerId;
  @override
  ConsumerState<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends ConsumerState<ReviewsScreen> {
  String _f = 'all';
  @override
  Widget build(BuildContext context) {
    final res = ref.watch(reviewsProvider(widget.partnerId));
    return Scaffold(
      appBar: zAppBar(context, 'Reviews'),
      body: res.when(
        loading: () => const Padding(padding: EdgeInsets.only(top: 12), child: SkeletonCardList(count: 4, height: 96)),
        error: (e, _) => ErrorState(error: e),
        data: (all) {
          final list = all.where((r) {
            return switch (_f) {
              '5' => r.rating == 5,
              '4' => r.rating == 4,
              '3' => r.rating == 3,
              'photos' => r.hasPhotos,
              _ => true,
            };
          }).toList();
          return Column(children: [
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.all(ZSpace.screenPad).copyWith(top: 4, bottom: 4),
                children: [
                  for (final f in const [
                    ('all', 'All'),
                    ('5', '5 stars'),
                    ('4', '4 stars'),
                    ('3', '3 stars'),
                    ('photos', 'With photos')
                  ]) ...[
                    PillChip(f.$2, selected: _f == f.$1, onTap: () => setState(() => _f = f.$1)),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? const EmptyState(icon: Icons.rate_review_outlined, title: 'No reviews match')
                  : ListView.separated(
                      padding: const EdgeInsets.all(ZSpace.screenPad),
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => ReviewTile(list[i]),
                    ),
            ),
          ]);
        },
      ),
    );
  }
}

class _GalleryViewer extends StatelessWidget {
  const _GalleryViewer({required this.count, required this.initial});
  final int count;
  final int initial;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Work gallery', style: TextStyle(color: Colors.white)),
        leading: IconButton(
            tooltip: 'Close',
            icon: const Icon(Icons.close_rounded, color: Colors.white),
            onPressed: () => Navigator.pop(context)),
      ),
      body: PageView.builder(
        controller: PageController(initialPage: initial),
        itemCount: count,
        itemBuilder: (_, i) => Center(
          child: InteractiveViewer(
            child: Container(
              margin: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                  color: ZColors.navy2, borderRadius: BorderRadius.circular(24)),
              alignment: Alignment.center,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.image_outlined, color: Colors.white54, size: 64),
                const SizedBox(height: 8),
                Text('Photo ${i + 1} of $count',
                    style: const TextStyle(color: Colors.white70)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
