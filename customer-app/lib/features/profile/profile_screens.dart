import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import '../../state/providers.dart';

/// 20. Profile
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final z = context.z;
    final user = ref.watch(sessionProvider).user;
    final orders = ref.watch(ordersProvider).length;
    final favs = ref.watch(favoritesProvider).length;
    final addrs = ref.watch(addressesProvider).length;
    final mode = ref.watch(themeModeProvider);
    if (user == null) return const SizedBox();

    Widget menu(IconData icon, String label, VoidCallback onTap, {Color? color}) => Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 54),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(children: [
                  Icon(icon, color: color ?? z.accent, size: 22),
                  const SizedBox(width: 14),
                  Expanded(
                      child: Text(label,
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14.5, color: color ?? z.text))),
                  if (color == null) Icon(Icons.chevron_right_rounded, color: z.textMuted),
                ]),
              ),
            ),
          ),
        );

    return Scaffold(
      body: ListView(padding: EdgeInsets.zero, children: [
        HeroBox(
          padding: EdgeInsets.fromLTRB(
              ZSpace.screenPad, MediaQuery.paddingOf(context).top + 18, ZSpace.screenPad, 54),
          child: Row(children: [
            Container(
              width: 68,
              height: 68,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: ZColors.red, borderRadius: BorderRadius.circular(ZRadius.avatarLg - 4)),
              child: Text(Fmt.initials(user.name),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 24)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(user.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                Text(user.displayPhone,
                    style: TextStyle(color: Colors.white.withValues(alpha: .8), fontSize: 13)),
              ]),
            ),
            OutlinedButton(
              onPressed: () => context.push('/profile/edit'),
              style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  minimumSize: const Size(64, 44),
                  side: const BorderSide(color: Colors.white54)),
              child: const Text('Edit'),
            ),
          ]),
        ),
        Transform.translate(
          offset: const Offset(0, -30),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: ZSpace.screenPad),
            child: ZCard(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(children: [
                _Stat('$orders', 'Orders'),
                _Stat('$favs', 'Favorites'),
                _Stat('$addrs', 'Addresses'),
              ]),
            ),
          ),
        ),
        Transform.translate(
          offset: const Offset(0, -14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: ZSpace.screenPad),
              child: ZCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Appearance',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: z.text)),
                  const SizedBox(height: 2),
                  Text(
                      switch (mode) {
                        ThemeMode.light => 'Light theme',
                        ThemeMode.dark => 'Dark theme',
                        ThemeMode.system => 'Follows your device',
                      },
                      style: TextStyle(fontSize: 12.5, color: z.textSecondary)),
                  const SizedBox(height: 12),
                  Row(children: [
                    for (final m in ThemeMode.values) ...[
                      Expanded(
                        child: Semantics(
                          button: true,
                          selected: mode == m,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(ZRadius.input),
                            onTap: () {
                              ref.read(themeModeProvider.notifier).set(m);
                            },
                            child: Container(
                              height: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: mode == m ? ZColors.red : Colors.transparent,
                                borderRadius: BorderRadius.circular(ZRadius.input),
                                border: Border.all(color: mode == m ? ZColors.red : z.line),
                              ),
                              child: Text(
                                  switch (m) {
                                    ThemeMode.light => 'Light',
                                    ThemeMode.dark => 'Dark',
                                    ThemeMode.system => 'System',
                                  },
                                  style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                      color: mode == m ? Colors.white : z.text)),
                            ),
                          ),
                        ),
                      ),
                      if (m != ThemeMode.system) const SizedBox(width: 8),
                    ],
                  ]),
                ]),
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: ZSpace.screenPad),
              child: ZCard(
                padding: EdgeInsets.zero,
                child: Column(children: [
                  menu(Icons.receipt_long_outlined, 'My orders', () => context.go('/bookings')),
                  Divider(color: z.line),
                  menu(Icons.favorite_border_rounded, 'Favorites', () => context.push('/favorites')),
                  Divider(color: z.line),
                  menu(Icons.place_outlined, 'Saved addresses', () => context.push('/addresses')),
                  Divider(color: z.line),
                  menu(Icons.account_balance_wallet_outlined, 'Payment methods',
                      () => context.push('/payment-methods')),
                  Divider(color: z.line),
                  menu(Icons.headset_mic_outlined, '24/7 help and support', () {
                    final c = ref.read(actionsProvider).support();
                    context.push('/messages/${c.id}');
                  }),
                  Divider(color: z.line),
                  menu(Icons.settings_outlined, 'Settings', () => context.push('/settings')),
                  Divider(color: z.line),
                  menu(Icons.logout_rounded, 'Log out', () async {
                    final ok = await confirmDialog(context,
                        title: 'Log out?',
                        message: 'You will need to sign in again with an OTP.',
                        confirmLabel: 'Log out',
                        destructive: true);
                    if (ok) {
                      await ref.read(sessionProvider.notifier).logout();
                      if (context.mounted) context.go('/auth/login');
                    }
                  }, color: z.danger),
                ]),
              ),
            ),
            const SizedBox(height: 18),
            Center(
                child: Text('ZervGo Customer Â· v1.0.0\nBy J&S Engineering',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11.5, color: z.textMuted, height: 1.5))),
            const SizedBox(height: 24),
          ]),
        ),
      ]),
    );
  }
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
        Text(value, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: z.text)),
        Text(label, style: TextStyle(fontSize: 12, color: z.textSecondary)),
      ]),
    );
  }
}

