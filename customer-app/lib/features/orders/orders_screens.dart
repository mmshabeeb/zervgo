import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/map_pane.dart';
import '../../data/models.dart';
import '../../data/pricing.dart';
import '../../state/providers.dart';
import '../booking/confirm_pay_screens.dart' show showPaymentSheet;

String _firstName(String n) => n.split(' ').first;

Future<void> _maskedCall(BuildContext context, Order o) async {
  final ok = await confirmDialog(context,
      title: 'Call ${_firstName(o.partnerName)}?',
      message:
          'ZervGo connects you through a private number. ${_firstName(o.partnerName)} will not see your phone number.',
      confirmLabel: 'Call');
  if (ok && context.mounted) {
    showToast(context, 'Connecting your call through ZervGoâ€¦');
  }
}

/// 16. My orders (Bookings tab)
class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});
  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final all = ref.watch(ordersProvider);
    final ongoing = all.where((o) => o.status.isOngoing).toList();
    final completed = all
        .where((o) => o.status == OrderStatus.completed || o.status == OrderStatus.invoiced)
        .toList();
    final cancelled = all.where((o) => o.status.isTerminalFailure).toList();
    // "Past orders" shown under Ongoing as in the design.
    final past = completed.take(2).toList();

    Widget list(List<Order> orders, String emptyTitle, String emptyMsg, {List<Order>? extraPast}) {
      if (orders.isEmpty && (extraPast == null || extraPast.isEmpty)) {
        return EmptyState(
            icon: Icons.receipt_long_outlined,
            title: emptyTitle,
            message: emptyMsg,
            actionLabel: 'Book a service',
            onAction: () => context.go('/works'));
      }
      return ListView(padding: const EdgeInsets.all(ZSpace.screenPad), children: [
        for (final o in orders)
          Padding(padding: const EdgeInsets.only(bottom: 12), child: OrderCard(order: o)),
        if (extraPast != null && extraPast.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 10),
            child: Text('Past orders',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: z.text)),
          ),
          for (final o in extraPast)
            Padding(padding: const EdgeInsets.only(bottom: 12), child: OrderCard(order: o)),
        ],
      ]);
    }

    return Scaffold(
      appBar: zAppBar(context, 'My orders', back: false),
      body: Column(children: [
        Container(
          margin: const EdgeInsets.fromLTRB(ZSpace.screenPad, 4, ZSpace.screenPad, 8),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
              color: z.surface,
              borderRadius: BorderRadius.circular(ZRadius.input + 2),
              border: Border.all(color: z.line)),
          child: TabBar(
            controller: _tabs,
            dividerColor: Colors.transparent,
            indicatorSize: TabBarIndicatorSize.tab,
            indicator: BoxDecoration(
                color: ZColors.red, borderRadius: BorderRadius.circular(ZRadius.input)),
            labelColor: Colors.white,
            unselectedLabelColor: z.textSecondary,
            labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
            tabs: [
              Tab(height: 40, text: 'Ongoing${ongoing.isEmpty ? '' : ' (${ongoing.length})'}'),
              const Tab(height: 40, text: 'Completed'),
              const Tab(height: 40, text: 'Cancelled'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(controller: _tabs, children: [
            list(ongoing, 'No ongoing bookings', 'Book a professional and track them here.',
                extraPast: past),
            list(completed, 'No completed orders yet', 'Your finished jobs and invoices appear here.'),
            list(cancelled, 'No cancelled orders', 'Cancelled or declined requests appear here.'),
          ]),
        ),
      ]),
    );
  }
}

