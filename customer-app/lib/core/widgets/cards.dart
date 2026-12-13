import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../theme/tokens.dart';
import '../utils/format.dart';
import 'common.dart';
import 'icons.dart';

class CategoryTile extends StatelessWidget {
  const CategoryTile(this.category,
      {super.key, required this.onTap, this.muted = false, this.compact = false});
  final ServiceCategory category;
  final VoidCallback onTap;
  final bool muted;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Semantics(
      button: true,
      label: category.name,
      child: InkWell(
        borderRadius: BorderRadius.circular(ZRadius.card),
        onTap: onTap,
        child: Opacity(
          opacity: muted ? .5 : 1,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: compact ? 52 : 64,
              height: compact ? 52 : 64,
              decoration: BoxDecoration(
                color: z.surface,
                borderRadius: BorderRadius.circular(compact ? 16 : 20),
                border: Border.all(color: z.line),
              ),
              child: Icon(categoryIcon(category.icon),
                  size: compact ? 24 : 28, color: z.accent),
            ),
            const SizedBox(height: 6),
            Text(category.name,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: compact ? 10.5 : 11.5,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                    color: z.text)),
          ]),
        ),
      ),
    );
  }
}

/// Professional card used on Home, Works, lists and favourites.
class PartnerCard extends StatelessWidget {
  const PartnerCard({
    super.key,
    required this.view,
    required this.onTap,
    required this.onBook,
    this.rank,
    this.trailing,
    this.showAvailability = false,
    this.categoryName,
  });

  final PartnerView view;
  final VoidCallback onTap;
  final VoidCallback onBook;
  final int? rank;
  final Widget? trailing;
  final bool showAvailability;
  final String? categoryName;

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final p = view.partner;
    final unavailable = p.suspended;
    return Opacity(
      opacity: unavailable ? .55 : 1,
      child: ZCard(
        onTap: onTap,
        padding: const EdgeInsets.all(14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (rank != null)
            Padding(
              padding: const EdgeInsets.only(right: 10, top: 14),
              child: Text('$rank',
                  style: TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 16, color: z.textMuted)),
            ),
          Avatar(p.name, size: 52),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                  child: Text(p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 15.5, color: z.text)),
                ),
                if (trailing != null) ...[const Spacer(), trailing!],
              ]),
              const SizedBox(height: 3),
              Row(children: [
                Icon(Icons.star_rounded, size: 15, color: z.warning),
                const SizedBox(width: 2),
                Flexible(
                  child: Text(
                      '${p.rating.toStringAsFixed(1)} rating · ${p.jobs} jobs · ${p.years} yrs',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: z.textSecondary)),
                ),
              ]),
              const SizedBox(height: 2),
              Text(
                  '${categoryName ?? p.skillLabel} · ${view.distanceKm.toStringAsFixed(1)} km · arrives ~${view.etaMin} min',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: z.textSecondary)),
              const SizedBox(height: 8),
              if (unavailable)
                const StatusBadge('No longer available', kind: BadgeKind.neutral)
              else
                TrustBadges(verified: p.verified, background: p.backgroundChecked),
              if (showAvailability) ...[
                const SizedBox(height: 6),
                StatusBadge(p.isAvailableNow ? 'Available now' : 'Busy',
                    kind: p.isAvailableNow ? BadgeKind.success : BadgeKind.pending),
              ],
            ]),
          ),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text.rich(TextSpan(children: [
              TextSpan(
                  text: Money.rupees(p.hourlyPaise),
                  style: TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 17, color: z.text)),
              TextSpan(
                  text: '/hr',
                  style: TextStyle(fontSize: 11, color: z.textSecondary)),
            ])),
            Text('${Money.rupees(p.dailyPaise)}/day',
                style: TextStyle(fontSize: 11, color: z.textSecondary)),
            const SizedBox(height: 10),
            SmallButton(label: 'Book', onPressed: unavailable ? null : onBook),
          ]),
        ]),
      ),
    );
  }
}

/// Section of placeholder partner cards while loading.
class PartnerSkeletons extends StatelessWidget {
  const PartnerSkeletons({super.key, this.count = 2});
  final int count;
  @override
  Widget build(BuildContext context) =>
      SkeletonCardList(count: count, height: 116);
}