/// Edit profile (name, email) with unsaved-changes dialog.
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});
  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  late final AppUser _user = ref.read(sessionProvider).user!;
  late final _name = TextEditingController(text: _user.name);
  late final _email = TextEditingController(text: _user.email);
  String? _nameErr, _emailErr;
  bool _busy = false;

  bool get _dirty => _name.text.trim() != _user.name || _email.text.trim() != _user.email;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _nameErr = Validators.name(_name.text);
      _emailErr = Validators.emailOptional(_email.text);
    });
    if (_nameErr != null || _emailErr != null) return;
    setState(() => _busy = true);
    try {
      await ref.read(sessionProvider.notifier).updateProfile(name: _name.text, email: _email.text);
      if (!mounted) return;
      showToast(context, 'Profile updated');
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
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final discard = await confirmDialog(context,
            title: 'Discard changes?',
            message: 'You have unsaved changes on this form.',
            confirmLabel: 'Discard',
            cancelLabel: 'Keep editing',
            destructive: true);
        if (discard && context.mounted) context.pop();
      },
      child: Scaffold(
        appBar: zAppBar(context, 'Edit profile'),
        body: ListView(padding: const EdgeInsets.all(ZSpace.screenPad), children: [
          Center(
            child: Container(
              width: 88,
              height: 88,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: ZColors.navy, borderRadius: BorderRadius.circular(ZRadius.avatarLg)),
              child: Text(Fmt.initials(_name.text),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 30)),
            ),
          ),
          const SizedBox(height: 22),
          Text('Full name', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: z.textSecondary)),
          const SizedBox(height: 6),
          TextField(
            controller: _name,
            onChanged: (_) => setState(() {}),
            textCapitalization: TextCapitalization.words,
            inputFormatters: [LengthLimitingTextInputFormatter(60)],
            decoration: InputDecoration(errorText: _nameErr),
          ),
          const SizedBox(height: 16),
          Text('Mobile number', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: z.textSecondary)),
          const SizedBox(height: 6),
          TextField(
            enabled: false,
            controller: TextEditingController(text: _user.displayPhone),
            decoration: const InputDecoration(helperText: 'Contact support to change your number'),
          ),
          const SizedBox(height: 16),
          Text('Email (optional)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: z.textSecondary)),
          const SizedBox(height: 6),
          TextField(
            controller: _email,
            onChanged: (_) => setState(() {}),
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(errorText: _emailErr),
          ),
          const SizedBox(height: 26),
          PrimaryButton(label: 'Save changes', loading: _busy, onPressed: _dirty ? _save : null),
        ]),
      ),
    );
  }
}

