import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/logging/app_logger.dart';
import '../../auth/providers/auth_provider.dart';

class ChatConversation {
  final String id;
  final String productId;
  final String buyerId;
  final String sellerId;
  final String productTitle;
  final int? productPrice;
  final String? productImageUrl;
  final String counterpartName;
  final String? lastMessageBody;
  final int unreadCount;
  final DateTime lastMessageAt;

  const ChatConversation({
    required this.id,
    required this.productId,
    required this.buyerId,
    required this.sellerId,
    required this.productTitle,
    this.productPrice,
    this.productImageUrl,
    required this.counterpartName,
    this.lastMessageBody,
    this.unreadCount = 0,
    required this.lastMessageAt,
  });
}

class ChatMessage {
  final String id;
  final String conversationId;
  final String senderId;
  final String body;
  final bool isRead;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.body,
    required this.isRead,
    required this.createdAt,
  });
}

class AppNotification {
  final String id;
  final String type;
  final String title;
  final String body;
  final String? referenceType;
  final String? referenceId;
  final bool isRead;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.referenceType,
    this.referenceId,
    required this.isRead,
    required this.createdAt,
  });
}

class ChatAndNotificationRepository {
  final SupabaseClient _supabase;

  ChatAndNotificationRepository({SupabaseClient? supabase})
    : _supabase = supabase ?? SupabaseConfig.client;

  ChatConversation _mapConversation(
    Map<String, dynamic> m,
    String currentUserId,
    Map<String, String> participantNames, {
    String? lastMessageBody,
    int unreadCount = 0,
  }) {
    final prod = m['products'] as Map<String, dynamic>?;
    final imgs = prod?['product_images'] as List<dynamic>? ?? [];
    String? imgUrl;
    if (imgs.isNotEmpty) {
      final sorted =
          imgs.map((e) => Map<String, dynamic>.from(e as Map)).toList()..sort(
            (a, b) => ((a['sort_order'] as num?) ?? 0).compareTo(
              (b['sort_order'] as num?) ?? 0,
            ),
          );
      imgUrl = sorted.first['download_url'] as String?;
    }
    final isBuyer = m['buyer_id'] == currentUserId;
    final counterpartId = m[isBuyer ? 'seller_id' : 'buyer_id'];
    final counterpartName =
        participantNames[counterpartId] ?? (isBuyer ? 'Penjual' : 'Pembeli');

    return ChatConversation(
      id: m['id'] as String,
      productId: m['product_id'] as String,
      buyerId: m['buyer_id'] as String,
      sellerId: m['seller_id'] as String,
      productTitle: (prod?['title'] as String?) ?? 'Produk Loopin',
      productPrice: (prod?['price'] as num?)?.toInt(),
      productImageUrl: imgUrl,
      counterpartName: counterpartName,
      lastMessageBody: lastMessageBody,
      unreadCount: unreadCount,
      lastMessageAt:
          DateTime.tryParse(m['last_message_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Future<String> getOrCreateConversation({
    required String productId,
    required String buyerId,
    required String sellerId,
  }) async {
    try {
      final existing = await _supabase
          .from('conversations')
          .select('id')
          .eq('product_id', productId)
          .eq('buyer_id', buyerId)
          .eq('seller_id', sellerId)
          .maybeSingle();
      if (existing != null) return existing['id'] as String;

      final inserted = await _supabase
          .from('conversations')
          .insert({
            'product_id': productId,
            'buyer_id': buyerId,
            'seller_id': sellerId,
          })
          .select('id')
          .single();
      return inserted['id'] as String;
    } catch (e) {
      throw ServerException('Gagal memulai percakapan: $e');
    }
  }

  Future<List<ChatConversation>> getConversations(String currentUserId) async {
    try {
      final rows = await _supabase
          .from('conversations')
          .select(
            'id, product_id, buyer_id, seller_id, last_message_at, '
            'products(title, price, product_images(download_url, sort_order))',
          )
          .or('buyer_id.eq.$currentUserId,seller_id.eq.$currentUserId')
          .order('last_message_at', ascending: false);

      final convList = (rows as List).cast<Map<String, dynamic>>();
      final names = await _loadCounterpartNames(convList, currentUserId);
      final convIds = convList.map((r) => r['id'] as String).toList();

      final lastMessageByConv = <String, String>{};
      final unreadByConv = <String, int>{};
      if (convIds.isNotEmpty) {
        final msgRows = await _supabase
            .from('messages')
            .select('conversation_id, sender_id, body, is_read, created_at')
            .inFilter('conversation_id', convIds)
            .order('created_at', ascending: false);

        for (final msg in (msgRows as List).cast<Map<String, dynamic>>()) {
          final convId = msg['conversation_id'] as String;
          lastMessageByConv.putIfAbsent(convId, () => msg['body'] as String);
          final isUnread =
              msg['sender_id'] != currentUserId &&
              ((msg['is_read'] as bool?) ?? false) == false;
          if (isUnread) {
            unreadByConv[convId] = (unreadByConv[convId] ?? 0) + 1;
          }
        }
      }

      return convList
          .map(
            (row) => _mapConversation(
              row,
              currentUserId,
              names,
              lastMessageBody: lastMessageByConv[row['id'] as String],
              unreadCount: unreadByConv[row['id'] as String] ?? 0,
            ),
          )
          .toList();
    } catch (e) {
      throw ServerException('Gagal memuat daftar chat: $e');
    }
  }

  Stream<List<ChatConversation>> watchConversations(String currentUserId) {
    late final StreamController<List<ChatConversation>> controller;
    RealtimeChannel? channel;
    var disposed = false;

    Future<void> emit() async {
      if (disposed || controller.isClosed) return;
      try {
        final list = await getConversations(currentUserId);
        if (!disposed && !controller.isClosed) {
          controller.add(list);
        }
      } catch (e, st) {
        if (!disposed && !controller.isClosed) {
          controller.addError(e, st);
        }
      }
    }

    controller = StreamController<List<ChatConversation>>(
      onListen: () {
        emit();
        channel = _supabase
            .channel('chat-list-$currentUserId')
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: 'conversations',
              callback: (_) => emit(),
            )
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: 'messages',
              callback: (_) => emit(),
            )
            .subscribe();
      },
      onCancel: () async {
        disposed = true;
        if (channel != null) {
          await _supabase.removeChannel(channel!);
        }
        await controller.close();
      },
    );

    return controller.stream;
  }

