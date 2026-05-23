import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/realtime/realtime_service.dart';
import 'api_providers.dart';

final realtimeServiceProvider = Provider<RealtimeService>((ref) {
  final svc = RealtimeService();
  ref.onDispose(() => svc.stop());
  return svc;
});

final realtimeBootstrapProvider = Provider<void>((ref) {
  final service = ref.watch(realtimeServiceProvider);

  Future<void>(() async {
    try {
      await service.start();
    } catch (_) {
      // Keep app functional even if realtime is unavailable.
    }
  });

  final sub = service.events.listen((evt) {
    switch (evt.type) {
      case 'ticket.created':
      case 'ticket.updated':
      case 'ticket.message.created':
        ref.invalidate(supportTicketsProvider);
        break;
      case 'notification.created':
        ref.invalidate(notificationCountProvider);
        ref.invalidate(notificationsProvider);
        break;
      case 'order.updated':
        ref.invalidate(ordersProvider);
        ref.invalidate(activeOrdersProvider);
        break;
    }
  });

  ref.onDispose(sub.cancel);
});

final ticketRealtimeAttachProvider = Provider.family<void, String>((ref, ticketId) {
  final service = ref.watch(realtimeServiceProvider);

  Future<void>(() async {
    try {
      await service.joinTicket(ticketId);
    } catch (_) {}
  });

  final sub = service.events.listen((evt) {
    if (evt.type == 'ticket.message.created' || evt.type == 'ticket.updated') {
      final id = evt.payload['ticketId']?.toString();
      if (id == ticketId) {
        ref.invalidate(supportTicketMessagesProvider(ticketId));
        ref.invalidate(supportTicketsProvider);
      }
    }
  });

  ref.onDispose(() {
    sub.cancel();
    Future<void>(() async {
      try {
        await service.leaveTicket(ticketId);
      } catch (_) {}
    });
  });
});
