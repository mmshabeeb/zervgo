import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/cards.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import '../../state/providers.dart';

String _scheduleLine(BookingDraft d, Partner p) {
  final dates = d.dates;
  if (dates.isEmpty || d.startHour == null) return '';
  final when = d.mode == BookingMode.multiDay
      ? '${Fmt.dayShort(dates.first)} to ${Fmt.dayShort(dates.last)}'
      : Fmt.day(dates.first);
  final dur = switch (d.mode) {
    BookingMode.hourly => '${d.hours} hour${d.hours == 1 ? '' : 's'}',
    BookingMode.singleDay => d.dayPart == DayPart.half ? 'Half day' : 'Full day',
    BookingMode.multiDay => '${dates.length} days',
  };
  return '$when Â· ${Fmt.hourLabel(d.startHour!)} Â· $dur';
}

/// 15. Confirm and pay
class ConfirmPayScreen extends ConsumerStatefulWidget {
  const ConfirmPayScreen({super.key});
  @override
  ConsumerState<ConfirmPayScreen> createState() => _ConfirmPayScreenState();
}

class _ConfirmPayScreenState extends ConsumerState<ConfirmPayScreen> {
  final _promo = TextEditingController();
  String? _promoError;
  bool _promoBusy = false;
  bool _busy = false;
  String? _error;
  // Double-tap protection: one idempotency key per confirm attempt series.
  final String _key = 'idem_${DateTime.now().microsecondsSinceEpoch}';
  String? _pendingOrderId; // order created but payment not completed

  @override
  void dispose() {
    _promo.dispose();
    super.dispose();
  }

  Future<void> _applyPromo() async {
    final code = _promo.text.trim();
    if (code.isEmpty) return;
    setState(() {
      _promoBusy = true;
      _promoError = null;
    });
    try {
      final d = ref.read(bookingDraftProvider);
      await ref.read(backendProvider).validatePromo(code, d);
      ref.read(bookingDraftProvider.notifier).setPromo(code.toUpperCase());
      _promo.clear();
      if (mounted) showToast(context, 'Promo ${code.toUpperCase()} applied');
    } on ApiException catch (e) {
      // BR: total unchanged on invalid promo (T-07).
      setState(() => _promoError = e.message);
    } finally {
      if (mounted) setState(() => _promoBusy = false);
    }
  }

