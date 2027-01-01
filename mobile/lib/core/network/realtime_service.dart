import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import '../constants/api_constants.dart';

class RealtimeEvent {
  final String name;
  final Map<String, dynamic> payload;
  RealtimeEvent(this.name, this.payload);
}

class RealtimeService {
  io.Socket? _socket;
  final StreamController<RealtimeEvent> _eventsController = StreamController<RealtimeEvent>.broadcast();
  final StreamController<bool> _connectionController = StreamController<bool>.broadcast();
  Set<String> _onlineUserIds = {};
  bool _isConnected = false;

  Stream<RealtimeEvent> get events => _eventsController.stream;
  Stream<bool> get connectionStream => _connectionController.stream;
  bool get isConnected => _isConnected;
  Set<String> get onlineUserIds => _onlineUserIds;

  void connect({required String apiBaseUrl, required String token}) {
    disconnect();
    if (token.isEmpty) return;

    final socketUrl = ApiConstants.hostFromApiBase(apiBaseUrl);
    final socket = io.io(
      socketUrl,
      io.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .setAuth({'token': token})
          .enableReconnection()
          .build(),
    );

    socket.onConnect((_) {
      _isConnected = true;
      _connectionController.add(true);
    });

    socket.onDisconnect((_) {
      _isConnected = false;
      _connectionController.add(false);
    });

    socket.on('presence:update', (data) {
      if (data is Map && data['onlineUserIds'] is List) {
        _onlineUserIds = (data['onlineUserIds'] as List).map((e) => e.toString()).toSet();
        _eventsController.add(RealtimeEvent('presence:update', Map<String, dynamic>.from(data)));
      }
    });

    const watchedEvents = [
      'staff:registered',
      'staff:approved',
      'staff:updated',
      'stand:created',
      'stand:updated',
      'vehicle:registered',
      'vehicle:approved',
      'queue:assigned',
      'queue:updated',
      'trip:updated',
      'expense:submitted',
      'expense:updated',
      'booking:updated',
      'revenue:updated',
      'chat:message',
      'activity:new',
      'notification:new',
    ];

    for (final ev in watchedEvents) {
      socket.on(ev, (data) {
        final payload = data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
        _eventsController.add(RealtimeEvent(ev, payload));
      });
    }

    _socket = socket;
  }

  void disconnect() {
    _socket?.dispose();
    _socket = null;
    _isConnected = false;
    _onlineUserIds = {};
    _connectionController.add(false);
  }
}

final realtimeServiceProvider = Provider<RealtimeService>((ref) {
  final svc = RealtimeService();
  ref.onDispose(svc.disconnect);
  return svc;
});
