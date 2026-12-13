import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import '../../core/widgets/brand.dart';
import '../../core/widgets/cards.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import '../../state/providers.dart';

/// 8. Home
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final z = context.z;
    final loc = ref.watch(serviceLocationProvider);
    final cats = ref.watch(categoriesProvider);
    final top = ref.watch(topRatedProvider);
    final active = ref.watch(activeOrderProvider);
    final unreadN = ref.watch(unreadNotificationsProvider);

    return Scaffold(
      body: RefreshIndicator(
        color: ZColors.red,
        onRefresh: () async {
          ref.invalidate(categoriesProvider);
          ref.invalidate(topRatedProvider);
          await ref.read(topRatedProvider.future);
        },
        child: ListView(padding: EdgeInsets.zero, children: [
          // ---- Header ------------------------------------------------------
          HeroBox(
            padding: EdgeInsets.fromLTRB(ZSpace.screenPad,
                MediaQuery.paddingOf(context).top + 10, ZSpace.screenPad, 56),
            child: Column(children: [
              Row(children: [
                const ZLogoMark(width: 40, forceDark: true),
                Expanded(
                  child: InkWell(
                    onTap: () => context.push('/location'),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: ZLayout.minTouch),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text('Service at',
                            style: TextStyle(
                                fontSize: 11, color: Colors.white.withValues(alpha: .7))),
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          Flexible(
                            child: Text(loc.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14)),
                          ),
                          const Icon(Icons.keyboard_arrow_down_rounded,
                              color: Colors.white, size: 20),
                        ]),
                      ]),
                    ),
                  ),
                ),
                Stack(clipBehavior: Clip.none, children: [
                  IconButton(
                    tooltip: 'Notifications',
                    onPressed: () => context.push('/notifications'),
                    style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: .12),
                        minimumSize: const Size(44, 44)),
                    icon: const Icon(Icons.notifications_none_rounded, color: Colors.white),
                  ),
                  if (unreadN > 0)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                              color: ZColors.redOnDark,
                              shape: BoxShape.circle,
                              border: Border.all(color: ZColors.navy, width: 1.5))),
                    ),
                ]),
              ]),
              const SizedBox(height: 18),
              const Text.rich(
                TextSpan(children: [
                  TextSpan(text: 'What service do you need\n'),
                  TextSpan(text: 'today?', style: TextStyle(color: ZColors.redOnDark)),
                ]),
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w800, fontSize: 26, height: 1.2),
              ),
            ]),
          ),
          // ---- Floating search ---------------------------------------------
          Transform.translate(
            offset: const Offset(0, -26),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: ZSpace.screenPad),
              child: Semantics(
                button: true,
                label: 'Search services and professionals',
                child: Material(
                  color: z.surface,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(ZRadius.card),
                      side: BorderSide(color: z.line)),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(ZRadius.card),
                    onTap: () => context.push('/search'),
                    child: SizedBox(
                      height: 52,
                      child: Row(children: [
                        const SizedBox(width: 14),
                        Icon(Icons.search_rounded, color: z.textMuted),
                        const SizedBox(width: 10),
                        Expanded(
                            child: Text('Search electrician, cook, driver',
                                style: TextStyle(color: z.textMuted, fontSize: 14))),
                        Container(
                          margin: const EdgeInsets.all(7),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              color: ZColors.red,
                              borderRadius: BorderRadius.circular(ZRadius.input)),
                          child: const Text('Search',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13)),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -26),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // ---- Popular services ------------------------------------------
              SectionHeader('Popular services',
                  action: 'See all 30', onAction: () => context.go('/works')),
              cats.when(
                loading: () => const Padding(
                    padding: EdgeInsets.symmetric(horizontal: ZSpace.screenPad),
                    child: _GridSkeleton()),
                error: (e, _) =>
                    ErrorState(error: e, onRetry: () => ref.invalidate(categoriesProvider)),
                data: (list) => _PopularGrid(list),
              ),
              const SizedBox(height: 12),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: ZSpace.screenPad),
                child: Wrap(spacing: 8, runSpacing: 8, children: [
                  StatusBadge('ID Verified', kind: BadgeKind.success, icon: Icons.verified_outlined),
                  StatusBadge('Background Checked', kind: BadgeKind.info, icon: Icons.shield_outlined),
                  StatusBadge('Service OTP', kind: BadgeKind.pending, icon: Icons.lock_outline_rounded),
                ]),
              ),
              // ---- Active booking ---------------------------------------------
              if (active != null) ...[
                SectionHeader('Your active booking',
                    action: 'Details', onAction: () => context.push('/orders/${active.id}')),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: ZSpace.screenPad),
                  child: _ActiveBookingCard(order: active),
                ),
              ],
              // ---- Top rated -----------------------------------------------------
              SectionHeader('Top rated near you',
                  action: 'Filter', onAction: () => context.push('/partners?kind=top')),
              top.when(
                loading: () => const PartnerSkeletons(),
                error: (e, _) =>
                    ErrorState(error: e, onRetry: () => ref.invalidate(topRatedProvider)),
                data: (list) => list.isEmpty
                    ? SizedBox(
                        height: 320,
                        child: EmptyState(
                          icon: Icons.location_off_outlined,
                          title: 'We are not live here yet',
                          message:
                              'No professionals are available in this area right now. We will let you know when we launch.',
                          actionLabel: 'Notify me',
                          onAction: () => showToast(
                              context, 'Done! We will notify you when we are live here.'),
                        ),
                      )
                    : Padding(
                        padding: const EdgeInsets.symmetric(horizontal: ZSpace.screenPad),
                        child: Column(children: [
                          for (final v in list.take(3))
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: PartnerCard(
                                view: v,
                                onTap: () => context.push('/partners/${v.partner.id}'),
                                onBook: () => context.push('/partners/${v.partner.id}'),
                              ),
                            ),
                        ]),
                      ),
              ),
              // ---- Support strip --------------------------------------------------
              Padding(
                padding: const EdgeInsets.fromLTRB(ZSpace.screenPad, 8, ZSpace.screenPad, 24),
                child: Material(
                  color: z.isDark ? ZColors.navy : ZColors.navy,
                  borderRadius: BorderRadius.circular(ZRadius.card),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(ZRadius.card),
                    onTap: () {
                      final c = ref.read(actionsProvider).support();
                      context.push('/messages/${c.id}');
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(children: [
                        const Icon(Icons.headset_mic_outlined, color: Colors.white, size: 28),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('24/7 customer support',
                                style: TextStyle(
                                    color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
                            SizedBox(height: 2),
                            Text('Chat or call us any time from your order.',
                                style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 12.5)),
                          ]),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: Colors.white),
                      ]),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _GridSkeleton extends StatelessWidget {
  const _GridSkeleton();
  @override
  Widget build(BuildContext context) => GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: .86,
        children: List.generate(8, (_) => const Skeleton(radius: 20)),
      );
}