class PaymentMethodsScreen extends ConsumerStatefulWidget {
  const PaymentMethodsScreen({super.key});
  @override
  ConsumerState<PaymentMethodsScreen> createState() => _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends ConsumerState<PaymentMethodsScreen> {
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final b = ref.read(backendProvider);
    final methods = b.savedPaymentMethods();
    return Scaffold(
      appBar: zAppBar(context, 'Payment methods'),
      body: ListView(padding: const EdgeInsets.all(ZSpace.screenPad), children: [
        if (methods.isEmpty)
          const SizedBox(
              height: 240,
              child: EmptyState(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'No saved methods',
                  message: 'Add a UPI ID for faster checkout.')),
        for (final m in methods)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ZCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Row(children: [
                Icon(m.startsWith('UPI') ? Icons.account_balance_outlined : Icons.credit_card_outlined,
                    color: z.accent),
                const SizedBox(width: 12),
                Expanded(child: Text(m, style: TextStyle(fontWeight: FontWeight.w700, color: z.text))),
                IconButton(
                  tooltip: 'Remove $m',
                  icon: Icon(Icons.delete_outline_rounded, color: z.danger),
                  onPressed: () async {
                    final ok = await confirmDialog(context,
                        title: 'Remove payment method?',
                        message: m,
                        confirmLabel: 'Remove',
                        destructive: true);
                    if (ok) setState(() => b.removePaymentMethod(m));
                  },
                ),
              ]),
            ),
          ),
        const SizedBox(height: 8),
        SecondaryButton(
            label: 'Add UPI ID',
            icon: Icons.add_rounded,
            onPressed: () async {
              final c = TextEditingController();
              final vpa = await showDialog<String>(
                context: context,
                builder: (d) => AlertDialog(
                  title: const Text('Add UPI ID'),
                  content: TextField(
                      controller: c, decoration: const InputDecoration(hintText: 'name@bank')),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
                    TextButton(onPressed: () => Navigator.pop(d, c.text.trim()), child: const Text('Add')),
                  ],
                ),
              );
              if (vpa != null && RegExp(r'^[\w.\-]{2,}@[\w]{2,}$').hasMatch(vpa)) {
                setState(() => b.addUpi(vpa));
              } else if (vpa != null && vpa.isNotEmpty && context.mounted) {
                showToast(context, 'Enter a valid UPI ID like name@bank', error: true);
              }
            }),
        const SizedBox(height: 14),
        Text('Card details are handled by the payment gateway and are never stored on ZervGo servers.',
            style: TextStyle(fontSize: 12, color: z.textMuted, height: 1.4)),
      ]),
    );
  }
}

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});
  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final prefs = ref.read(sharedPrefsProvider);
    final push = prefs.getBool(PrefKeys.pushEnabled) ?? true;
    return Scaffold(
      appBar: zAppBar(context, 'Settings'),
      body: ListView(padding: const EdgeInsets.all(ZSpace.screenPad), children: [
        ZCard(
          padding: EdgeInsets.zero,
          child: Column(children: [
            SwitchListTile(
              value: push,
              title: const Text('Push notifications', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Booking updates, arrival alerts and offers'),
              onChanged: (v) async {
                await prefs.setBool(PrefKeys.pushEnabled, v);
                setState(() {});
              },
            ),
            Divider(color: z.line),
            const ListTile(
              title: Text('Language', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('English Â· Hindi and Kannada coming soon'),
              trailing: Icon(Icons.chevron_right_rounded),
            ),
            Divider(color: z.line),
            ListTile(
              title: const Text('Terms of service', style: TextStyle(fontWeight: FontWeight.w700)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => showToast(context, 'Terms open in the browser in production builds.'),
            ),
            Divider(color: z.line),
            ListTile(
              title: const Text('Privacy policy', style: TextStyle(fontWeight: FontWeight.w700)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => showToast(context, 'Privacy policy opens in the browser in production builds.'),
            ),
          ]),
        ),
        const SizedBox(height: 18),
        SecondaryButton(
          label: 'Delete account',
          destructive: true,
          icon: Icons.delete_outline_rounded,
          onPressed: () async {
            final ok = await confirmDialog(context,
                title: 'Delete your account?',
                message:
                    'This permanently removes your profile, saved addresses and favorites. Order history required for invoices is retained as the law requires. This cannot be undone.',
                confirmLabel: 'Delete',
                destructive: true);
            if (!ok || !context.mounted) return;
            try {
              await ref.read(sessionProvider.notifier).deleteAccount();
              if (context.mounted) context.go('/auth/login');
            } catch (e) {
              if (context.mounted) showToast(context, errorText(e), error: true);
            }
          },
        ),
      ]),
    );
  }
}

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});
  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    // Mark as read after the first frame so the unread dots are visible once.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      if (mounted) ref.read(actionsProvider).markNotificationsRead();
    });
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final list = ref.watch(notificationsProvider);
    return Scaffold(
      appBar: zAppBar(context, 'Notifications'),
      body: list.isEmpty
          ? const EmptyState(
              icon: Icons.notifications_none_rounded,
              title: 'No notifications yet',
              message: 'Booking updates will show up here.')
          : ListView.separated(
              padding: const EdgeInsets.all(ZSpace.screenPad),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final n = list[i];
                return ZCard(
                  onTap: n.deepLink == null
                      ? null
                      : () {
                          final id = Uri.parse(n.deepLink!).pathSegments.lastOrNull;
                          if (id != null) context.push('/orders/$id');
                        },
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.only(top: 6, right: 12),
                      decoration: BoxDecoration(
                          color: n.read ? Colors.transparent : ZColors.red, shape: BoxShape.circle),
                    ),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(n.title,
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: z.text)),
                        const SizedBox(height: 2),
                        Text(n.body, style: TextStyle(fontSize: 13, color: z.textSecondary, height: 1.35)),
                      ]),
                    ),
                    Text(Fmt.relative(n.at), style: TextStyle(fontSize: 11.5, color: z.textMuted)),
                  ]),
                );
              },
            ),
    );
  }
}