  Future<void> _confirm() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final d = ref.read(bookingDraftProvider);
    final actions = ref.read(actionsProvider);
    try {
      var orderId = _pendingOrderId;
      if (orderId == null) {
        final o = await actions.createOrder(d, _key);
        orderId = o.id;
        _pendingOrderId = o.id;
      } else if (ref.read(orderProvider(orderId))?.payMethod != d.payMethod) {
        await actions.changePayment(orderId, d.payMethod);
      }
      final order = ref.read(orderProvider(orderId))!;
      if (order.status == OrderStatus.paymentPending) {
        if (!mounted) return;
        final paid = await showPaymentSheet(context, order);
        if (paid == null) return; // dismissed; order stays payment_pending
        try {
          await actions.settlePayment(orderId, success: paid);
        } on ApiException catch (e) {
          if (mounted) setState(() => _error = e.message);
          return;
        }
      }
      if (!mounted) return;
      ref.read(bookingDraftProvider.notifier).setPromo(null);
      context.go('/book/request/$orderId');
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final d = ref.watch(bookingDraftProvider);
    final p = ref.read(backendProvider).partnerSync(d.partnerId ?? '');
    final quote = ref.watch(serverQuoteProvider);
    final cat = ref.watch(categoriesProvider).value?.where((c) => c.id == p?.categoryId).firstOrNull;

    if (p == null || d.address == null) {
      return Scaffold(
          appBar: zAppBar(context, 'Confirm & pay'),
          body: EmptyState(
              icon: Icons.event_busy_outlined,
              title: 'Your booking draft expired',
              actionLabel: 'Go home',
              onAction: () => context.go('/home')));
    }
    final addr = d.address!;
    final total = quote.value?.totalPaise;

    return Scaffold(
      appBar: zAppBar(context, 'Confirm & pay'),
      body: Column(children: [
        Expanded(
          child: ListView(padding: const EdgeInsets.all(ZSpace.screenPad), children: [
            ZCard(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Avatar(p.name, size: 46),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${cat?.name ?? p.skillLabel} Â· ${p.name}',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: z.text)),
                    const SizedBox(height: 2),
                    Text(_scheduleLine(d, p),
                        style: TextStyle(fontSize: 12.5, color: z.textSecondary)),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 10),
            ZCard(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Icon(Icons.place_outlined, color: z.accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(addr.label,
                        style: TextStyle(fontWeight: FontWeight.w800, color: z.text)),
                    Text(addr.oneLine,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, color: z.textSecondary)),
                  ]),
                ),
                TextButton(
                    onPressed: _pendingOrderId != null ? null : () => context.pop(),
                    child: const Text('Change')),
              ]),
            ),
            // Promo
            const SizedBox(height: 18),
            if (d.promoCode == null)
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: TextField(
                    controller: _promo,
                    textCapitalization: TextCapitalization.characters,
                    onChanged: (_) => setState(() => _promoError = null),
                    decoration: InputDecoration(
                        hintText: 'Promo code',
                        errorText: _promoError,
                        prefixIcon: Icon(Icons.local_offer_outlined, color: z.textMuted)),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 92,
                  height: 50,
                  child: OutlinedButton(
                      onPressed: _promoBusy || _pendingOrderId != null ? null : _applyPromo,
                      child: _promoBusy
                          ? const SizedBox(
                              width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text('Apply')),
                ),
              ])
            else
              ZCard(
                color: z.success.withValues(alpha: .08),
                borderColor: z.success.withValues(alpha: .4),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: Row(children: [
                  Icon(Icons.check_circle_rounded, color: z.success, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text('${d.promoCode} applied',
                          style: TextStyle(fontWeight: FontWeight.w800, color: z.text))),
                  TextButton(
                      onPressed: _pendingOrderId != null
                          ? null
                          : () => ref.read(bookingDraftProvider.notifier).setPromo(null),
                      child: Text('Remove', style: TextStyle(color: z.danger))),
                ]),
              ),
            const SectionHeaderPadless('Price details'),
            ZCard(
              child: quote.when(
                loading: () => const Column(children: [
                  Skeleton(height: 16),
                  SizedBox(height: 12),
                  Skeleton(height: 16),
                  SizedBox(height: 12),
                  Skeleton(height: 22),
                ]),
                error: (e, _) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(Icons.error_outline_rounded, color: z.danger),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text(errorText(e),
                            style: TextStyle(color: z.danger, fontWeight: FontWeight.w600))),
                  ]),
                  const SizedBox(height: 8),
                  TextButton(
                      onPressed: () {
                        // Typical cause: slot taken or an expired promo â†’ go back and fix.
                        if (e is ApiException && e.code.startsWith('promo')) {
                          ref.read(bookingDraftProvider.notifier).setPromo(null);
                        } else {
                          context.pop();
                        }
                      },
                      child: Text(e is ApiException && e.code.startsWith('promo')
                          ? 'Remove promo'
                          : 'Go back')),
                ]),
                data: (q) => Column(children: [
                  PriceRow(q.label, Money.rupees(q.subtotalPaise)),
                  if (q.promoPaise > 0)
                    PriceRow('Promo ${q.promoCode}', 'âˆ’${Money.rupees(q.promoPaise)}',
                        valueColor: z.success),
                  Divider(color: z.line, height: 18),
                  PriceRow('Total payable', Money.rupees(q.totalPaise), bold: true),
                ]),
              ),
            ),
            const SizedBox(height: 8),
            Center(
                child: Text('No hidden fees. Pay the professional nothing extra.',
                    style: TextStyle(fontSize: 12, color: z.textSecondary))),
            const SectionHeaderPadless('Payment method'),
            for (final m in PayMethod.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _MethodTile(
                  method: m,
                  selected: d.payMethod == m,
                  onTap: () => ref.read(bookingDraftProvider.notifier).setPay(m),
                ),
              ),
            if (d.payMethod == PayMethod.payAfterService)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                    'Pay by cash or UPI to the professional after the job. Repeated unpaid orders can restrict your account.',
                    style: TextStyle(fontSize: 12, color: z.textSecondary, height: 1.4)),
              ),
            ZCard(
              color: z.isDark ? ZColors.navy : const Color(0xFFEAF0FB),
              borderColor: Colors.transparent,
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Icon(Icons.lock_outline_rounded, color: z.info, size: 20),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(
                        'You will get a Service OTP. Share it only when the professional arrives.',
                        style: TextStyle(fontSize: 12.5, color: z.text, height: 1.4))),
              ]),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(children: [
                  Icon(Icons.error_outline_rounded, size: 18, color: z.danger),
                  const SizedBox(width: 6),
                  Expanded(child: Text(_error!, style: TextStyle(color: z.danger, fontSize: 13))),
                ]),
              ),
            const SizedBox(height: 12),
          ]),
        ),
        StickyBar(
          child: PrimaryButton(
            label: total == null ? 'Confirm & pay' : 'Confirm & pay ${Money.rupees(total)}',
            loading: _busy,
            onPressed: quote.hasValue ? _confirm : null,
          ),
        ),
      ]),
    );
  }
}

