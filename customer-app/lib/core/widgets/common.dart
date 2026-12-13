import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../data/models.dart';
import '../theme/tokens.dart';
import '../utils/format.dart';

// ---------------------------------------------------------------------------
// Buttons
// ---------------------------------------------------------------------------

class PrimaryButton extends StatelessWidget {
  const PrimaryButton(
      {super.key, required this.label, this.onPressed, this.loading = false, this.icon});
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: loading ? null : onPressed,
      child: loading
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
          : Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ]),
    );
  }
}

class SecondaryButton extends StatelessWidget {
  const SecondaryButton(
      {super.key, required this.label, this.onPressed, this.icon, this.destructive = false});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return OutlinedButton(
      onPressed: onPressed,
      style: destructive
          ? OutlinedButton.styleFrom(
              foregroundColor: z.danger, side: BorderSide(color: z.danger))
          : null,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
      ]),
    );
  }
}

class SmallButton extends StatelessWidget {
  const SmallButton({super.key, required this.label, this.onPressed, this.filled = true, this.icon});
  final String label;
  final VoidCallback? onPressed;
  final bool filled;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: ZLayout.minTouch, minWidth: 64),
      child: Material(
        color: filled ? ZColors.red : Colors.transparent,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ZRadius.button),
            side: filled ? BorderSide.none : BorderSide(color: z.line)),
        child: InkWell(
          borderRadius: BorderRadius.circular(ZRadius.button),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: filled ? Colors.white : z.text),
                const SizedBox(width: 6)
              ],
              Text(label,
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: filled ? Colors.white : z.text)),
            ]),
          ),
        ),
      ),
    );
  }
}

class ZBackButton extends StatelessWidget {
  const ZBackButton({super.key, this.onPressed});
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Center(
        child: Semantics(
          button: true,
          label: 'Back',
          child: Material(
            color: z.surface,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(ZRadius.input),
                side: BorderSide(color: z.line)),
            child: InkWell(
              borderRadius: BorderRadius.circular(ZRadius.input),
              onTap: onPressed ??
                  () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/home');
                    }
                  },
              child: SizedBox(
                  width: ZLayout.minTouch - 4,
                  height: ZLayout.minTouch - 4,
                  child: Icon(Icons.chevron_left, color: z.text)),
            ),
          ),
        ),
      ),
    );
  }
}

AppBar zAppBar(BuildContext context, String title,
    {List<Widget>? actions, bool back = true}) {
  return AppBar(
    title: Text(title),
    leading: back ? const ZBackButton() : null,
    leadingWidth: 56,
    automaticallyImplyLeading: false,
    actions: actions,
  );
}

// ---------------------------------------------------------------------------
// Cards, chips, badges
// ---------------------------------------------------------------------------

class ZCard extends StatelessWidget {
  const ZCard(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(ZSpace.lg),
      this.onTap,
      this.color,
      this.borderColor,
      this.margin});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final box = Material(
      color: color ?? z.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ZRadius.card),
        side: BorderSide(color: borderColor ?? z.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
    );
    return margin == null ? box : Padding(padding: margin!, child: box);
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Padding(
      padding: const EdgeInsets.fromLTRB(ZSpace.screenPad, 22, ZSpace.screenPad, 10),
      child: Row(children: [
        Expanded(
            child: Text(title,
                style: TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w800, color: z.text))),
        if (action != null)
          InkWell(
            onTap: onAction,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: ZLayout.minTouch),
              child: Align(
                alignment: Alignment.centerRight,
                widthFactor: 1,
                child: Text(action!,
                    style: TextStyle(
                        color: z.accent, fontWeight: FontWeight.w800, fontSize: 12.5)),
              ),
            ),
          ),
      ]),
    );
  }
}

class PillChip extends StatelessWidget {
  const PillChip(this.label,
      {super.key, this.selected = false, this.onTap, this.icon, this.enabled = true});
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final fg = selected ? Colors.white : (enabled ? z.text : z.textMuted);
    return Opacity(
      opacity: enabled ? 1 : .5,
      child: Material(
        color: selected ? ZColors.red : z.surface,
        shape: StadiumBorder(
            side: BorderSide(color: selected ? ZColors.red : z.line)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: enabled ? onTap : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: ZLayout.minTouch - 6),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[Icon(icon, size: 16, color: fg), const SizedBox(width: 6)],
                Text(label,
                    style: TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w700, color: fg)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

enum BadgeKind { success, pending, danger, info, neutral }

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.label, {super.key, this.kind = BadgeKind.neutral, this.icon});
  final String label;
  final BadgeKind kind;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final c = switch (kind) {
      BadgeKind.success => z.success,
      BadgeKind.pending => z.warning,
      BadgeKind.danger => z.danger,
      BadgeKind.info => z.info,
      BadgeKind.neutral => z.textSecondary,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: z.isDark ? .18 : .12),
        borderRadius: BorderRadius.circular(ZRadius.chip),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 12, color: c), const SizedBox(width: 4)],
        Text(label,
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: c)),
      ]),
    );
  }
}

