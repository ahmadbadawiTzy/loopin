import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/loopin_brand.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/chat_repository.dart';

class ChatListPage extends ConsumerWidget {
  const ChatListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final convsAsync = ref.watch(conversationsProvider);

    return Scaffold(
      appBar: LoopinAppBar(title: const Text('Percakapan')),
      body: ResponsiveContainer(
        child: convsAsync.when(
          loading: () => const LoadingView(message: 'Memuat percakapan...'),
          error: (e, _) => ErrorView(
            message: e.toString(),
            onRetry: () => ref.invalidate(conversationsProvider),
          ),
          data: (convs) {
            if (convs.isEmpty) {
              return const EmptyView(
                message: 'Belum ada percakapan dengan penjual atau pembeli.',
                icon: Icons.chat_bubble_outline,
              );
            }
            return RefreshIndicator(
              onRefresh: () async => ref.invalidate(conversationsProvider),
              child: ListView.separated(
                padding: const EdgeInsets.all(AppSizes.s12),
                itemCount: convs.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, idx) {
                  final c = convs[idx];
                  return Material(
                    color: AppColors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radius),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    child: ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: c.productImageUrl != null
                              ? CachedNetworkImage(
                                  imageUrl: c.productImageUrl!,
                                  fit: BoxFit.cover,
                                  memCacheWidth: 192,
                                )
                              : Container(
                                  color: AppColors.borderLight,
                                  child: const Icon(Icons.checkroom, size: 20),
                                ),
                        ),
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              c.counterpartName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: c.unreadCount > 0
                                    ? FontWeight.w800
                                    : FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${c.lastMessageAt.toLocal().hour.toString().padLeft(2, '0')}:${c.lastMessageAt.toLocal().minute.toString().padLeft(2, '0')}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.productTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.primaryDeep,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (c.lastMessageBody != null &&
                              c.lastMessageBody!.isNotEmpty)
                            Text(
                              c.lastMessageBody!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: c.unreadCount > 0
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                                color: c.unreadCount > 0
                                    ? AppColors.textPrimary
                                    : AppColors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                      trailing: c.unreadCount > 0
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryDeep,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                c.unreadCount > 99 ? '99+' : '${c.unreadCount}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            )
                          : const Icon(Icons.chevron_right),
                      onTap: () => context.push('/chat/${c.id}'),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class ChatRoomPage extends ConsumerStatefulWidget {
  final String conversationId;

  const ChatRoomPage({super.key, required this.conversationId});

  @override
  ConsumerState<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends ConsumerState<ChatRoomPage> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  bool _sending = false;

  int _lastMessageCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final user = ref.read(authStateProvider).asData?.value;
      if (user != null) {
        ref
            .read(chatRepositoryProvider)
            .markConversationRead(widget.conversationId, user.uid);
      }
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final user = ref.read(authStateProvider).asData?.value;
    final text = _messageController.text.trim();
    if (user == null || text.isEmpty || _sending) return;

    setState(() => _sending = true);
    _messageController.clear();
    try {
      await ref
          .read(chatRepositoryProvider)
          .sendMessage(
            conversationId: widget.conversationId,
            senderId: user.uid,
            body: text,
          );
      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        if (_messageController.text.isEmpty) _messageController.text = text;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengirim pesan: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).asData?.value;
    final convAsync = ref.watch(
      conversationDetailProvider(widget.conversationId),
    );
    final messagesAsync = ref.watch(
      chatMessagesStreamProvider(widget.conversationId),
    );

    final conv = convAsync.asData?.value;

    return Scaffold(
      appBar: LoopinAppBar(
        title: Text(
          conv != null ? conv.counterpartName : 'Chat Produk',
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: ResponsiveContainer(
        child: Column(
          children: [
            if (conv != null)
              InkWell(
                onTap: () => context.push('/product/${conv.productId}'),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(bottom: BorderSide(color: AppColors.border)),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: SizedBox(
                          width: 40,
                          height: 40,
                          child: conv.productImageUrl != null
                              ? CachedNetworkImage(
                                  imageUrl: conv.productImageUrl!,
                                  fit: BoxFit.cover,
                                )
                              : Container(
                                  color: AppColors.borderLight,
                                  child: const Icon(Icons.checkroom, size: 18),
                                ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              conv.productTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            if (conv.productPrice != null)
                              Text(
                                CurrencyFormatter.format(conv.productPrice!),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryDeep,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const Text(
                        'Lihat Produk',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryDeep,
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right,
                        size: 18,
                        color: AppColors.primaryDeep,
                      ),
                    ],
                  ),
                ),
              ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              color: AppColors.notesBg,
              child: const Text(
                'Gunakan chat untuk bertanya kondisi barang. Pembayaran resmi tetap melalui Checkout Loopin.',
                style: TextStyle(fontSize: 11.5, color: AppColors.notesText),
              ),
            ),
            Expanded(
              child: messagesAsync.when(
                loading: () => const LoadingView(message: 'Memuat pesan...'),
                error: (err, _) => ErrorView(
                  message: 'Gagal memuat pesan: $err',
                  onRetry: () => ref.invalidate(
                    chatMessagesStreamProvider(widget.conversationId),
                  ),
                ),
                data: (messages) {
                  if (messages.isEmpty) {
                    return const EmptyView(
                      message:
                          'Mulai tanyakan detail atau kondisi pakaian ini.',
                      icon: Icons.chat_outlined,
                    );
                  }
                  if (user != null &&
                      messages.any(
                        (m) => m.senderId != user.uid && !m.isRead,
                      )) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!mounted) return;
                      ref
                          .read(chatRepositoryProvider)
                          .markConversationRead(
                            widget.conversationId,
                            user.uid,
                          );
                    });
                  }
                  if (messages.length != _lastMessageCount) {
                    final shouldScroll = messages.length > _lastMessageCount;
                    _lastMessageCount = messages.length;
                    if (shouldScroll) {
                      _scrollToBottom();
                    }
                  }
                  return ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(14),
                    itemCount: messages.length,
                    itemBuilder: (context, idx) {
                      final m = messages[idx];
                      final isMe = m.senderId == user?.uid;
                      final timeStr =
                          '${m.createdAt.toLocal().hour.toString().padLeft(2, '0')}:${m.createdAt.toLocal().minute.toString().padLeft(2, '0')}';
                      return Align(
                        alignment: isMe
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          constraints: const BoxConstraints(maxWidth: 280),
                          decoration: BoxDecoration(
                            color: isMe
                                ? AppColors.primarySoft
                                : AppColors.surface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: isMe
                                ? CrossAxisAlignment.end
                                : CrossAxisAlignment.start,
                            children: [
                              Text(
                                m.body,
                                style: const TextStyle(fontSize: 13.5),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                timeStr,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppColors.textMuted,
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
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        textInputAction: TextInputAction.send,
                        decoration: const InputDecoration(
                          hintText: 'Tulis pesan...',
                          isDense: true,
                        ),
                        onSubmitted: (_) => _send(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _sending ? null : _send,
                      icon: _sending
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.primaryDeep,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