class OrderCard extends ConsumerWidget {
  const OrderCard({super.key, required this.order});
  final Order order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final z = context.z;
    final o = order;
    final ongoing = o.status.isOngoing;
    return ZCard(
      onTap: () => context.push('/orders/${o.id}'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${o.serviceName} Â· ${_firstName(o.partnerName)} ${o.partnerName.split(' ').last[0]}.',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: z.text)),
              const SizedBox(height: 2),
              Text(
                  ongoing
                      ? '${o.scheduleLabel} Â· Order #${o.id}'
                      : '${Fmt.dayShort(o.dates.first)} Â· ${_label(o.status)}',
                  style: TextStyle(fontSize: 12.5, color: z.textSecondary)),
            ]),
          ),
          if (ongoing && o.status.isActive)
            Text('Stage ${o.stage} of 6',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: z.success))
          else
            Text(Money.rupees(o.price.totalPaise),
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: z.text)),
        ]),
        if (ongoing) ...[
          const SizedBox(height: 12),
          if (o.status.isActive) StageBar(stage: o.stage),
          if (!o.status.isActive) StatusBadge(o.status.customerLabel, kind: badgeKindFor(o.status)),
          const SizedBox(height: 10),
          Text(
              o.status == OrderStatus.onTheWay
                  ? 'Professional is on the way Â· arriving in ${o.etaMin ?? '--'} min'
                  : o.status.customerLabel,
              style: TextStyle(fontSize: 12.5, color: z.textSecondary)),
          if (o.serviceOtp != null) ...[
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                  child: Text('Service OTP',
                      style: TextStyle(fontSize: 12.5, color: z.textSecondary))),
              OtpDisplay(o.serviceOtp!),
            ]),
          ],
          const SizedBox(height: 12),
          if (o.status == OrderStatus.paymentPending)
            Row(children: [
              Expanded(
                  child: SmallButton(
                      label: 'Complete payment',
                      onPressed: () => context.push('/orders/${o.id}'))),
            ])
          else if (o.status.stage >= 1)
            Row(children: [
              Expanded(
                  child: SmallButton(
                      label: 'Live track',
                      icon: Icons.near_me_outlined,
                      onPressed: () => context.push('/orders/${o.id}'))),
              const SizedBox(width: 8),
              Expanded(
                  child: SmallButton(
                      label: 'Call',
                      filled: false,
                      icon: Icons.call_outlined,
                      onPressed: () => _maskedCall(context, o))),
              const SizedBox(width: 8),
              Expanded(
                  child: SmallButton(
                      label: 'Chat',
                      filled: false,
                      icon: Icons.chat_bubble_outline_rounded,
                      onPressed: () => context.push('/messages/c_${o.id}'))),
            ]),
        ] else ...[
          const SizedBox(height: 12),
          if (o.status == OrderStatus.completed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: StatusBadge('Confirm completion', kind: BadgeKind.pending),
            ),
          Row(children: [
            if (o.status == OrderStatus.invoiced) ...[
              Expanded(
                  child: SmallButton(
                      label: 'Invoice',
                      filled: false,
                      icon: Icons.download_outlined,
                      onPressed: () => context.push('/orders/${o.id}/invoice'))),
              const SizedBox(width: 8),
              if (o.needsReview) ...[
                Expanded(
                    child: SmallButton(
                        label: 'Rate',
                        icon: Icons.star_outline_rounded,
                        onPressed: () => context.push('/orders/${o.id}/review'))),
                const SizedBox(width: 8),
              ],
            ],
            Expanded(
                child: SmallButton(
                    label: 'Book again',
                    filled: o.status != OrderStatus.invoiced,
                    onPressed: () => context.push('/partners/${o.partnerId}'))),
          ]),
        ],
      ]),
    );
  }

  String _label(OrderStatus s) => switch (s) {
        OrderStatus.invoiced || OrderStatus.completed => 'Completed',
        OrderStatus.cancelled => 'Cancelled',
        OrderStatus.declined => 'Declined',
        OrderStatus.expired => 'Expired',
        _ => s.customerLabel,
      };
}