BadgeKind badgeKindFor(OrderStatus s) => switch (s) {
      OrderStatus.invoiced || OrderStatus.completed => BadgeKind.success,
      OrderStatus.requested || OrderStatus.paymentPending => BadgeKind.pending,
      OrderStatus.cancelled || OrderStatus.declined || OrderStatus.expired => BadgeKind.danger,
      _ => BadgeKind.info,
    };

class TrustBadges extends StatelessWidget {
  const TrustBadges({super.key, this.verified = true, this.background = true});
  final bool verified;
  final bool background;
  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 6, runSpacing: 6, children: [
      if (verified)
        const StatusBadge('ID Verified', kind: BadgeKind.success, icon: Icons.verified_outlined),
      if (background)
        const StatusBadge('Background Checked',
            kind: BadgeKind.info, icon: Icons.shield_outlined),
    ]);
  }
}

class Avatar extends StatelessWidget {
  const Avatar(this.name, {super.key, this.size = 48, this.large = false});
  final String name;
  final double size;
  final bool large;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: z.isDark ? ZColors.navy2 : ZColors.navy,
        borderRadius: BorderRadius.circular(large ? ZRadius.avatarLg : ZRadius.avatarSm),
      ),
      child: Text(Fmt.initials(name),
          style: TextStyle(
              color: Colors.white, fontWeight: FontWeight.w800, fontSize: size * .34)),
    );
  }
}

class RatingText extends StatelessWidget {
  const RatingText(this.rating, {super.key, this.count, this.size = 13});
  final double rating;
  final int? count;
  final double size;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.star_rounded, size: size + 3, color: z.warning),
      const SizedBox(width: 3),
      Text(rating.toStringAsFixed(1),
          style: TextStyle(fontSize: size, fontWeight: FontWeight.w800, color: z.text)),
      if (count != null)
        Text(' ($count)',
            style: TextStyle(fontSize: size - 1, color: z.textSecondary)),
    ]);
  }
}

class StarPicker extends StatelessWidget {
  const StarPicker({super.key, required this.value, required this.onChanged, this.size = 40});
  final int value;
  final ValueChanged<int> onChanged;
  final double size;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      for (var i = 1; i <= 5; i++)
        Semantics(
          button: true,
          label: '$i star${i == 1 ? '' : 's'}',
          selected: i <= value,
          child: IconButton(
            iconSize: size,
            onPressed: () => onChanged(i),
            icon: Icon(i <= value ? Icons.star_rounded : Icons.star_outline_rounded,
                color: i <= value ? z.warning : z.textMuted),
          ),
        ),
    ]);
  }
}

// ---------------------------------------------------------------------------
// Six-stage tracker
// ---------------------------------------------------------------------------

const kStageTitles = [
  'Booking confirmed',
  'Professional on the way',
  'Professional arrived',
  'Work in progress',
  'Work completed',
  'Invoice generated',
];

/// Compact 6-segment tracker (stage 1..6; 0 = none yet).
class StageBar extends StatelessWidget {
  const StageBar({super.key, required this.stage});
  final int stage;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Semantics(
      label: 'Stage $stage of 6',
      child: Row(children: [
        for (var i = 1; i <= 6; i++) ...[
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < stage
                  ? z.brand
                  : i == stage
                      ? ZColors.red
                      : z.line,
            ),
          ),
          if (i < 6)
            Expanded(
                child: Container(
                    height: 2, color: i < stage ? z.brand : z.line)),
        ],
      ]),
    );
  }
}