class SectionHeaderPadless extends StatelessWidget {
  const SectionHeaderPadless(this.title, {super.key});
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 10),
        child: Text(title,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.z.text)),
      );
}

class _MethodTile extends StatelessWidget {
  const _MethodTile({required this.method, required this.selected, required this.onTap});
  final PayMethod method;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(ZRadius.input + 2),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: z.surface,
            borderRadius: BorderRadius.circular(ZRadius.input + 2),
            border: Border.all(color: selected ? ZColors.red : z.line, width: selected ? 1.6 : 1),
          ),
          child: Row(children: [
            Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? ZColors.red : z.textMuted),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(method.title,
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: z.text)),
                Text(method.subtitle, style: TextStyle(fontSize: 12, color: z.textSecondary)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Mock payment gateway sheet (stands in for Razorpay / UPI intent).
/// Returns true = success, false = failed, null = dismissed.
Future<bool?> showPaymentSheet(BuildContext context, Order order) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    isDismissible: true,
    builder: (c) => _PaymentSheet(order: order),
  );
}

class _PaymentSheet extends StatefulWidget {
  const _PaymentSheet({required this.order});
  final Order order;
  @override
  State<_PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<_PaymentSheet> {
  bool _processing = false;

  Future<void> _pay(bool ok) async {
    setState(() => _processing = true);
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    if (mounted) Navigator.pop(context, ok);
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final o = widget.order;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text('Pay ${Money.rupees(o.price.totalPaise)}',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: z.text))),
            IconButton(
                tooltip: 'Close',
                onPressed: _processing ? null : () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded)),
          ]),
          Text('${o.payMethod.title} Â· Order ${o.id}',
              style: TextStyle(color: z.textSecondary, fontSize: 13)),
          const SizedBox(height: 16),
          ZCard(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Icon(o.payMethod == PayMethod.card ? Icons.credit_card_outlined : Icons.account_balance_wallet_outlined,
                  color: z.accent),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(
                      o.payMethod == PayMethod.card
                          ? 'Visa â€¢â€¢â€¢â€¢ 4242'
                          : 'aarav@okhdfcbank (UPI)',
                      style: TextStyle(fontWeight: FontWeight.w700, color: z.text))),
            ]),
          ),
          const SizedBox(height: 18),
          if (_processing)
            const Center(
                child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()))
          else ...[
            PrimaryButton(label: 'Pay ${Money.rupees(o.price.totalPaise)}', onPressed: () => _pay(true)),
            const SizedBox(height: 8),
            TextButton(
                onPressed: () => _pay(false),
                child: Text('Demo: simulate failed payment', style: TextStyle(color: z.textMuted))),
          ],
          Center(
              child: Text('Mock gateway Â· no real money is charged',
                  style: TextStyle(fontSize: 11, color: z.textMuted))),
        ]),
      ),
    );
  }
}

/// "Request sent" with the 2:30 countdown, then confirmed / declined / expired.
class RequestSentScreen extends ConsumerStatefulWidget {
  const RequestSentScreen({super.key, required this.orderId});
  final String orderId;
  @override
  ConsumerState<RequestSentScreen> createState() => _RequestSentScreenState();
}

class _RequestSentScreenState extends ConsumerState<RequestSentScreen> {
  Timer? _t;
  bool _navigated = false;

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