  Future<ChatConversation?> getConversationDetail(
    String conversationId,
    String currentUserId,
  ) async {
    try {
      final row = await _supabase
          .from('conversations')
          .select(
            'id, product_id, buyer_id, seller_id, last_message_at, '
            'products(title, price, product_images(download_url, sort_order))',
          )
          .eq('id', conversationId)
          .maybeSingle();
      if (row == null) return null;
      final names = await _loadCounterpartNames([row], currentUserId);
      return _mapConversation(row, currentUserId, names);
    } catch (e, st) {
      AppLogger.error('Error fetching conversation detail', e, st);
      throw const ServerException('Gagal memuat detail percakapan.');
    }
  }

  Future<Map<String, String>> _loadCounterpartNames(
    List<Map<String, dynamic>> conversations,
    String userId,
  ) async {
    final ids = {
      for (final row in conversations)
        row[row['buyer_id'] == userId ? 'seller_id' : 'buyer_id'] as String,
    };
    if (ids.isEmpty) return const {};

    final profiles = await _supabase
        .from('public_profiles')
        .select('id, full_name')
        .inFilter('id', ids.toList());
    return {
      for (final row in profiles)
        if (row['full_name'] case final String name) row['id'] as String: name,
    };
  }

  Stream<List<ChatMessage>> watchMessages(String conversationId) {
    return _supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true)
        .map(
          (rows) => rows
              .map(
                (m) => ChatMessage(
                  id: m['id'] as String,
                  conversationId: m['conversation_id'] as String,
                  senderId: m['sender_id'] as String,
                  body: m['body'] as String,
                  isRead: (m['is_read'] as bool?) ?? false,
                  createdAt:
                      DateTime.tryParse(m['created_at'] as String? ?? '') ??
                      DateTime.now(),
                ),
              )
              .toList(),
        );
  }

  Future<void> markConversationRead(
    String conversationId,
    String currentUserId,
  ) async {
    try {
      await _supabase
          .from('messages')
          .update({'is_read': true})
          .eq('conversation_id', conversationId)
          .neq('sender_id', currentUserId)
          .eq('is_read', false);
    } catch (_) {}
  }

  Future<void> sendMessage({
    required String conversationId,
    required String senderId,
    required String body,
  }) async {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return;
    await _supabase.from('messages').insert({
      'conversation_id': conversationId,
      'sender_id': senderId,
      'body': trimmed,
    });
  }

  AppNotification _mapNotification(Map<String, dynamic> m) => AppNotification(
    id: m['id'] as String,
    type: m['type'] as String,
    title: m['title'] as String,
    body: m['body'] as String,
    referenceType: m['reference_type'] as String?,
    referenceId: m['reference_id'] as String?,
    isRead: (m['is_read'] as bool?) ?? false,
    createdAt:
        DateTime.tryParse(m['created_at'] as String? ?? '') ?? DateTime.now(),
  );

  Future<List<AppNotification>> getNotifications(String userId) async {
    final rows = await _supabase
        .from('notifications')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(50);

    return (rows as List)
        .map((m) => _mapNotification(Map<String, dynamic>.from(m as Map)))
        .toList();
  }

  Stream<List<AppNotification>> watchNotifications(String userId) {
    return _supabase
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(50)
        .map((rows) => rows.map(_mapNotification).toList());
  }

  Future<void> markNotificationRead(String notificationId) async {
    await _supabase
        .from('notifications')
        .update({'is_read': true})
        .eq('id', notificationId);
  }

  Future<void> markAllNotificationsRead(String userId) async {
    await _supabase
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', userId)
        .eq('is_read', false);
  }
}