class OtpDisplay extends StatelessWidget {
  const OtpDisplay(this.code, {super.key, this.large = false});
  final String code;
  final bool large;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Semantics(
      label: 'Service OTP ${code.split('').join(' ')}',
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (final d in code.split(''))
          Container(
            width: large ? 52 : 26,
            height: large ? 62 : 32,
            margin: EdgeInsets.symmetric(horizontal: large ? 5 : 2),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: z.isDark ? ZColors.navy : ZColors.lightBg,
              borderRadius: BorderRadius.circular(large ? 14 : 8),
              border: Border.all(color: large ? ZColors.red : z.line, width: large ? 1.6 : 1),
            ),
            child: Text(d,
                style: TextStyle(
                    fontSize: large ? 30 : 15,
                    fontWeight: FontWeight.w800,
                    color: z.accent)),
          ),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// Loading / empty / error
// ---------------------------------------------------------------------------

class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.width, this.height = 16, this.radius = 10});
  final double? width;
  final double height;
  final double radius;
  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))
        ..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: Color.lerp(z.line, z.surface, .25 + .5 * _c.value),
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}

class SkeletonCardList extends StatelessWidget {
  const SkeletonCardList({super.key, this.count = 3, this.height = 112});
  final int count;
  final double height;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: ZSpace.screenPad),
        child: Column(children: [
          for (var i = 0; i < count; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Skeleton(height: height, radius: ZRadius.card),
            ),
        ]),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState(
      {super.key,
      required this.icon,
      required this.title,
      this.message,
      this.actionLabel,
      this.onAction});
  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
                color: z.surface,
                shape: BoxShape.circle,
                border: Border.all(color: z.line)),
            child: Icon(icon, size: 32, color: z.textMuted),
          ),
          const SizedBox(height: 16),
          Text(title,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: z.text)),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(message!,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: z.textSecondary, height: 1.4)),
          ],
          if (actionLabel != null) ...[
            const SizedBox(height: 18),
            SizedBox(
                width: 200,
                child: PrimaryButton(label: actionLabel!, onPressed: onAction)),
          ],
        ]),
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.error, this.onRetry});
  final Object error;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.wifi_off_rounded,
      title: 'Something went wrong',
      message: error is ApiException
          ? (error as ApiException).message
          : 'Check your connection and try again.',
      actionLabel: onRetry == null ? null : 'Retry',
      onAction: onRetry,
    );
  }
}

// ---------------------------------------------------------------------------
// Misc helpers
// ---------------------------------------------------------------------------

class PriceRow extends StatelessWidget {
  const PriceRow(this.label, this.value,
      {super.key, this.bold = false, this.valueColor});
  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
            child: Text(label,
                style: TextStyle(
                    fontSize: bold ? 15 : 13,
                    fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
                    color: bold ? z.text : z.textSecondary))),
        const SizedBox(width: 12),
        Text(value,
            style: TextStyle(
                fontSize: bold ? 17 : 13.5,
                fontWeight: FontWeight.w800,
                color: valueColor ?? z.text)),
      ]),
    );
  }
}

/// Bottom bar pinned to the screen bottom (sticky CTA).
class StickyBar extends StatelessWidget {
  const StickyBar({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Container(
      decoration: BoxDecoration(
          color: z.surface, border: Border(top: BorderSide(color: z.line))),
      padding: EdgeInsets.fromLTRB(ZSpace.screenPad, 12, ZSpace.screenPad,
          12 + MediaQuery.of(context).padding.bottom * 0),
      child: SafeArea(top: false, child: child),
    );
  }
}

void showToast(BuildContext context, String message, {bool error = false}) {
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    content: Text(message),
    backgroundColor: error ? ZColors.red : ZColors.navy2,
  ));
}

String errorText(Object e) =>
    e is ApiException ? e.message : 'Something went wrong. Please try again.';

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  bool destructive = false,
}) async {
  final z = context.z;
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
      content: Text(message, style: TextStyle(color: z.textSecondary, height: 1.4)),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(cancelLabel, style: TextStyle(color: z.textSecondary))),
        TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(confirmLabel,
                style: TextStyle(color: destructive ? z.danger : z.accent))),
      ],
    ),
  );
  return r ?? false;
}

/// Hero gradient used on headers.
class HeroBox extends StatelessWidget {
  const HeroBox({super.key, required this.child, this.padding, this.bottomRadius = 26});
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double bottomRadius;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [z.heroStart, z.heroEnd],
        ),
        borderRadius:
            BorderRadius.vertical(bottom: Radius.circular(bottomRadius)),
      ),
      child: child,
    );
  }
}

class NumericFormatter {
  static final digits = FilteringTextInputFormatter.digitsOnly;
}