  Future<void> _cancel(Order o) async {
    final ok = await confirmDialog(context,
        title: 'Cancel request?',
        message: 'The professional has not accepted yet. You will not be charged.',
        confirmLabel: 'Cancel request',
        cancelLabel: 'Keep waiting',
        destructive: true);
    if (!ok) return;
    try {
      await ref.read(actionsProvider).cancel(o.id, 'Cancelled before acceptance');
    } catch (e) {
      if (mounted) showToast(context, errorText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final o = ref.watch(orderProvider(widget.orderId));
    if (o == null) {
      return Scaffold(
          appBar: zAppBar(context, 'Request'),
          body: const EmptyState(icon: Icons.receipt_long_outlined, title: 'Order not found'));
    }

    if (o.status.stage >= 1 && !_navigated) {
      _navigated = true;
      final router = GoRouter.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 1600));
        if (mounted) router.go('/orders/${o.id}');
      });
    }

    final remaining = o.requestDeadline == null
        ? Duration.zero
        : o.requestDeadline!.difference(DateTime.now());
    final failed = o.status.isTerminalFailure;
    final accepted = o.status.stage >= 1;

    final icon = accepted
        ? Icons.check_circle_rounded
        : failed
            ? Icons.cancel_rounded
            : Icons.hourglass_top_rounded;
    final color = accepted ? z.success : (failed ? z.danger : z.warning);
    final title = accepted
        ? 'Booking confirmed'
        : switch (o.status) {
            OrderStatus.declined => 'Request declined',
            OrderStatus.expired => 'No response in time',
            OrderStatus.cancelled => 'Request cancelled',
            _ => 'Request sent',
          };
    final body = accepted
        ? '${o.partnerName.split(' ').first} accepted your request. Taking you to your bookingâ€¦'
        : failed
            ? (o.refundPaise > 0
                ? '${o.partnerName.split(' ').first} could not take this job. A full refund of ${Money.rupees(o.refundPaise)} will reach your original payment method within 5 minutes.'
                : '${o.partnerName.split(' ').first} could not take this job. You have not been charged.')
            : 'Waiting for ${o.partnerName} to accept. This usually takes a minute.';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/home');
      },
      child: Scaffold(
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(24), children: [
            const SizedBox(height: 20),
            Center(
              child: Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(color: color.withValues(alpha: .14), shape: BoxShape.circle),
                child: Icon(icon, size: 56, color: color),
              ),
            ),
            const SizedBox(height: 22),
            Text(title,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: z.text)),
            const SizedBox(height: 8),
            Text(body,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14.5, height: 1.45, color: z.textSecondary)),
            if (o.status == OrderStatus.requested) ...[
              const SizedBox(height: 22),
              Center(
                child: Text(Fmt.mmss(remaining.isNegative ? Duration.zero : remaining),
                    style: TextStyle(
                        fontSize: 44, fontWeight: FontWeight.w800, color: z.accent,
                        fontFeatures: const [FontFeature.tabularFigures()])),
              ),
              Center(
                  child: Text('Time left for the professional to respond',
                      style: TextStyle(fontSize: 12, color: z.textMuted))),
            ],
            const SizedBox(height: 24),
            ZCard(
              child: Column(children: [
                PriceRow('Order', o.id),
                PriceRow('Service', o.serviceName),
                PriceRow('When', o.scheduleLabel),
                PriceRow('Total', Money.rupees(o.price.totalPaise), bold: true),
                PriceRow('Payment', o.payMethod.title),
              ]),
            ),
            const SizedBox(height: 20),
            if (failed) ...[
              Text('Similar professionals',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: z.text)),
              const SizedBox(height: 10),
              _Similar(order: o),
            ] else if (o.status == OrderStatus.requested)
              SecondaryButton(label: 'Cancel request', destructive: true, onPressed: () => _cancel(o)),
            const SizedBox(height: 10),
            if (!accepted) SecondaryButton(label: 'Back to home', onPressed: () => context.go('/home')),
            if (accepted) PrimaryButton(label: 'View booking', onPressed: () => context.go('/orders/${o.id}')),
          ]),
        ),
      ),
    );
  }
}

class _Similar extends ConsumerWidget {
  const _Similar({required this.order});
  final Order order;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final res = ref.watch(partnersProvider(PartnerQuery(categoryId: order.categoryId)));
    return res.when(
      loading: () => const PartnerSkeletons(),
      error: (e, _) => ErrorState(error: e),
      data: (list) {
        final others = list.where((v) => v.partner.id != order.partnerId).take(3).toList();
        if (others.isEmpty) {
          return const Text('No other professionals are available right now.');
        }
        return Column(children: [
          for (final v in others)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: PartnerCard(
                view: v,
                onTap: () => context.push('/partners/${v.partner.id}'),
                onBook: () => context.push('/partners/${v.partner.id}'),
              ),
            ),
        ]);
      },
    );
  }
}
