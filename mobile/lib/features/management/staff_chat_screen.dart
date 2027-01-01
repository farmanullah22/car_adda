import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/travel_models.dart';
import '../../core/network/realtime_service.dart';
import '../../core/providers/app_providers.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';
import 'management_providers.dart';
import 'management_widgets.dart';

class StaffChatScreen extends ConsumerStatefulWidget {
  const StaffChatScreen({super.key});

  @override
  ConsumerState<StaffChatScreen> createState() => _StaffChatScreenState();
}

class _StaffChatScreenState extends ConsumerState<StaffChatScreen> {
  String _roleFilter = 'all';
  String _searchQuery = '';
  ChatContactModel? _selectedPeer;

  Color _roleColor(String role) {
    switch (role) {
      case 'super_admin':
        return AppColors.goldAccent;
      case 'manager':
        return AppColors.forestSecondary;
      case 'monshi':
        return AppColors.emeraldPrimary;
      default:
        return AppColors.info;
    }
  }

  void _openConversation(ChatContactModel peer) {
    final isWide = MediaQuery.sizeOf(context).width >= 900;
    if (isWide) {
      setState(() => _selectedPeer = peer);
      ref.invalidate(chatMessagesProvider(peer.id));
      ref.invalidate(chatContactsProvider);
    } else {
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => _ChatThreadScreen(peer: peer)))
          .then((_) => ref.invalidate(chatContactsProvider));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final contactsAsync = ref.watch(chatContactsProvider);
    final myRole = ref.watch(authProvider).user?.role ?? 'driver';
    final onlineIds = ref.watch(realtimeServiceProvider).onlineUserIds;
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${s.appName} — ${s.navChat}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
            Text(s.chatSubtitle, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => ref.read(languageProvider.notifier).toggle(),
            icon: const Icon(Icons.translate_rounded),
          ),
          IconButton(
            onPressed: () => ref.invalidate(chatContactsProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: ResponsiveCenter(
        maxWidth: 1120,
        child: contactsAsync.when(
          loading: () => const ManagementLoadingView(maxWidth: 960, count: 4),
          error: (err, _) => ErrorStateView(
            message: ref.read(dioClientProvider).parseError(err).message,
            onRetry: () => ref.invalidate(chatContactsProvider),
          ),
          data: (contacts) {
            final filtered = contacts.where((c) {
              if (_roleFilter != 'all' && c.role != _roleFilter) return false;
              if (_searchQuery.trim().isNotEmpty) {
                final q = _searchQuery.trim().toLowerCase();
                final match = c.fullName.toLowerCase().contains(q) ||
                    c.phone.toLowerCase().contains(q) ||
                    c.assignedVehicle.toLowerCase().contains(q) ||
                    c.standName.toLowerCase().contains(q) ||
                    c.addaName.toLowerCase().contains(q);
                if (!match) return false;
              }
              return true;
            }).toList();

            final listPane = Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Column(
                    children: [
                      TextField(
                        onChanged: (v) => setState(() => _searchQuery = v),
                        decoration: InputDecoration(
                          hintText: s.t('نام، فون یا گاڑی تلاش کریں...', 'Search name, stand, or vehicle...'),
                          prefixIcon: const Icon(Icons.search_rounded),
                          isDense: true,
                        ),
                      ),
                      if (myRole == 'manager' || myRole == 'monshi') ...[
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final opt in [
                                ('all', s.allFilter),
                                if (myRole == 'manager') ('super_admin', s.roleLabel('super_admin')),
                                if (myRole != 'manager') ('manager', s.roleLabel('manager')),
                                if (myRole == 'manager') ('monshi', s.roleLabel('monshi')),
                                ('driver', s.roleLabel('driver')),
                              ]) ...[
                                ChoiceChip(
                                  label: Text(opt.$2),
                                  selected: _roleFilter == opt.$1,
                                  labelStyle: TextStyle(
                                    color: _roleFilter == opt.$1 ? Colors.white : null,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  onSelected: (_) => setState(() => _roleFilter = opt.$1),
                                ),
                                const SizedBox(width: 8),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: filtered.isEmpty
                      ? EmptyStateView(
                          icon: Icons.chat_bubble_outline_rounded,
                          title: s.noData,
                          subtitle: s.t('کوئی رابطہ نہیں ملا', 'No matching contacts in your permitted scope'),
                        )
                      : RefreshIndicator(
                          onRefresh: () async => ref.invalidate(chatContactsProvider),
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 10),
                            itemBuilder: (_, i) {
                              final c = filtered[i];
                              final selected = isWide && _selectedPeer?.id == c.id;
                              final isOnline = c.online || onlineIds.contains(c.id);
                              final locationTag = c.standName.isNotEmpty
                                  ? c.standName
                                  : (c.addaName.isNotEmpty ? c.addaName : '');

                              return AppInteractiveCard(
                                onTap: () => _openConversation(c),
                                padding: const EdgeInsets.all(14),
                                borderColor: selected ? AppColors.emeraldPrimary : null,
                                child: Row(
                                  children: [
                                    Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        CircleAvatar(
                                          radius: 24,
                                          backgroundColor: _roleColor(c.role).withValues(alpha: 0.14),
                                          child: Text(
                                            c.fullName.isNotEmpty ? c.fullName[0].toUpperCase() : '?',
                                            style: TextStyle(
                                              color: _roleColor(c.role),
                                              fontWeight: FontWeight.w800,
                                              fontSize: 17,
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          bottom: 0,
                                          right: 0,
                                          child: Container(
                                            width: 12,
                                            height: 12,
                                            decoration: BoxDecoration(
                                              color: isOnline ? AppColors.success : AppColors.textSecondary,
                                              shape: BoxShape.circle,
                                              border: Border.all(color: Colors.white, width: 2),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  c.fullName,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                                                ),
                                              ),
                                              StatusPill(
                                                label: s.roleLabel(c.role),
                                                color: _roleColor(c.role),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            c.lastMessage.isNotEmpty
                                                ? c.lastMessage
                                                : [
                                                    if (locationTag.isNotEmpty) locationTag,
                                                    if (c.assignedVehicle.isNotEmpty) c.assignedVehicle,
                                                    if (c.phone.isNotEmpty) c.phone,
                                                  ].join(' • '),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(context).textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (c.unreadCount > 0) ...[
                                      const SizedBox(width: 8),
                                      CircleAvatar(
                                        radius: 12,
                                        backgroundColor: AppColors.emeraldPrimary,
                                        child: Text(
                                          '${c.unreadCount}',
                                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                ),
              ],
            );

            if (!isWide) return listPane;

            final activePeer = _selectedPeer ?? (filtered.isNotEmpty ? filtered.first : null);
            return Row(
              children: [
                SizedBox(width: 390, child: listPane),
                const VerticalDivider(width: 1),
                Expanded(
                  child: activePeer == null
                      ? EmptyStateView(
                          icon: Icons.chat_rounded,
                          title: s.navChat,
                          subtitle: s.t('گفتگو شروع کرنے کے لیے عملے کا رکن منتخب کریں', 'Select a staff member to start messaging'),
                        )
                      : _ChatThreadPane(key: ValueKey(activePeer.id), peer: activePeer),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ChatThreadScreen extends StatelessWidget {
  final ChatContactModel peer;
  const _ChatThreadScreen({required this.peer});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(peer.fullName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
            Text(
              '${peer.phone}${peer.assignedVehicle.isNotEmpty ? ' • ${peer.assignedVehicle}' : ''}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      body: _ChatThreadPane(peer: peer),
    );
  }
}

class _ChatThreadPane extends ConsumerStatefulWidget {
  final ChatContactModel peer;
  const _ChatThreadPane({super.key, required this.peer});

  @override
  ConsumerState<_ChatThreadPane> createState() => _ChatThreadPaneState();
}

class _ChatThreadPaneState extends ConsumerState<_ChatThreadPane> {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _sending = false;

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    _msgCtrl.clear();
    try {
      await ref.read(chatContactsProvider.notifier).sendMessage(widget.peer.id, text);
      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ref.read(dioClientProvider).parseError(e).message), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final meId = ref.watch(authProvider).user?.id ?? '';
    final msgsAsync = ref.watch(chatMessagesProvider(widget.peer.id));
    final onlineIds = ref.watch(realtimeServiceProvider).onlineUserIds;
    final peerOnline = widget.peer.online || onlineIds.contains(widget.peer.id);

    ref.listen<AsyncValue<List<ChatMessageModel>>>(chatMessagesProvider(widget.peer.id), (_, next) {
      if (next.hasValue) _scrollToBottom();
    });

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          color: AppColors.emeraldPrimary.withValues(alpha: 0.08),
          child: Row(
            children: [
              Icon(
                Icons.circle,
                size: 10,
                color: peerOnline ? AppColors.success : AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
              StatusPill(label: s.roleLabel(widget.peer.role), color: AppColors.emeraldPrimary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  [
                    widget.peer.fullName,
                    if (widget.peer.standName.isNotEmpty) widget.peer.standName,
                    if (widget.peer.assignedVehicle.isNotEmpty) widget.peer.assignedVehicle,
                  ].join(' • '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh_rounded, size: 20),
                onPressed: () => ref.invalidate(chatMessagesProvider(widget.peer.id)),
              ),
            ],
          ),
        ),
        Expanded(
          child: msgsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => ErrorStateView(
              message: ref.read(dioClientProvider).parseError(err).message,
              onRetry: () => ref.invalidate(chatMessagesProvider(widget.peer.id)),
            ),
            data: (messages) {
              if (messages.isEmpty) {
                return EmptyStateView(
                  icon: Icons.mark_chat_unread_outlined,
                  title: s.t('ابھی کوئی پیغام نہیں', 'No messages yet'),
                  subtitle: s.t('نیچے سے پہلا پیغام بھیجیں', 'Send your first message below'),
                );
              }
              return ListView.builder(
                controller: _scrollCtrl,
                padding: const EdgeInsets.all(16),
                itemCount: messages.length,
                itemBuilder: (_, i) {
                  final m = messages[i];
                  final isMine = m.senderId == meId || (meId.isEmpty && m.senderId != widget.peer.id);
                  return Align(
                    alignment: isMine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      constraints: const BoxConstraints(maxWidth: 420),
                      decoration: BoxDecoration(
                        color: isMine ? AppColors.emeraldPrimary : Theme.of(context).cardColor,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(16),
                          topRight: const Radius.circular(16),
                          bottomLeft: Radius.circular(isMine ? 16 : 4),
                          bottomRight: Radius.circular(isMine ? 4 : 16),
                        ),
                        border: isMine ? null : Border.all(color: AppColors.borderLight),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.text,
                            style: TextStyle(
                              color: isMine ? Colors.white : Theme.of(context).textTheme.bodyMedium?.color,
                              fontSize: 14,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            AppFormatters.time(m.createdAt),
                            style: TextStyle(
                              fontSize: 10.5,
                              color: isMine ? Colors.white.withValues(alpha: 0.78) : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              border: const Border(top: BorderSide(color: AppColors.borderLight)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _msgCtrl,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(
                      hintText: s.typeMessageHint,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _sending ? null : _send,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.emeraldPrimary,
                    foregroundColor: Colors.white,
                  ),
                  icon: _sending
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
