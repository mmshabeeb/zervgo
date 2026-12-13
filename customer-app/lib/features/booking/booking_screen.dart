import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import '../../data/pricing.dart';
import '../../state/providers.dart';

DateTime _d(DateTime t) => DateTime(t.year, t.month, t.day);
bool _same(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// 11 + 12. Booking Â· Hourly / Single day / Multiple days
class BookingScreen extends ConsumerStatefulWidget {
  const BookingScreen({super.key, required this.partnerId});
  final String partnerId;
  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  final _notes = TextEditingController();
  bool _busy = false;
  String? _error;
  DateTime _month = _d(DateTime.now());

  @override
  void initState() {
    super.initState();
    // Ensure a draft exists for this partner (deep links / hot restart).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final d = ref.read(bookingDraftProvider);
      if (d.partnerId != widget.partnerId) {
        final p = ref.read(backendProvider).partnerSync(widget.partnerId);
        if (p != null) ref.read(bookingDraftProvider.notifier).start(p);
      }
      _notes.text = ref.read(bookingDraftProvider).notes;
    });
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  bool _dateEnabled(Partner p, DateTime d) {
    final b = ref.read(backendProvider);
    if (!b.dayBookable(p, d)) return false;
    final today = _d(DateTime.now());
    // "Schedule" mode: partner not available now â‡’ only future dates.
    if (_same(d, today) && !p.isAvailableNow) return false;
    return true;
  }

  int _span(BookingDraft d) => switch (d.mode) {
        BookingMode.hourly => d.hours,
        BookingMode.singleDay =>
          d.dayPart == DayPart.half ? PricingEngine.halfDayHours : PricingEngine.fullDayHours,
        BookingMode.multiDay => PricingEngine.fullDayHours,
      };

  Future<void> _continue() async {
    final d = ref.read(bookingDraftProvider);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(backendProvider).quote(d.copyWith(clearPromo: true));
      if (mounted) context.push('/book/location');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
      if (e.code == 'slot_taken') {
        ref.read(bookingDraftProvider.notifier).setStart(null);
        ref.invalidate(slotsProvider);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final d = ref.watch(bookingDraftProvider);
    final b = ref.read(backendProvider);
    final p = b.partnerSync(widget.partnerId);
    final cat = ref.watch(categoriesProvider).value?.where((c) => c.id == p?.categoryId).firstOrNull;
    if (p == null) {
      return Scaffold(
          appBar: zAppBar(context, 'Book service'),
          body: const EmptyState(icon: Icons.person_off_outlined, title: 'Professional not found'));
    }
    final price = ref.watch(localPriceProvider);
    final ready = d.dates.isNotEmpty && d.startHour != null;
    final multi = d.mode == BookingMode.multiDay;
    final slots = d.dates.isEmpty
        ? null
        : ref.watch(slotsProvider(SlotKey(p.id, d.dates.first, _span(d))));

    return Scaffold(
      appBar: zAppBar(context, 'Book service'),
      body: Column(children: [
        Expanded(
          child: ListView(padding: const EdgeInsets.all(ZSpace.screenPad), children: [
            // Partner mini card
            ZCard(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Avatar(p.name, size: 46),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(p.name,
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: z.text)),
                    const SizedBox(height: 2),
                    Row(children: [
                      Flexible(
                          child: Text('${cat?.name ?? p.skillLabel} Â· ',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12.5, color: z.textSecondary))),
                      Icon(Icons.star_rounded, size: 14, color: z.warning),
                      Text(' ${p.rating.toStringAsFixed(1)}',
                          style: TextStyle(fontSize: 12.5, color: z.textSecondary)),
                    ]),
                  ]),
                ),
                Text('${Money.rupees(p.hourlyPaise)}/hr',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: z.text)),
              ]),
            ),
            const SizedBox(height: 16),
            // Mode selector
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                  color: z.surface,
                  borderRadius: BorderRadius.circular(ZRadius.input + 2),
                  border: Border.all(color: z.line)),
              child: Row(children: [
                for (final m in BookingMode.values)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: d.mode == m,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(ZRadius.input),
                        onTap: () {
                          ref.read(bookingDraftProvider.notifier).setMode(m);
                          setState(() => _error = null);
                        },
                        child: Container(
                          height: 42,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              color: d.mode == m ? ZColors.red : Colors.transparent,
                              borderRadius: BorderRadius.circular(ZRadius.input)),
                          child: Text(
                              switch (m) {
                                BookingMode.hourly => 'Hourly',
                                BookingMode.singleDay => 'Single day',
                                BookingMode.multiDay => 'Multiple days',
                              },
                              style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                  color: d.mode == m ? Colors.white : z.textSecondary)),
                        ),
                      ),
                    ),
                  ),
              ]),
            ),
            if (!p.isAvailableNow)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(children: [
                  Icon(Icons.info_outline_rounded, size: 16, color: z.warning),
                  const SizedBox(width: 6),
                  Expanded(
                      child: Text('${p.name.split(' ').first} is busy right now. Choose a future date.',
                          style: TextStyle(fontSize: 12.5, color: z.textSecondary))),
                ]),
              ),
            const SizedBox(height: 18),
            if (!multi) ...[
              _title(z, 'Choose date'),
              SizedBox(
                height: 78,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: 14,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final day = _d(DateTime.now()).add(Duration(days: i));
                    final enabled = _dateEnabled(p, day);
                    final sel = d.dates.isNotEmpty && _same(d.dates.first, day);
                    return _DateChip(
                      day: day,
                      selected: sel,
                      enabled: enabled,
                      onTap: () {
                        final n = ref.read(bookingDraftProvider.notifier);
                        n.setDates([day]);
                        n.setStart(null);
                        setState(() => _error = null);
                      },
                    );
                  },
                ),
              ),
              if (d.mode == BookingMode.singleDay) ...[
                const SizedBox(height: 18),
                _title(z, 'Duration'),
                Row(children: [
                  Expanded(
                    child: _OptionTile(
                      title: 'Full day',
                      subtitle: '8 hours Â· ${Money.rupees(p.dailyPaise)}',
                      selected: d.dayPart == DayPart.full,
                      onTap: () {
                        final n = ref.read(bookingDraftProvider.notifier);
                        n.setDayPart(DayPart.full);
                        n.setStart(null);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _OptionTile(
                      title: 'Half day',
                      subtitle: '4 hours Â· ${Money.rupees(p.halfDayPaise)}',
                      selected: d.dayPart == DayPart.half,
                      onTap: () {
                        final n = ref.read(bookingDraftProvider.notifier);
                        n.setDayPart(DayPart.half);
                        n.setStart(null);
                      },
                    ),
                  ),
                ]),
              ],
            ] else ...[
              _title(z, 'Select dates'),
              _RangeCalendar(
                month: _month,
                onMonth: (m) => setState(() => _month = m),
                selected: d.dates,
                enabled: (day) => _dateEnabled(p, day),
                dailyRate: p.dailyPaise,
                onChanged: (list, msg) {
                  ref.read(bookingDraftProvider.notifier).setDates(list);
                  ref.read(bookingDraftProvider.notifier).setStart(null);
                  if (msg != null) showToast(context, msg);
                },
              ),
              if (d.dates.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Row(children: [
                    Text('Selected  ',
                        style: TextStyle(fontSize: 12.5, color: z.textSecondary)),
                    Text(
                        d.dates.length == 1
                            ? '${Fmt.dayShort(d.dates.first)} Â· 1 day'
                            : '${Fmt.dayShort(d.dates.first)} to ${Fmt.dayShort(d.dates.last)} Â· ${d.dates.length} days',
                        style: TextStyle(fontWeight: FontWeight.w800, color: z.text)),
                  ]),
                ),
            ],
            const SizedBox(height: 18),
            _title(z, multi ? 'Start time (each day)' : 'Start time'),
            if (d.dates.isEmpty)
              Text('Choose a date to see available start times.',
                  style: TextStyle(fontSize: 13, color: z.textSecondary))
            else
              slots!.when(
                loading: () => Wrap(spacing: 8, runSpacing: 8, children: [
                  for (var i = 0; i < 6; i++) const Skeleton(width: 84, height: 40, radius: 20)
                ]),
                error: (e, _) => Text(errorText(e), style: TextStyle(color: z.danger)),
                data: (map) {
                  if (map.isEmpty) {
                    return Text('${p.name.split(' ').first} is not working on this day.',
                        style: TextStyle(color: z.textSecondary));
                  }
                  if (!map.values.any((v) => v)) {
                    return Text('No free slots on this day. Try another date.',
                        style: TextStyle(color: z.textSecondary));
                  }
                  return Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final e in map.entries)
                      PillChip(Fmt.hourLabel(e.key),
                          selected: d.startHour == e.key,
                          enabled: e.value,
                          onTap: () {
                            ref.read(bookingDraftProvider.notifier).setStart(e.key);
                            setState(() => _error = null);
                          }),
                  ]);
                },
              ),
            if (d.mode == BookingMode.hourly) ...[
              const SizedBox(height: 18),
              _title(z, 'Duration (hours)'),
              Row(children: [
                _StepBtn(
                    icon: Icons.remove,
                    label: 'Decrease hours',
                    onTap: d.hours > 1
                        ? () {
                            ref.read(bookingDraftProvider.notifier).setHours(d.hours - 1);
                          }
                        : null),
                SizedBox(
                  width: 72,
                  child: Text('${d.hours}',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: z.text)),
                ),
                _StepBtn(
                    icon: Icons.add,
                    label: 'Increase hours',
                    onTap: d.hours < 12
                        ? () => ref.read(bookingDraftProvider.notifier).setHours(d.hours + 1)
                        : null),
                const SizedBox(width: 12),
                Text('1 to 12 hours', style: TextStyle(fontSize: 12, color: z.textMuted)),
              ]),
            ],
            const SizedBox(height: 18),
            _title(z, 'Notes for the professional (optional)'),
            TextField(
              controller: _notes,
              maxLines: 3,
              maxLength: 300,
              inputFormatters: [LengthLimitingTextInputFormatter(300)],
              onChanged: (v) => ref.read(bookingDraftProvider.notifier).setNotes(v),
              decoration: const InputDecoration(
                  hintText: 'E.g. split AC in bedroom is leaking water. Please bring gas gauge.'),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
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
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                if (price != null && d.dates.isNotEmpty)
                  Text(price.label.replaceAll(' (service charges included)', ''),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: z.textSecondary)),
                Text(price != null && d.dates.isNotEmpty ? Money.rupees(price.totalPaise) : 'â€”',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 21, color: z.text)),
              ]),
            ),
            SizedBox(
              width: 170,
              child: PrimaryButton(
                  label: 'Continue', loading: _busy, onPressed: ready ? _continue : null),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _title(ZPalette z, String t) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(t, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: z.text)),
      );
}

