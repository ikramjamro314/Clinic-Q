import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:socket_io_client/socket_io_client.dart' as io_client;
import 'package:supabase_flutter/supabase_flutter.dart';

class PaymentNotification {
  final String type; // 'booking_confirmed' | 'manual_refund_notified'
  final String? message;
  final Map<String, dynamic> rawData;

  const PaymentNotification({
    required this.type,
    this.message,
    required this.rawData,
  });

  bool get isBookingConfirmed => type == 'booking_confirmed';
  bool get isManualRefundNotified => type == 'manual_refund_notified';
}

class PaymentSocketService {
  io_client.Socket? _socket;
  final StreamController<PaymentNotification> _notificationController =
      StreamController<PaymentNotification>.broadcast();

  Stream<PaymentNotification> get notifications => _notificationController.stream;

  Future<void> connect() async {
    if (_socket != null && _socket!.connected) return;

    try {
      var session = Supabase.instance.client.auth.currentSession;
      if (session != null && session.isExpired) {
        try {
          final res = await Supabase.instance.client.auth.refreshSession();
          session = res.session;
        } catch (e) {
          debugPrint('[PaymentSocket] Session refresh failed: $e');
        }
      }
      final token = session?.accessToken;

      const String directSocketUrl = 'https://smart-q-drqx-seven.vercel.app';
      final rawSocketUrl = dotenv.env['SOCKET_URL']?.trim();
      final String socketUrl = (rawSocketUrl != null &&
              rawSocketUrl.isNotEmpty &&
              !rawSocketUrl.contains('smart-q-dun'))
          ? rawSocketUrl.replaceAll(':0', '').replaceAll(RegExp(r'/+$'), '')
          : directSocketUrl;

      debugPrint('[PaymentSocket] Connecting to socket backend: $socketUrl');

      _socket = io_client.io(
        socketUrl,
        io_client.OptionBuilder()
            .setTransports(['websocket'])
            .disableAutoConnect()
            .setAuth({'token': token})
            .setExtraHeaders({'Authorization': 'Bearer $token'})
            .setReconnectionDelay(2000)
            .setReconnectionDelayMax(10000)
            .setReconnectionAttempts(10)
            .build(),
      );

      _socket?.onConnect((_) {
        debugPrint('[PaymentSocket] Connected to backend patient room.');
      });

      _socket?.on('notification', (data) {
        debugPrint('[PaymentSocket] Received notification event: $data');
        if (data is Map<String, dynamic>) {
          final type = data['type'] as String? ?? '';
          final message = data['message'] as String? ?? data['title'] as String?;
          if (!_notificationController.isClosed) {
            _notificationController.add(
              PaymentNotification(
                type: type,
                message: message,
                rawData: data,
              ),
            );
          }
        }
      });

      _socket?.onDisconnect((_) {
        debugPrint('[PaymentSocket] Disconnected from backend.');
      });

      _socket?.onError((err) {
        debugPrint('[PaymentSocket] Socket error: $err');
      });

      _socket?.connect();
    } catch (e) {
      debugPrint('[PaymentSocket] Failed to connect: $e');
    }
  }

  void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
  }

  void dispose() {
    disconnect();
    _notificationController.close();
  }
}