/// Order detail with live tracking, six-stage timeline, Service OTP and actions.
class OrderDetailScreen extends ConsumerStatefulWidget {
  const OrderDetailScreen({super.key, required this.orderId});
  final String orderId;
  @override
  ConsumerState<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen> {
  Timer? _t;
  bool _busy = false;
  int _lastStage = -1;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() f) async {
    setState(() => _busy = true);
    try {
      await f();
    } catch (e) {
      if (mounted) showToast(context, errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel(Order o) async {
    final fee = PricingEngine.cancellationFee(o);
    final reasons = ['Plans changed', 'Booked by mistake', 'Found another professional', 'Professional is taking too long', 'Other'];
    String reason = reasons.first;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(builder: (c, set) {
        final z = c.z;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Cancel this booking?',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: z.text)),
              const SizedBox(height: 12),
              ZCard(
                color: (fee > 0 ? z.warning : z.success).withValues(alpha: .1),
                borderColor: Colors.transparent,
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Icon(fee > 0 ? Icons.warning_amber_rounded : Icons.check_circle_outline,
                      color: fee > 0 ? z.warning : z.success),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                        fee > 0
                            ? 'The professional has already started the trip. A cancellation fee of ${Money.rupees(fee)} (20%) goes to them.${o.paymentPaid ? ' ${Money.rupees(o.price.totalPaise - fee)} will be refunded.' : ''}'
                            : o.paymentPaid
                                ? 'Free cancellation. You will get a full refund of ${Money.rupees(o.price.totalPaise)}.'
                                : 'Free cancellation. You have not been charged.',
                        style: TextStyle(fontSize: 13, height: 1.4, color: z.text)),
                  ),
                ]),
              ),
              const SizedBox(height: 14),
              for (final r in reasons)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: Icon(r == reason ? Icons.radio_button_checked : Icons.radio_button_off,
                      color: r == reason ? ZColors.red : z.textMuted),
                  title: Text(r),
                  onTap: () => set(() => reason = r),
                ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: SecondaryButton(label: 'Keep booking', onPressed: () => Navigator.pop(c, false))),
                const SizedBox(width: 10),
                Expanded(
                    child: SecondaryButton(
                        label: 'Cancel booking', destructive: true, onPressed: () => Navigator.pop(c, true))),
              ]),
            ]),
          ),
        );
      }),
    );
    if (ok == true) {
      await _run(() async {
        await ref.read(actionsProvider).cancel(o.id, reason);
        if (mounted) showToast(context, 'Booking cancelled');
      });
    }
  }

  Future<void> _pay(Order o) async {
    final paid = await showPaymentSheet(context, o);
    if (paid == null) return;
    await _run(() async {
      await ref.read(actionsProvider).settlePayment(o.id, success: paid);
      if (mounted) context.go('/book/request/${o.id}');
    });
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final o = ref.watch(orderProvider(widget.orderId));
    if (o == null) {
      return Scaffold(
          appBar: zAppBar(context, 'Order'),
          body: const EmptyState(icon: Icons.receipt_long_outlined, title: 'Order not found'));
    }
    if (_lastStage != o.stage) {
      if (_lastStage != -1) HapticFeedback.mediumImpact();
      _lastStage = o.stage;
    }
    final partner = ref.read(backendProvider).partnerSync(o.partnerId);
    final showMap = o.status == OrderStatus.onTheWay || o.status == OrderStatus.arrived;
    final autoAt = ref.read(backendProvider).autoConfirmAt(o.id);

    double? pLat, pLng;
    if (o.status == OrderStatus.onTheWay && partner != null) {
      final total = Geo.etaMinutes(Geo.haversineKm(o.address.lat, o.address.lng, partner.lat, partner.lng)) + 2;
      final frac = ((o.etaMin ?? total) / total).clamp(0.05, 1.0);
      pLat = o.address.lat + (partner.lat - o.address.lat) * frac;
      pLng = o.address.lng + (partner.lng - o.address.lng) * frac;
    } else if (o.status == OrderStatus.arrived) {
      pLat = o.address.lat + .0004;
      pLng = o.address.lng + .0004;
    }

    return Scaffold(
      appBar: zAppBar(context, 'Order #${o.id}'),
      body: ListView(padding: const EdgeInsets.all(ZSpace.screenPad), children: [
        // Status header
        Row(children: [
          Expanded(
              child: Text(
                  o.status == OrderStatus.onTheWay
                      ? 'Arriving in ${o.etaMin ?? '--'} min'
                      : o.status.customerLabel,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: z.text))),
          StatusBadge(o.status.isTerminalFailure ? o.status.customerLabel : 'Stage ${o.stage} of 6',
              kind: badgeKindFor(o.status)),
        ]),
        const SizedBox(height: 4),
        Text('${o.serviceName} Â· ${o.scheduleLabel} Â· ${o.durationLabel}',
            style: TextStyle(fontSize: 13, color: z.textSecondary)),
        const SizedBox(height: 14),
        if (showMap)
          ClipRRect(
            borderRadius: BorderRadius.circular(ZRadius.card),
            child: MapPane(
              lat: o.address.lat,
              lng: o.address.lng,
              partnerLat: pLat,
              partnerLng: pLng,
              showCenterPin: false,
              interactive: false,
              height: 190,
              metersPerPixel: 7,
            ),
          ),
        if (showMap) const SizedBox(height: 14),

        // Service OTP
        if (o.serviceOtp != null && o.stage >= 3 && o.stage <= 5) ...[
          ZCard(
            borderColor: ZColors.red.withValues(alpha: .5),
            child: Column(children: [
              Text('Service OTP',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: z.textSecondary)),
              const SizedBox(height: 12),
              OtpDisplay(o.serviceOtp!, large: true),
              const SizedBox(height: 12),
              Text(
                  o.status == OrderStatus.arrived
                      ? 'Share this code with ${_firstName(o.partnerName)} in person to start the work.'
                      : 'Work started with this code.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: z.textSecondary)),
              const SizedBox(height: 4),
              Text('Never share it in chat, calls or messages.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: z.accent)),
              if (o.status == OrderStatus.arrived)
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => _run(() async {
                            final ok = await confirmDialog(context,
                                title: 'Get a new code?',
                                message:
                                    'Do this only if you think someone saw your code. You can change it once.',
                                confirmLabel: 'New code');
                            if (ok) await ref.read(actionsProvider).regenerateOtp(o.id);
                          }),
                  child: const Text('I shared it by mistake â€” change code'),
                ),
            ]),
          ),
          const SizedBox(height: 14),
        ],

        // Awaiting confirmation
        if (o.status == OrderStatus.completed) ...[
          ZCard(
            borderColor: z.success.withValues(alpha: .5),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Was the work completed?',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: z.text)),
              const SizedBox(height: 4),
              Text(
                  autoAt == null
                      ? 'Confirm to receive your invoice.'
                      : 'Confirm to receive your invoice. It auto-confirms in ${_fmtDur(autoAt.difference(DateTime.now()))}.',
                  style: TextStyle(fontSize: 13, color: z.textSecondary)),
              const SizedBox(height: 12),
              PrimaryButton(
                  label: 'Confirm completion',
                  loading: _busy,
                  onPressed: () => _run(() => ref.read(actionsProvider).confirmCompletion(o.id))),
              const SizedBox(height: 8),
              SecondaryButton(
                  label: 'Report an issue',
                  onPressed: () {
                    final c = ref.read(actionsProvider).support();
                    context.push('/messages/${c.id}');
                  }),
            ]),
          ),
          const SizedBox(height: 14),
        ],

        if (o.status == OrderStatus.invoiced) ...[
          ZCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(Icons.check_circle_rounded, color: z.success),
                const SizedBox(width: 8),
                Text('Job completed',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: z.text)),
              ]),
              const SizedBox(height: 12),
              if (o.reviewRating == null)
                PrimaryButton(
                    label: 'Rate ${_firstName(o.partnerName)}',
                    icon: Icons.star_rounded,
                    onPressed: () => context.push('/orders/${o.id}/review'))
              else
                Row(children: [
                  Text('Your rating  ', style: TextStyle(color: z.textSecondary)),
                  RatingText(o.reviewRating!.toDouble()),
                ]),
              const SizedBox(height: 8),
              SecondaryButton(
                  label: 'View invoice',
                  icon: Icons.download_outlined,
                  onPressed: () => context.push('/orders/${o.id}/invoice')),
            ]),
          ),
          const SizedBox(height: 14),
        ],

        if (o.status == OrderStatus.paymentPending) ...[
          ZCard(
            borderColor: z.warning.withValues(alpha: .6),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Payment not completed',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: z.text)),
              const SizedBox(height: 4),
              Text('Pay ${Money.rupees(o.price.totalPaise)} within 15 minutes to send your request.',
                  style: TextStyle(fontSize: 13, color: z.textSecondary)),
              const SizedBox(height: 12),
              PrimaryButton(
                  label: 'Pay ${Money.rupees(o.price.totalPaise)}',
                  loading: _busy,
                  onPressed: () => _pay(o)),
            ]),
          ),
          const SizedBox(height: 14),
        ],

        if (o.status.isTerminalFailure) ...[
          ZCard(
            borderColor: z.danger.withValues(alpha: .4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(o.status.customerLabel,
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: z.danger)),
              if (o.cancelReason != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('Reason: ${o.cancelReason}',
                      style: TextStyle(fontSize: 13, color: z.textSecondary)),
                ),
              if (o.cancelFeePaise > 0)
                PriceRow('Cancellation fee', Money.rupees(o.cancelFeePaise)),
              if (o.refundPaise > 0)
                PriceRow('Refund to original method', Money.rupees(o.refundPaise),
                    valueColor: z.success),
              const SizedBox(height: 8),
              SecondaryButton(
                  label: 'Book again', onPressed: () => context.push('/partners/${o.partnerId}')),
            ]),
          ),
          const SizedBox(height: 14),
        ],

        // Timeline
        if (!o.status.isTerminalFailure) ...[
          Text('Booking progress',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: z.text)),
          const SizedBox(height: 10),
          ZCard(
            child: Column(children: [
              for (var i = 0; i < 6; i++)
                _TimelineRow(
                  title: kStageTitles[i],
                  time: o.timeOf(_statusForStage(i + 1)),
                  state: (i + 1) < o.stage
                      ? _TState.done
                      : (i + 1) == o.stage
                          ? _TState.current
                          : _TState.pending,
                  last: i == 5,
                ),
            ]),
          ),
          const SizedBox(height: 14),
        ],

        // Professional
        ZCard(
          child: Row(children: [
            Avatar(o.partnerName, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(o.partnerName,
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: z.text)),
                Text(o.serviceName, style: TextStyle(fontSize: 12.5, color: z.textSecondary)),
              ]),
            ),
            if (o.status.stage >= 1 && o.status.stage <= 5) ...[
              _RoundAction(
                  icon: Icons.call_outlined, label: 'Call', onTap: () => _maskedCall(context, o)),
              const SizedBox(width: 8),
              _RoundAction(
                  icon: Icons.chat_bubble_outline_rounded,
                  label: 'Chat',
                  onTap: () => context.push('/messages/c_${o.id}')),
            ],
          ]),
        ),
        const SizedBox(height: 14),

        // Details
        Text('Booking details',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: z.text)),
        const SizedBox(height: 10),
        ZCard(
          child: Column(children: [
            PriceRow('When', '${o.scheduleLabel} Â· ${o.durationLabel}'),
            if (o.mode == BookingMode.multiDay)
              PriceRow('Dates', '${Fmt.dayShort(o.dates.first)} to ${Fmt.dayShort(o.dates.last)}'),
            PriceRow('Address', o.address.oneLine),
            if (o.notes.isNotEmpty) PriceRow('Notes', o.notes),
            Divider(color: z.line, height: 18),
            PriceRow(o.price.label, Money.rupees(o.price.subtotalPaise)),
            if (o.price.promoPaise > 0)
              PriceRow('Promo ${o.price.promoCode}', 'âˆ’${Money.rupees(o.price.promoPaise)}',
                  valueColor: z.success),
            PriceRow('Total', Money.rupees(o.price.totalPaise), bold: true),
            PriceRow('Payment',
                '${o.payMethod.title}${o.paymentPaid ? ' Â· Paid' : o.payMethod == PayMethod.payAfterService ? ' Â· Pay after service' : ' Â· Pending'}'),
          ]),
        ),
        const SizedBox(height: 16),
        if (o.status.canCancel && o.status != OrderStatus.paymentPending)
          SecondaryButton(label: 'Cancel booking', destructive: true, onPressed: () => _cancel(o)),
        if (o.status == OrderStatus.paymentPending)
          SecondaryButton(label: 'Cancel booking', destructive: true, onPressed: () => _cancel(o)),
        const SizedBox(height: 10),
        TextButton.icon(
          onPressed: () {
            final c = ref.read(actionsProvider).support();
            context.push('/messages/${c.id}');
          },
          icon: const Icon(Icons.headset_mic_outlined),
          label: const Text('Need help with this order?'),
        ),
        const SizedBox(height: 16),
      ]),
    );
  }

  OrderStatus _statusForStage(int s) => switch (s) {
        1 => OrderStatus.confirmed,
        2 => OrderStatus.onTheWay,
        3 => OrderStatus.arrived,
        4 => OrderStatus.inProgress,
        5 => OrderStatus.completed,
        _ => OrderStatus.invoiced,
      };

  String _fmtDur(Duration d) {
    if (d.isNegative) return 'a moment';
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    return h > 0 ? '${h}h ${m}m' : '${m}m ${d.inSeconds.remainder(60)}s';
  }
}