class _DateChip extends StatelessWidget {
  const _DateChip(
      {required this.day, required this.selected, required this.enabled, required this.onTap});
  final DateTime day;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final fg = selected ? Colors.white : (enabled ? z.text : z.textMuted);
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: DateFormat('EEEE d MMMM').format(day),
      child: Opacity(
        opacity: enabled ? 1 : .45,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: enabled ? onTap : null,
          child: Container(
            width: 56,
            decoration: BoxDecoration(
              color: selected ? ZColors.red : z.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: selected ? ZColors.red : z.line),
            ),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(DateFormat('E').format(day),
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: fg)),
              const SizedBox(height: 4),
              Text('${day.day}',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: fg)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile(
      {required this.title, required this.subtitle, required this.selected, required this.onTap});
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(ZRadius.input),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: z.surface,
              borderRadius: BorderRadius.circular(ZRadius.input),
              border: Border.all(color: selected ? ZColors.red : z.line, width: selected ? 1.6 : 1)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(fontWeight: FontWeight.w800, color: z.text)),
            const SizedBox(height: 2),
            Text(subtitle, style: TextStyle(fontSize: 12, color: z.textSecondary)),
          ]),
        ),
      ),
    );
  }
}

class _StepBtn extends StatelessWidget {
  const _StepBtn({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Semantics(
      button: true,
      label: label,
      enabled: onTap != null,
      child: Material(
        color: z.surface,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ZRadius.input), side: BorderSide(color: z.line)),
        child: InkWell(
          borderRadius: BorderRadius.circular(ZRadius.input),
          onTap: onTap,
          child: SizedBox(
              width: 48,
              height: 48,
              child: Icon(icon, color: onTap == null ? z.textMuted : z.text)),
        ),
      ),
    );
  }
}