final chatRepositoryProvider = Provider<ChatAndNotificationRepository>(
  (ref) => ChatAndNotificationRepository(),
);

final conversationsProvider =
    StreamProvider.autoDispose<List<ChatConversation>>((ref) {
      final user = ref.watch(authStateProvider).asData?.value;
      if (user == null) return Stream.value(const []);
      return ref.watch(chatRepositoryProvider).watchConversations(user.uid);
    });

final unreadChatCountProvider = Provider<int>((ref) {
  final convs = ref.watch(conversationsProvider).asData?.value ?? const [];
  return convs.fold<int>(0, (sum, c) => sum + c.unreadCount);
});

final conversationDetailProvider =
    FutureProvider.family<ChatConversation?, String>((
      ref,
      conversationId,
    ) async {
      final user = ref.watch(authStateProvider).asData?.value;
      if (user == null) return null;
      return ref
          .watch(chatRepositoryProvider)
          .getConversationDetail(conversationId, user.uid);
    });

final chatMessagesStreamProvider = StreamProvider.autoDispose
    .family<List<ChatMessage>, String>((ref, conversationId) {
      return ref.watch(chatRepositoryProvider).watchMessages(conversationId);
    });

final notificationsProvider = StreamProvider.autoDispose<List<AppNotification>>(
  (ref) {
    final user = ref.watch(authStateProvider).asData?.value;
    if (user == null) return Stream.value(const []);
    return ref.watch(chatRepositoryProvider).watchNotifications(user.uid);
  },
);

final unreadNotificationsCountProvider = Provider<int>((ref) {
  final list = ref.watch(notificationsProvider).asData?.value ?? const [];
  return list.where((n) => !n.isRead).length;
});
