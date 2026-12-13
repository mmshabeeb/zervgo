import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import '../../state/providers.dart';

/// 18. Messages tab
class MessagesScreen extends ConsumerStatefulWidget {
  const MessagesScreen({super.key});
  @override
  ConsumerState<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends ConsumerState<MessagesScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final all = ref.watch(conversationsProvider);
    final convs = all.where((c) {
      if (_q.isEmpty) return true;
      final s = _q.toLowerCase();
      return c.title.toLowerCase().contains(s) ||
          c.subtitle.toLowerCase().contains(s) ||
          (c.last?.text.toLowerCase().contains(s) ?? false);
    }).toList();
    // Ensure Support is always pinned on top even for brand-new accounts.
    final hasSupport = all.any((c) => c.isSupport);
    return Scaffold(
      appBar: zAppBar(context, 'Messages', back: false),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(ZSpace.screenPad, 4, ZSpace.screenPad, 8),
          child: TextField(
            onChanged: (v) => setState(() => _q = v.trim()),
            decoration: InputDecoration(
                hintText: 'Search chats',
                prefixIcon: Icon(Icons.search_rounded, color: z.textMuted)),
          ),
        ),
        Expanded(
          child: ListView(padding: const EdgeInsets.symmetric(horizontal: ZSpace.screenPad), children: [
            if (!hasSupport && _q.isEmpty)
              _Tile(
                leading: const _SupportAvatar(),
                title: 'ZervGo Support · 24/7',
                subtitle: 'Chat with us any time',
                time: '',
                unread: 0,
                onTap: () {
                  final c = ref.read(actionsProvider).support();
                  context.push('/messages/${c.id}');
                },
              ),
            for (final c in convs)
              _Tile(
                leading: c.isSupport ? const _SupportAvatar() : Avatar(c.title, size: 48),
                title: c.isSupport ? 'ZervGo Support · 24/7' : '${c.title} · ${c.subtitle}',
                subtitle: c.last == null ? 'No messages yet' : c.last!.text,
                time: c.last == null ? '' : Fmt.relative(c.last!.at),
                unread: c.unread,
                readOnly: c.readOnly,
                onTap: () => context.push('/messages/${c.id}'),
              ),
            if (convs.isEmpty && hasSupport)
              const SizedBox(
                  height: 280,
                  child: EmptyState(icon: Icons.search_off_rounded, title: 'No chats found')),
            if (all.where((c) => !c.isSupport).isEmpty && _q.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 40),
                child: Text(
                    'Chats with your professionals appear here once a booking is confirmed.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: z.textSecondary, height: 1.4)),
              ),
          ]),
        ),
      ]),
    );
  }
}

class _SupportAvatar extends StatelessWidget {
  const _SupportAvatar();
  @override
  Widget build(BuildContext context) => Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(color: ZColors.red, borderRadius: BorderRadius.circular(ZRadius.avatarSm)),
        child: const Icon(Icons.headset_mic_outlined, color: Colors.white),
      );
}

class _Tile extends StatelessWidget {
  const _Tile(
      {required this.leading,
      required this.title,
      required this.subtitle,
      required this.time,
      required this.unread,
      required this.onTap,
      this.readOnly = false});
  final Widget leading;
  final String title;
  final String subtitle;
  final String time;
  final int unread;
  final VoidCallback onTap;
  final bool readOnly;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ZCard(
        onTap: onTap,
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          leading,
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: z.text)),
              const SizedBox(height: 2),
              Text(subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: unread > 0 ? FontWeight.w700 : FontWeight.w500,
                      color: unread > 0 ? z.text : z.textSecondary)),
            ]),
          ),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(time, style: TextStyle(fontSize: 11.5, color: z.textMuted)),
            const SizedBox(height: 4),
            if (unread > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration:
                    BoxDecoration(color: ZColors.red, borderRadius: BorderRadius.circular(10)),
                child: Text('$unread',
                    style: const TextStyle(
                        color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
              )
            else if (readOnly)
              Icon(Icons.lock_outline_rounded, size: 14, color: z.textMuted),
          ]),
        ]),
      ),
    );
  }
}