/// Month calendar with range selection.
class _RangeCalendar extends StatelessWidget {
  const _RangeCalendar({
    required this.month,
    required this.onMonth,
    required this.selected,
    required this.enabled,
    required this.onChanged,
    required this.dailyRate,
  });
  final DateTime month;
  final ValueChanged<DateTime> onMonth;
  final List<DateTime> selected;
  final bool Function(DateTime) enabled;
  final void Function(List<DateTime>, String?) onChanged;
  final int dailyRate;

  List<DateTime> _range(DateTime a, DateTime b) {
    final out = <DateTime>[];
    for (var d = a; !d.isAfter(b); d = d.add(const Duration(days: 1))) {
      out.add(d);
    }
    return out;
  }

  void _tap(DateTime day) {
    // Complete or empty selection â†’ start a new range.
    if (selected.isEmpty || selected.length > 1 || day.isBefore(selected.first)) {
      onChanged([day], null);
      return;
    }
    if (_same(day, selected.first)) {
      onChanged([day], null);
      return;
    }
    var range = _range(selected.first, day);
    String? msg;
    final firstBad = range.indexWhere((d) => !enabled(d));
    if (firstBad > 0) {
      range = range.sublist(0, firstBad);
      msg = 'Some days are unavailable. Selection ends on ${Fmt.dayShort(range.last)}.';
    }
    if (range.length > PricingEngine.maxDays) {
      range = range.sublist(0, PricingEngine.maxDays);
      msg = 'You can book up to 30 days at a time.';
    }
    onChanged(range, msg);
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final first = DateTime(month.year, month.month, 1);
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    final offset = first.weekday - 1; // Monday first
    final today = _d(DateTime.now());
    final canPrev = first.isAfter(DateTime(today.year, today.month, 1));
    return ZCard(
      padding: const EdgeInsets.all(12),
      child: Column(children: [
        Row(children: [
          IconButton(
              tooltip: 'Previous month',
              onPressed: canPrev ? () => onMonth(DateTime(month.year, month.month - 1)) : null,
              icon: const Icon(Icons.chevron_left)),
          Expanded(
              child: Center(
                  child: Text(DateFormat('MMMM yyyy').format(month),
                      style: TextStyle(fontWeight: FontWeight.w800, color: z.text)))),
          Text('Daily rate ${Money.rupees(dailyRate)}',
              style: TextStyle(fontSize: 11.5, color: z.textSecondary)),
          IconButton(
              tooltip: 'Next month',
              onPressed: () => onMonth(DateTime(month.year, month.month + 1)),
              icon: const Icon(Icons.chevron_right)),
        ]),
        Row(children: [
          for (final w in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
            Expanded(
                child: Center(
                    child: Text(w,
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w700, color: z.textMuted)))),
        ]),
        const SizedBox(height: 6),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.15,
          children: [
            for (var i = 0; i < offset; i++) const SizedBox.shrink(),
            for (var n = 1; n <= days; n++)
              Builder(builder: (_) {
                final day = DateTime(month.year, month.month, n);
                final en = enabled(day);
                final inSel = selected.any((s) => _same(s, day));
                final edge = selected.isNotEmpty &&
                    (_same(selected.first, day) || _same(selected.last, day));
                return Semantics(
                  button: true,
                  enabled: en,
                  selected: inSel,
                  label: DateFormat('d MMMM').format(day),
                  child: InkWell(
                    onTap: en ? () => _tap(day) : null,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 2, horizontal: 1),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: edge
                            ? ZColors.red
                            : inSel
                                ? ZColors.red.withValues(alpha: .16)
                                : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text('$n',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: edge
                                  ? Colors.white
                                  : en
                                      ? z.text
                                      : z.textMuted.withValues(alpha: .5),
                              decoration: en ? null : TextDecoration.lineThrough)),
                    ),
                  ),
                );
              }),
          ],
        ),
      ]),
    );
  }
}
