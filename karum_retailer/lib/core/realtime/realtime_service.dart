import 'dart:async';

import 'package:signalr_netcore/signalr_client.dart';

import '../config/runtime_config.dart';
import '../network/api_client.dart';

class RealtimeEvent {
  final String type;
  final Map<String, dynamic> payload;
  const RealtimeEvent({required this.type, required this.payload});
}

class RealtimeService {
  HubConnection? _conn;
  final _events = StreamController<RealtimeEvent>.broadcast();
  bool _started = false;

  Stream<RealtimeEvent> get events => _events.stream;

  String get _hubUrl {
    final api = RuntimeConfig.apiBaseUrl;
    final root = api.endsWith('/api') ? api.substring(0, api.length - 4) : api;
    return '$root/hubs/realtime';
  }

  Future<void> start() async {
    if (_started) return;
    _started = true;

    final token = await readToken();
    if (token == null || token.isEmpty) {
      _started = false;
      return;
    }

    final conn = HubConnectionBuilder()
        .withUrl(
          _hubUrl,
          options: HttpConnectionOptions(accessTokenFactory: () async => token),
        )
        .withAutomaticReconnect()
        .build();

    void onEvent(String type, List<Object?>? args) {
      final raw = (args != null && args.isNotEmpty) ? args.first : null;
      final payload = raw is Map<String, dynamic>
          ? raw
          : (raw is Map
                ? raw.map((k, v) => MapEntry(k.toString(), v))
                : <String, dynamic>{});
      _events.add(RealtimeEvent(type: type, payload: payload));
    }

    conn.on('ticket.created', (args) => onEvent('ticket.created', args));
    conn.on('ticket.updated', (args) => onEvent('ticket.updated', args));
    conn.on(
      'ticket.message.created',
      (args) => onEvent('ticket.message.created', args),
    );
    conn.on(
      'notification.created',
      (args) => onEvent('notification.created', args),
    );
    conn.on('order.updated', (args) => onEvent('order.updated', args));

    conn.onclose(({error}) {
      _started = false;
      _conn = null;
    });

    _conn = conn;
    await conn.start();
  }

  Future<void> joinTicket(String ticketId) async {
    if (_conn == null || _conn!.state != HubConnectionState.Connected) return;
    await _conn!.invoke('JoinTicket', args: [ticketId]);
  }

  Future<void> leaveTicket(String ticketId) async {
    if (_conn == null || _conn!.state != HubConnectionState.Connected) return;
    await _conn!.invoke('LeaveTicket', args: [ticketId]);
  }

  Future<void> stop() async {
    await _conn?.stop();
    _conn = null;
    _started = false;
  }
}
