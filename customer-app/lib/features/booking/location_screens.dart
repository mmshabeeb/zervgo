import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/map_pane.dart';
import '../../data/models.dart';
import '../../data/seed.dart';
import '../../state/providers.dart';

/// Arguments for the Add address screen.
class AddAddressArgs {
  const AddAddressArgs({required this.lat, required this.lng, this.area = '', this.pincode = ''});
  final double lat;
  final double lng;
  final String area;
  final String pincode;
}

/// 13. Location (map and address). Used by the booking flow (`forBooking`) and
/// by the Home "Service at" picker.
class LocationScreen extends ConsumerStatefulWidget {
  const LocationScreen({super.key, this.forBooking = false});
  final bool forBooking;
  @override
  ConsumerState<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends ConsumerState<LocationScreen> {
  late double _lat;
  late double _lng;
  String? _addressId;
  MockPlace? _place;
  bool _busy = false;
  String? _error;
  final _search = TextEditingController();
  List<MockPlace> _suggest = const [];

  @override
  void initState() {
    super.initState();
    final draft = ref.read(bookingDraftProvider);
    final loc = ref.read(serviceLocationProvider);
    final a = widget.forBooking ? draft.address : null;
    _lat = a?.lat ?? loc.lat;
    _lng = a?.lng ?? loc.lng;
    _addressId = a?.id ?? (widget.forBooking ? null : loc.addressId);
    _resolve();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _resolve() async {
    final p = await ref.read(backendProvider).reverseGeocode(_lat, _lng);
    if (mounted) setState(() => _place = p);
  }

  Address? get _selected =>
      ref.read(addressesProvider).where((a) => a.id == _addressId).firstOrNull;

  void _selectAddress(Address a) {
    setState(() {
      _addressId = a.id;
      _lat = a.lat;
      _lng = a.lng;
      _error = null;
    });
    _resolve();
  }

  Future<void> _changeSheet() async {
    final addrs = ref.read(addressesProvider);
    final a = await showModalBottomSheet<Address>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 14),
          const Text('Choose address', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          const SizedBox(height: 8),
          for (final a in addrs)
            ListTile(
              leading: Icon(a.label == 'Work' ? Icons.work_outline : Icons.home_outlined),
              title: Text(a.label, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(a.oneLine),
              onTap: () => Navigator.pop(c, a),
            ),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (a != null) _selectAddress(a);
  }

  Future<void> _addNew() async {
    final r = await context.push<Address>('/addresses/new',
        extra: AddAddressArgs(
            lat: _lat, lng: _lng, area: _place?.area ?? '', pincode: _place?.pincode ?? ''));
    if (r != null) _selectAddress(r);
  }

  Future<void> _confirm() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final b = ref.read(backendProvider);
    try {
      if (widget.forBooking) {
        final draft = ref.read(bookingDraftProvider);
        var addr = _selected;
        if (addr == null) {
          // The pin was moved to a point without a saved address: collect details.
          await b.serviceability(_lat, _lng, partnerId: draft.partnerId);
          if (!mounted) return;
          addr = await context.push<Address>('/addresses/new',
              extra: AddAddressArgs(
                  lat: _lat,
                  lng: _lng,
                  area: _place?.area ?? '',
                  pincode: _place?.pincode ?? ''));
          if (addr == null) return;
        }
        await b.serviceability(addr.lat, addr.lng, partnerId: draft.partnerId);
        ref.read(bookingDraftProvider.notifier).setAddress(addr);
        if (mounted) context.push('/book/confirm');
      } else {
        await b.serviceability(_lat, _lng);
        final a = _selected;
        final n = ref.read(serviceLocationProvider.notifier);
        if (a != null) {
          n.setAddress(a);
        } else {
          n.set(ServiceLocation(
              lat: _lat,
              lng: _lng,
              title: '${_place?.name ?? 'Selected location'}, ${_place?.area ?? ''}'));
        }
        if (mounted) context.pop();
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final addrs = ref.watch(addressesProvider);
    final sel = addrs.where((a) => a.id == _addressId).firstOrNull;
    final b = ref.read(backendProvider);
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(
          bottom: 330,
          child: MapPane(
            lat: _lat,
            lng: _lng,
            height: double.infinity,
            onCenterChanged: (c) {
              _lat = c.$1;
              _lng = c.$2;
              if (_addressId != null) setState(() => _addressId = null);
            },
            onCenterSettled: (c) {
              setState(() => _error = null);
              _resolve();
            },
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(ZSpace.screenPad),
            child: Column(children: [
              Row(children: [
                const ZBackButton(),
                const SizedBox(width: 6),
                Expanded(
                  child: Material(
                    color: z.surface,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(ZRadius.input),
                        side: BorderSide(color: z.line)),
                    child: TextField(
                      controller: _search,
                      onChanged: (v) => setState(() => _suggest = b.placesAutocomplete(v)),
                      decoration: InputDecoration(
                        hintText: 'Search area or landmark',
                        prefixIcon: const Icon(Icons.search_rounded),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        fillColor: Colors.transparent,
                        contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ),
              ]),
              if (_suggest.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(top: 6, left: 50),
                  decoration: BoxDecoration(
                      color: z.surface,
                      borderRadius: BorderRadius.circular(ZRadius.input),
                      border: Border.all(color: z.line)),
                  child: Column(children: [
                    for (final p in _suggest)
                      ListTile(
                        dense: true,
                        leading: Icon(Icons.place_outlined, color: z.accent),
                        title: Text('${p.name}, ${p.area}'),
                        onTap: () {
                          FocusScope.of(context).unfocus();
                          setState(() {
                            _lat = p.lat;
                            _lng = p.lng;
                            _addressId = null;
                            _suggest = const [];
                            _search.clear();
                            _error = null;
                          });
                          _resolve();
                        },
                      ),
                  ]),
                ),
            ]),
          ),
        ),
        Positioned(
          right: 16,
          bottom: 346,
          child: FloatingActionButton.small(
            heroTag: 'my_location',
            tooltip: 'My location',
            backgroundColor: z.surface,
            foregroundColor: z.accent,
            elevation: 1,
            onPressed: () {
              setState(() {
                _lat = kHomeLat;
                _lng = kHomeLng;
                _addressId = null;
                _error = null;
              });
              _resolve();
            },
            child: const Icon(Icons.my_location_rounded),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            decoration: BoxDecoration(
              color: z.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(ZRadius.sheet)),
              border: Border(top: BorderSide(color: z.line)),
            ),
            padding: EdgeInsets.fromLTRB(ZSpace.screenPad, 16, ZSpace.screenPad,
                12 + MediaQuery.paddingOf(context).bottom),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(
                child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: z.line, borderRadius: BorderRadius.circular(2))),
              ),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(
                    child: Text('Deliver service to',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: z.text))),
                if (addrs.isNotEmpty) TextButton(onPressed: _changeSheet, child: const Text('Change')),
              ]),
              ZCard(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Icon(Icons.place_outlined, color: z.accent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(sel?.label ?? 'Pinned location',
                          style: TextStyle(fontWeight: FontWeight.w800, color: z.text)),
                      Text(
                          sel != null
                              ? '${sel.oneLine} ${sel.pincode}'
                              : _place == null
                                  ? 'Finding addressâ€¦'
                                  : '${_place!.name}, ${_place!.area} ${_place!.pincode}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12.5, color: z.textSecondary)),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: addrs.isEmpty ? 0 : 52,
                child: addrs.isEmpty
                    ? null
                    : ListView(scrollDirection: Axis.horizontal, children: [
                        for (final a in addrs) ...[
                          PillChip(a.label,
                              icon: a.label == 'Work' ? Icons.work_outline : Icons.home_outlined,
                              selected: a.id == _addressId,
                              onTap: () => _selectAddress(a)),
                          const SizedBox(width: 8),
                        ],
                      ]),
              ),
              InkWell(
                onTap: _addNew,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: ZLayout.minTouch),
                  child: Row(children: [
                    Icon(Icons.add_circle_outline_rounded, color: z.accent, size: 20),
                    const SizedBox(width: 8),
                    Text('Add new address',
                        style: TextStyle(fontWeight: FontWeight.w800, color: z.accent)),
                  ]),
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(children: [
                    Icon(Icons.error_outline_rounded, size: 18, color: z.danger),
                    const SizedBox(width: 6),
                    Expanded(child: Text(_error!, style: TextStyle(color: z.danger, fontSize: 13))),
                  ]),
                ),
              const SizedBox(height: 4),
              PrimaryButton(label: 'Confirm location', loading: _busy, onPressed: _confirm),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// 14. Add new address
class AddAddressScreen extends ConsumerStatefulWidget {
  const AddAddressScreen({super.key, required this.args});
  final AddAddressArgs args;
  @override
  ConsumerState<AddAddressScreen> createState() => _AddAddressScreenState();
}

class _AddAddressScreenState extends ConsumerState<AddAddressScreen> {
  final _flat = TextEditingController();
  final _street = TextEditingController();
  late final _area = TextEditingController(text: widget.args.area);
  late final _pin = TextEditingController(text: widget.args.pincode);
  final _landmark = TextEditingController();
  String _label = 'Home';
  late double _lat = widget.args.lat;
  late double _lng = widget.args.lng;
  bool _busy = false;
  final _errors = <String, String>{};

  @override
  void dispose() {
    for (final c in [_flat, _street, _area, _pin, _landmark]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save({bool ignoreDuplicate = false}) async {
    setState(() {
      _errors.clear();
      if (_flat.text.trim().isEmpty) _errors['flat'] = 'Required';
      if (_street.text.trim().isEmpty) _errors['street'] = 'Required';
      if (_area.text.trim().isEmpty) _errors['area'] = 'Required';
      final pe = Validators.pincode(_pin.text);
      if (pe != null) _errors['pin'] = pe;
    });
    if (_errors.isNotEmpty) return;
    setState(() => _busy = true);
    try {
      final a = await ref.read(addressesProvider.notifier).add(
            label: _label,
            flat: _flat.text,
            street: _street.text,
            area: _area.text,
            pincode: _pin.text,
            landmark: _landmark.text,
            lat: _lat,
            lng: _lng,
            ignoreDuplicate: ignoreDuplicate,
          );
      if (mounted) context.pop(a);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'duplicate_address') {
        final reuse = await confirmDialog(context,
            title: 'Address already saved',
            message: '${e.message} Do you want to use the saved one?',
            confirmLabel: 'Use saved',
            cancelLabel: 'Save anyway');
        if (!mounted) return;
        if (reuse) {
          final existing = ref.read(addressesProvider).firstWhere(
              (a) => Geo.haversineKm(a.lat, a.lng, _lat, _lng) * 1000 < 20);
          context.pop(existing);
        } else {
          _save(ignoreDuplicate: true);
        }
      } else {
        showToast(context, e.message, error: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    Widget field(String label, TextEditingController c, String key,
            {String? hint, TextInputType? type, List<TextInputFormatter>? fmt}) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: z.textSecondary)),
            const SizedBox(height: 6),
            TextField(
                controller: c,
                keyboardType: type,
                inputFormatters: fmt,
                decoration: InputDecoration(hintText: hint, errorText: _errors[key])),
          ]),
        );
    return Scaffold(
      appBar: zAppBar(context, 'Add new address'),
      body: ListView(padding: const EdgeInsets.all(ZSpace.screenPad), children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(ZRadius.card),
          child: MapPane(
            lat: _lat,
            lng: _lng,
            height: 150,
            onCenterChanged: (c) {
              _lat = c.$1;
              _lng = c.$2;
            },
          ),
        ),
        const SizedBox(height: 8),
        Text('Drag the pin to adjust. Used by the professional for live navigation.',
            style: TextStyle(fontSize: 12.5, color: z.textSecondary)),
        const SizedBox(height: 18),
        field('Flat / House no.', _flat, 'flat', hint: 'Flat 402, Sunrise Apartments'),
        field('Street / Building', _street, 'street', hint: '12th Main Road, Indiranagar'),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 3, child: field('Area / City', _area, 'area', hint: 'Bengaluru')),
          const SizedBox(width: 12),
          Expanded(
              flex: 2,
              child: field('Pincode', _pin, 'pin',
                  hint: '560038',
                  type: TextInputType.number,
                  fmt: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)])),
        ]),
        field('Landmark (optional)', _landmark, 'landmark', hint: 'Near Metro Station'),
        Text('Save address as',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: z.textSecondary)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          for (final l in const ['Home', 'Work', 'Other'])
            PillChip(l, selected: _label == l, onTap: () => setState(() => _label = l)),
        ]),
        const SizedBox(height: 24),
        PrimaryButton(label: 'Save address', loading: _busy, onPressed: _save),
      ]),
    );
  }
}