enum _TState { done, current, pending }

class _TimelineRow extends StatelessWidget {
  const _TimelineRow(
      {required this.title, required this.time, required this.state, required this.last});
  final String title;
  final DateTime? time;
  final _TState state;
  final bool last;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final color = switch (state) {
      _TState.done => z.success,
      _TState.current => ZColors.red,
      _TState.pending => z.line,
    };
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: 26,
          child: Column(children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                  color: state == _TState.pending ? Colors.transparent : color,
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 2)),
              child: state == _TState.done
                  ? const Icon(Icons.check, size: 13, color: Colors.white)
                  : null,
            ),
            if (!last)
              Expanded(
                  child: Container(
                      width: 2, color: state == _TState.done ? z.success : z.line)),
          ]),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(children: [
              Expanded(
                child: Text(title,
                    style: TextStyle(
                        fontWeight: state == _TState.pending ? FontWeight.w600 : FontWeight.w800,
                        fontSize: 14,
                        color: state == _TState.pending ? z.textMuted : z.text)),
              ),
              if (time != null)
                Text(DateFormat('h:mm a').format(time!),
                    style: TextStyle(fontSize: 12, color: z.textSecondary)),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: label,
        onPressed: onTap,
        style: IconButton.styleFrom(
            backgroundColor: context.z.bg,
            side: BorderSide(color: context.z.line),
            minimumSize: const Size(44, 44)),
        icon: Icon(icon, color: context.z.accent),
      );
}