class _PopularGrid extends StatelessWidget {
  const _PopularGrid(this.cats);
  final List<ServiceCategory> cats;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final first = cats.take(7).toList();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: ZSpace.screenPad),
      child: GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 10,
        childAspectRatio: .82,
        children: [
          for (final c in first)
            CategoryTile(c, onTap: () => context.push('/category/${c.id}')),
          Semantics(
            button: true,
            label: 'More services',
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => context.go('/works'),
              child: Column(children: [
                Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: ZColors.red, borderRadius: BorderRadius.circular(20)),
                  child: Text('+${(cats.length - 7).clamp(0, 99)}',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
                ),
                const SizedBox(height: 6),
                Text('More',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: z.text)),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveBookingCard extends StatelessWidget {
  const _ActiveBookingCard({required this.order});
  final Order order;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final o = order;
    final status = switch (o.status) {
      OrderStatus.onTheWay => 'Arriving in ${o.etaMin ?? '--'} min',
      _ => o.status.customerLabel,
    };
    return ZCard(
      onTap: () => context.push('/orders/${o.id}'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text('${o.serviceName} · ${_short(o.partnerName)}',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: z.text)),
          ),
          Text('Stage ${o.stage} of 6',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: z.success)),
        ]),
        const SizedBox(height: 2),
        Text(status, style: TextStyle(fontSize: 12.5, color: z.textSecondary)),
        const SizedBox(height: 14),
        StageBar(stage: o.stage),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: Text(
                o.serviceOtp != null
                    ? 'Share Service OTP on arrival'
                    : 'Service OTP appears when your professional arrives',
                style: TextStyle(fontSize: 12, color: z.textSecondary)),
          ),
          if (o.serviceOtp != null) OtpDisplay(o.serviceOtp!),
        ]),
      ]),
    );
  }

  String _short(String n) {
    final p = n.split(' ');
    return p.length < 2 ? n : '${p.first} ${p.last[0]}.';
  }
}