/// Saved addresses (Profile).
class SavedAddressesScreen extends ConsumerWidget {
  const SavedAddressesScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final z = context.z;
    final addrs = ref.watch(addressesProvider);
    return Scaffold(
      appBar: zAppBar(context, 'Saved addresses'),
      body: addrs.isEmpty
          ? EmptyState(
              icon: Icons.location_off_outlined,
              title: 'No saved addresses',
              message: 'Add an address so professionals can find you quickly.',
              actionLabel: 'Add address',
              onAction: () => context.push('/addresses/new',
                  extra: const AddAddressArgs(lat: kHomeLat, lng: kHomeLng, area: 'Bengaluru')))
          : ListView(padding: const EdgeInsets.all(ZSpace.screenPad), children: [
              for (final a in addrs)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ZCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Icon(a.label == 'Work' ? Icons.work_outline : Icons.home_outlined,
                            color: z.accent),
                        const SizedBox(width: 8),
                        Text(a.label,
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: z.text)),
                        if (a.isDefault) ...[
                          const SizedBox(width: 8),
                          const StatusBadge('Default', kind: BadgeKind.success),
                        ],
                        const Spacer(),
                        PopupMenuButton<String>(
                          tooltip: 'Address options',
                          onSelected: (v) async {
                            final n = ref.read(addressesProvider.notifier);
                            if (v == 'default') await n.setDefault(a.id);
                            if (!context.mounted) return;
                            if (v == 'delete') {
                              final ok = await confirmDialog(context,
                                  title: 'Delete address?',
                                  message: 'This address will be removed from your account.',
                                  confirmLabel: 'Delete',
                                  destructive: true);
                              if (ok) await n.remove(a.id);
                            }
                          },
                          itemBuilder: (_) => [
                            if (!a.isDefault)
                              const PopupMenuItem(value: 'default', child: Text('Make default')),
                            const PopupMenuItem(value: 'delete', child: Text('Delete')),
                          ],
                        ),
                      ]),
                      const SizedBox(height: 6),
                      Text('${a.oneLine}, ${a.pincode}',
                          style: TextStyle(fontSize: 13.5, height: 1.4, color: z.textSecondary)),
                      if (a.landmark.isNotEmpty)
                        Text('Landmark: ${a.landmark}',
                            style: TextStyle(fontSize: 12.5, color: z.textMuted)),
                    ]),
                  ),
                ),
              const SizedBox(height: 4),
              SecondaryButton(
                  label: 'Add new address',
                  icon: Icons.add_rounded,
                  onPressed: () => context.push('/addresses/new',
                      extra: const AddAddressArgs(lat: kHomeLat, lng: kHomeLng, area: 'Bengaluru'))),
            ]),
    );
  }
}