/// Rate & review (BR-REV-01).
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key, required this.orderId});
  final String orderId;
  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  int _rating = 0;
  final _text = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _submit(Order o) async {
    setState(() => _busy = true);
    final flagged = Validators.looksLikeContactInfo(_text.text) || Validators.hasProfanity(_text.text);
    try {
      await ref.read(actionsProvider).review(o.id, _rating, _text.text);
      if (!mounted) return;
      showToast(
          context,
          flagged
              ? 'Thanks! Your review will appear after a quick check.'
              : 'Thanks for your feedback!');
      context.pop();
    } catch (e) {
      if (mounted) showToast(context, errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final o = ref.watch(orderProvider(widget.orderId));
    if (o == null) {
      return Scaffold(appBar: zAppBar(context, 'Rate'), body: const SizedBox());
    }
    if (o.reviewRating != null) {
      return Scaffold(
          appBar: zAppBar(context, 'Rate'),
          body: const EmptyState(
              icon: Icons.check_circle_outline, title: 'You already reviewed this order'));
    }
    const labels = ['', 'Poor', 'Below average', 'Good', 'Very good', 'Excellent'];
    return Scaffold(
      appBar: zAppBar(context, 'Rate your experience'),
      body: ListView(padding: const EdgeInsets.all(ZSpace.screenPad), children: [
        Center(child: Avatar(o.partnerName, size: 72, large: true)),
        const SizedBox(height: 12),
        Text('How was ${_firstName(o.partnerName)}?',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: z.text)),
        Text('${o.serviceName} Â· Order #${o.id}',
            textAlign: TextAlign.center, style: TextStyle(color: z.textSecondary)),
        const SizedBox(height: 14),
        StarPicker(value: _rating, onChanged: (v) => setState(() => _rating = v)),
        Center(
            child: Text(labels[_rating],
                style: TextStyle(fontWeight: FontWeight.w800, color: z.accent))),
        const SizedBox(height: 18),
        TextField(
          controller: _text,
          maxLines: 4,
          maxLength: 500,
          inputFormatters: [LengthLimitingTextInputFormatter(500)],
          decoration: const InputDecoration(hintText: 'Share more about your experience (optional)'),
        ),
        Text('Please do not include phone numbers or links.',
            style: TextStyle(fontSize: 12, color: z.textMuted)),
        const SizedBox(height: 20),
        PrimaryButton(
            label: 'Submit review', loading: _busy, onPressed: _rating == 0 ? null : () => _submit(o)),
      ]),
    );
  }
}