/// 19. Chat
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.conversationId});
  final String conversationId;
  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  int _seen = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(actionsProvider).markRead(widget.conversationId);
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _send(String text, {MsgType type = MsgType.text}) async {
    final t = text.trim();
    if (t.isEmpty) return;
    // Soft warning for phone numbers and external links.
    if (type == MsgType.text && Validators.looksLikeContactInfo(t)) {
      final ok = await confirmDialog(context,
          title: 'Keep it in ZervGo',
          message:
              'Sharing phone numbers or links outside the app removes safety protections like masked calls. Send anyway?',
          confirmLabel: 'Send anyway');
      if (!ok) return;
    }
    try {
      await ref.read(actionsProvider).send(widget.conversationId, t, type: type);
      _text.clear();
      _toBottom();
    } catch (e) {
      if (mounted) showToast(context, errorText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final c = ref.watch(conversationProvider(widget.conversationId));
    if (c == null) {
      return Scaffold(
          appBar: zAppBar(context, 'Chat'),
          body: const EmptyState(icon: Icons.chat_bubble_outline_rounded, title: 'Conversation not found'));
    }
    if (c.messages.length != _seen) {
      _seen = c.messages.length;
      _toBottom();
      if (c.unread > 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) ref.read(actionsProvider).markRead(c.id);
        });
      }
    }
    final order = c.orderId == null ? null : ref.watch(orderProvider(c.orderId!));
    final live = order != null && order.status.isActive;
    final subtitle = c.isSupport
        ? 'Replies in a few minutes'
        : order?.status == OrderStatus.onTheWay
            ? 'Arriving in ${order?.etaMin ?? '--'} min'
            : (order?.status.customerLabel ?? c.subtitle);

    return Scaffold(
      appBar: AppBar(
        leading: const ZBackButton(),
        leadingWidth: 56,
        centerTitle: false,
        titleSpacing: 4,
        title: Row(children: [
          c.isSupport
              ? Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                      color: ZColors.red, borderRadius: BorderRadius.circular(ZRadius.avatarSm - 2)),
                  child: const Icon(Icons.headset_mic_outlined, color: Colors.white, size: 20))
              : Avatar(c.title, size: 40),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(c.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, color: z.text)),
              Text(subtitle,
                  style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: live ? z.success : z.textSecondary)),
            ]),
          ),
        ]),
        actions: [
          if (!c.readOnly && !c.isSupport && order != null && order.status.stage >= 1 && order.status.stage <= 5)
            IconButton(
              tooltip: 'Call (masked number)',
              icon: Icon(Icons.call_outlined, color: z.accent),
              onPressed: () async {
                final ok = await confirmDialog(context,
                    title: 'Call ${c.title.split(' ').first}?',
                    message: 'You will be connected through a private ZervGo number.',
                    confirmLabel: 'Call');
                if (ok && context.mounted) showToast(context, 'Connecting your call through ZervGo…');
              },
            ),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.all(ZSpace.screenPad),
            itemCount: c.messages.length + 1,
            itemBuilder: (_, i) {
              if (i == 0) {
                return Center(
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                        color: z.surface,
                        borderRadius: BorderRadius.circular(ZRadius.chip),
                        border: Border.all(color: z.line)),
                    child: Text(
                        c.isSupport
                            ? 'ZervGo Support · 24/7'
                            : '${_dayLabel(c.messages.firstOrNull?.at ?? DateTime.now())} · ${c.subtitle} · Order #${c.orderId}',
                        style: TextStyle(fontSize: 11.5, color: z.textSecondary, fontWeight: FontWeight.w600)),
                  ),
                );
              }
              final m = c.messages[i - 1];
              return _Bubble(m);
            },
          ),
        ),
        if (c.readOnly)
          Container(
            width: double.infinity,
            color: z.surface,
            padding: const EdgeInsets.all(14),
            child: SafeArea(
              top: false,
              child: Row(children: [
                Icon(Icons.lock_outline_rounded, size: 18, color: z.textMuted),
                const SizedBox(width: 8),
                Expanded(
                    child: Text('This chat is read-only. Orders close to chat 7 days after completion.',
                        style: TextStyle(fontSize: 12.5, color: z.textSecondary))),
              ]),
            ),
          )
        else ...[
          if (!c.isSupport)
            SizedBox(
              height: 46,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: ZSpace.screenPad, vertical: 4),
                children: [
                  PillChip('Share live location',
                      icon: Icons.my_location_rounded,
                      onTap: () => _send('Shared live location', type: MsgType.location)),
                  const SizedBox(width: 8),
                  PillChip('Gate code 1234', onTap: () => _send('Gate code 1234')),
                  const SizedBox(width: 8),
                  PillChip('Where are you?', onTap: () => _send('Where are you now?')),
                ],
              ),
            ),
          Container(
            color: z.surface,
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
            child: SafeArea(
              top: false,
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: _text,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _send,
                    decoration: const InputDecoration(hintText: 'Type a message'),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Send message',
                  onPressed: () => _send(_text.text),
                  style: IconButton.styleFrom(
                      backgroundColor: ZColors.red,
                      minimumSize: const Size(48, 48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ZRadius.input))),
                  icon: const Icon(Icons.send_rounded, color: Colors.white),
                ),
              ]),
            ),
          ),
        ],
      ]),
    );
  }

  String _dayLabel(DateTime d) {
    final n = DateTime.now();
    if (d.year == n.year && d.month == n.month && d.day == n.day) return 'Today';
    return DateFormat('d MMM').format(d);
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.m);
  final ChatMessage m;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    if (m.type == MsgType.system) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(m.text,
              style: TextStyle(fontSize: 12, color: z.textMuted, fontStyle: FontStyle.italic)),
        ),
      );
    }
    final mine = m.fromMe;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .76),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: mine ? ZColors.red : z.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(mine ? 18 : 4),
            bottomRight: Radius.circular(mine ? 4 : 18),
          ),
          border: mine ? null : Border.all(color: z.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
              if (m.type == MsgType.location) ...[
                Icon(Icons.location_on, size: 18, color: mine ? Colors.white : z.accent),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(m.text,
                    style: TextStyle(
                        fontSize: 14.5, height: 1.3, color: mine ? Colors.white : z.text)),
              ),
            ]),
            const SizedBox(height: 3),
            Text(DateFormat('h:mm a').format(m.at),
                style: TextStyle(
                    fontSize: 10.5, color: mine ? Colors.white70 : z.textMuted)),
          ],
        ),
      ),
    );
  }
}