/// Invoice (in-app; PDF export is generated by the backend once available).
class InvoiceScreen extends ConsumerWidget {
  const InvoiceScreen({super.key, required this.orderId});
  final String orderId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final z = context.z;
    final o = ref.watch(orderProvider(orderId));
    final user = ref.watch(sessionProvider).user;
    if (o == null) {
      return Scaffold(appBar: zAppBar(context, 'Invoice'), body: const SizedBox());
    }
    final when = o.timeOf(OrderStatus.invoiced) ?? o.dates.first;
    final text = StringBuffer()
      ..writeln('ZervGo invoice INV-${o.id}')
      ..writeln('Date: ${Fmt.full(when)}')
      ..writeln('Service: ${o.serviceName} by ${o.partnerName}')
      ..writeln('${o.price.label}: ${Money.rupees(o.price.subtotalPaise)}')
      ..writeln('Total: ${Money.rupees(o.price.totalPaise)}');
    return Scaffold(
      appBar: zAppBar(context, 'Invoice'),
      body: ListView(padding: const EdgeInsets.all(ZSpace.screenPad), children: [
        ZCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                  child: Text('INV-${o.id}',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: z.text))),
              StatusBadge(o.paymentPaid ? 'Paid' : 'Pay after service',
                  kind: o.paymentPaid ? BadgeKind.success : BadgeKind.pending),
            ]),
            const SizedBox(height: 4),
            Text(Fmt.full(when), style: TextStyle(color: z.textSecondary)),
            Divider(color: z.line, height: 26),
            Text('Billed to', style: TextStyle(fontSize: 12, color: z.textMuted)),
            Text(user?.name ?? '', style: TextStyle(fontWeight: FontWeight.w800, color: z.text)),
            Text(o.address.oneLine, style: TextStyle(fontSize: 13, color: z.textSecondary)),
            const SizedBox(height: 14),
            Text('Service by', style: TextStyle(fontSize: 12, color: z.textMuted)),
            Text('${o.partnerName} Â· ${o.serviceName}',
                style: TextStyle(fontWeight: FontWeight.w800, color: z.text)),
            Text('${o.scheduleLabel} Â· ${o.durationLabel}',
                style: TextStyle(fontSize: 13, color: z.textSecondary)),
            Divider(color: z.line, height: 26),
            PriceRow(o.price.label, Money.rupees(o.price.subtotalPaise)),
            if (o.price.promoPaise > 0)
              PriceRow('Promo ${o.price.promoCode}', 'âˆ’${Money.rupees(o.price.promoPaise)}',
                  valueColor: z.success),
            Divider(color: z.line, height: 18),
            PriceRow('Total', Money.rupees(o.price.totalPaise), bold: true),
            const SizedBox(height: 6),
            Text('All prices are inclusive of service charges and GST.',
                style: TextStyle(fontSize: 11.5, color: z.textMuted)),
          ]),
        ),
        const SizedBox(height: 16),
        PrimaryButton(
          label: 'Copy invoice details',
          icon: Icons.copy_rounded,
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: text.toString()));
            if (context.mounted) showToast(context, 'Invoice details copied');
          },
        ),
      ]),
    );
  }
}
