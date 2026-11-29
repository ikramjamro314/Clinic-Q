import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../../../../core/error/exception_mapper.dart';
import '../../domain/entities/tracking_snapshot.dart';
import '../../domain/entities/queue_preview.dart';
import '../../domain/repositories/tracking_repository.dart';
import '../../domain/repositories/appointment_repository.dart';
import '../local/tracking_local_data_source.dart';
import '../services/tracking_api_service.dart';

class TrackingRepositoryImpl implements TrackingRepository {
  final TrackingApiService _apiService;
  final TrackingLocalDataSource _localDataSource;
  final AppointmentRepository _appointmentRepo;

  TrackingRepositoryImpl(
    this._apiService,
    this._localDataSource,
    this._appointmentRepo,
  );

  @override
  Stream<TrackingSnapshot> getLiveTrackingStream(String tokenId) {
    final controller = StreamController<TrackingSnapshot>();
    IO.Socket? socket;
    Timer? pollingTimer;
    TrackingSnapshot? currentSnapshot;
    bool isPolling = false;

    void stopPolling() {
      pollingTimer?.cancel();
      pollingTimer = null;
    }

    Future<void> pollOnce() async {
      if (controller.isClosed || isPolling) return;
      if (currentSnapshot?.isClosed == true) {
        stopPolling();
        return;
      }
      isPolling = true;
      try {
        final snapshot = await getLiveTracking(tokenId);
        currentSnapshot = snapshot;
        if (!controller.isClosed) {
          controller.add(snapshot);
        }
        if (snapshot.isClosed) {
          stopPolling();
        }
      } catch (e) {
        debugPrint('[TrackingWS] Polling refresh failed: $e');
      } finally {
        isPolling = false;
      }
    }

    void startPollingFallback() {
      if (pollingTimer != null || controller.isClosed) return;
      debugPrint('[TrackingWS] Starting 5s REST polling fallback for $tokenId');
      pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
        if (socket?.connected == true) return;
        pollOnce();
      });
    }

    Future<void> connect() async {
      try {
        // Fetch authoritative latest data from REST API immediately
        try {
          currentSnapshot = await getLiveTracking(tokenId);
          if (!controller.isClosed && currentSnapshot != null) {
            debugPrint('[TrackingWS] Emitting initial REST API snapshot');
            controller.add(currentSnapshot!);
          }
          if (currentSnapshot?.isClosed == true) {
            return;
          }
        } catch (e) {
          debugPrint('[TrackingWS] Initial REST API fetch failed: $e');
          if (!controller.isClosed) {
            controller.addError(e);
          }
        }

        // Start REST polling fallback right away so updates still arrive even
        // when the backend host (e.g. Vercel) does not support WebSockets.
        startPollingFallback();

        var session = Supabase.instance.client.auth.currentSession;
        if (session != null && session.isExpired) {
          try {
            final response = await Supabase.instance.client.auth.refreshSession();
            session = response.session;
          } catch (e) {
            debugPrint('[TrackingWS] Session refresh failed before socket connect: $e');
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

        debugPrint(
          '[TrackingWS] Connecting directly to socket backend: $socketUrl',
        );

        socket = IO.io(
          socketUrl,
          IO.OptionBuilder()
              .setTransports(['websocket'])
              .disableAutoConnect()
              .setAuth({'token': token})
              .setExtraHeaders({'Authorization': 'Bearer $token'})
              .setReconnectionDelay(2000)
              .setReconnectionDelayMax(10000)
              .setReconnectionAttempts(10)
              .build(),
        );

        Future<Null> onDataReceived(data) async {
          debugPrint('[TrackingWS] Received real-time update event: $data');
          try {
            if (data is Map<String, dynamic>) {
              // Extract currentTokenNumber from the WebSocket event payload
              final rawCurrentToken =
                  data['currentTokenNumber'] ??
                  data['currentlyServing'] ??
                  data['currentToken'];

              if (rawCurrentToken != null && currentSnapshot != null) {
                final newCurrentToken =
                    int.tryParse(rawCurrentToken.toString()) ?? 0;

                // Recalculate patient ahead and ETA on the fly
                int newPatientsAhead =
                    currentSnapshot!.yourTokenNumber - newCurrentToken;
                if (newPatientsAhead < 0) newPatientsAhead = 0;
                int newEstWait =
                    newPatientsAhead * 10; // 10 minutes per patient ahead

                currentSnapshot = currentSnapshot!.copyWith(
                  currentTokenNumber: newCurrentToken,
                  patientsAheadCount: newPatientsAhead,
                  estimatedWaitMinutes: newEstWait,
                  currentTokenPatientName:
                      (data['currentTokenPatientName'] as String?) ??
                      (data['current_token_patient_name'] as String?) ??
                      (data['patientName'] as String?) ??
                      currentSnapshot!.currentTokenPatientName,
                  status: (data['status'] as String?) ??
                      (newCurrentToken == currentSnapshot!.yourTokenNumber &&
                              !currentSnapshot!.isClosed
                          ? 'serving'
                          : currentSnapshot!.status),
                  lastSyncedAt: DateTime.now(),
                );

                debugPrint(
                  '[TrackingWS] Reactive Socket Update — currentToken=$newCurrentToken, ahead=$newPatientsAhead, estWait=${newEstWait}min',
                );

                if (!controller.isClosed) {
                  controller.add(currentSnapshot!);
                }
                if (newCurrentToken >= currentSnapshot!.yourTokenNumber ||
                    data['status'] != null) {
                  getLiveTracking(tokenId).then((authoritativeSnapshot) {
                    currentSnapshot = authoritativeSnapshot;
                    if (!controller.isClosed) {
                      controller.add(authoritativeSnapshot);
                    }
                  }).catchError((_) {});
                }
                return;
              }
            }

            // Fallback: Fetch the authoritative latest tracking state from the API
            final snapshot = await getLiveTracking(tokenId);
            currentSnapshot = snapshot;
            if (!controller.isClosed) {
              controller.add(snapshot);
            }
          } catch (e) {
            debugPrint(
              '[TrackingWS] Error updating snapshot on real-time event: $e',
            );
            if (!controller.isClosed) {
              controller.addError(e);
            }
          }
        }

        socket!.onConnect((_) async {
          debugPrint('[TrackingWS] Connected to WebSocket server');
          socket!.emit('join:token', tokenId);
          socket!.emit('join:token', 'token:$tokenId');
          socket!.emit('join:room', 'token:$tokenId');

          // Resolve doctorId in the background so it doesn't block initial connection & emit
          _localDataSource
              .getDoctorIdByTokenId(tokenId)
              .then((cachedDoctorId) async {
                String? docId = cachedDoctorId;
                docId ??= await _apiService.getDoctorIdForToken(tokenId);
                if (docId != null &&
                    docId.isNotEmpty &&
                    socket != null &&
                    socket!.connected) {
                  debugPrint('[TrackingWS] Joining doctor room: $docId');
                  socket!.emit('join:doctor', docId);
                }
              })
              .catchError((e) {
                debugPrint(
                  '[TrackingWS] Background doctorId resolve failed: $e',
                );
              });

          await onDataReceived('initial');
        });

        // Align backend event listeners
        socket!.on('token:created', onDataReceived);
        socket!.on('queue:updated', onDataReceived);
        socket!.on('ETA_UPDATED', onDataReceived);
        socket!.on('token:called', onDataReceived);
        socket!.on('token:completed', onDataReceived);
        socket!.on('queue:closed', onDataReceived);
        socket!.on('queue:paused', onDataReceived);
        socket!.on('queue:resumed', onDataReceived);
        // Fired when receptionist or system cancels / skips a token
        socket!.on('token:cancelled', onDataReceived);
        socket!.on('token:canceled', onDataReceived);
        socket!.on('token:skipped', onDataReceived);
        socket!.on('token:missed', onDataReceived);
        socket!.on('token:updated', onDataReceived);
        socket!.on('token:called', onDataReceived);
        socket!.on('token:completed', onDataReceived);
        socket!.on('token:serving', onDataReceived);
        socket!.on('patient:called', onDataReceived);
        socket!.on('TOKEN_CALLED', onDataReceived);
        socket!.on('TOKEN_UPDATED', onDataReceived);
        socket!.on('TOKEN_COMPLETED', onDataReceived);
        socket!.on('QUEUE_UPDATED', onDataReceived);
        socket!.on('queue:closed', onDataReceived);
        socket!.on('queue:paused', onDataReceived);
        socket!.on('queue:resumed', onDataReceived);

        socket!.onDisconnect((_) {
          debugPrint('[TrackingWS] Disconnected from server');
        });

        socket!.onConnectError((err) {
          debugPrint('[TrackingWS] Connect Error (using REST polling fallback): $err');
        });

        socket!.onError((err) {
          debugPrint('[TrackingWS] Socket Error (using REST polling fallback): $err');
        });

        // Explicitly initiate connection after all listeners and auth are attached
        socket!.connect();
      } catch (e) {
        debugPrint('[TrackingWS] Connection setup failed (using REST polling fallback): $e');
      }
    }

    connect();

    controller.onCancel = () {
      debugPrint(
        '[TrackingWS] Subscription cancelled, cleaning up listeners and closing socket',
      );
      stopPolling();
      socket?.clearListeners();
      socket?.disconnect();
      socket?.dispose();
    };

    return controller.stream;
  }

  @override
  Future<TrackingSnapshot> getLiveTracking(String tokenId) async {
    try {
      final networkSnapshot = await _apiService.getLiveTracking(tokenId);
      debugPrint(
        '[Tracking] LIVE update — currentToken=${networkSnapshot.currentTokenNumber}, yourToken=${networkSnapshot.yourTokenNumber}, aheadOfYou=${networkSnapshot.patientsAheadCount}, eta=${networkSnapshot.estimatedWaitMinutes}min',
      );
      return networkSnapshot;
    } catch (error) {
      final appEx = mapErrorToException(error);
      debugPrint('[Tracking] Network request failed: ${appEx.message}');
      throw appEx;
    }
  }

  @override
  Stream<QueuePreview> getDoctorQueueStream(String doctorId, String clinicId) {
    final controller = StreamController<QueuePreview>();
    IO.Socket? socket;

    Future<void> connect() async {
      try {
        var session = Supabase.instance.client.auth.currentSession;
        if (session != null && session.isExpired) {
          try {
            final response = await Supabase.instance.client.auth.refreshSession();
            session = response.session;
          } catch (e) {
            debugPrint('[TrackingWS] Session refresh failed before socket connect: $e');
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

        debugPrint(
          '[DoctorQueueWS] Connecting directly to socket backend: $socketUrl',
        );

        socket = IO.io(
          socketUrl,
          IO.OptionBuilder()
              .setTransports(['websocket'])
              .disableAutoConnect()
              .setAuth({'token': token})
              .setExtraHeaders({'Authorization': 'Bearer $token'})
              .setReconnectionDelay(2000)
              .setReconnectionDelayMax(10000)
              .setReconnectionAttempts(10)
              .build(),
        );

        socket!.onConnect((_) {
          debugPrint('[DoctorQueueWS] Connected to WebSocket server');
          socket!.emit('join:doctor', doctorId);
          socket!.emit('join:clinic', clinicId);
        });

        Future<void> onDataReceived(data) async {
          debugPrint('[DoctorQueueWS] Received real-time update event: $data');
          try {
            final preview = await _appointmentRepo.getQueuePreview(
              doctorId: doctorId,
              clinicId: clinicId,
            );
            if (!controller.isClosed) {
              controller.add(preview);
            }
          } catch (e) {
            debugPrint('[DoctorQueueWS] Error fetching live queue preview: $e');
          }
        }

        // Trigger initial fetch when connected
        await onDataReceived('initial');

        socket!.on('queue:updated', onDataReceived);
        socket!.on('token:created', onDataReceived);
        socket!.on('ETA_UPDATED', onDataReceived);
        socket!.on('token:called', onDataReceived);
        socket!.on('token:completed', onDataReceived);
        socket!.on('queue:closed', onDataReceived);
        socket!.on('queue:paused', onDataReceived);
        socket!.on('queue:resumed', onDataReceived);

        socket!.onDisconnect((_) {
          debugPrint('[DoctorQueueWS] Disconnected from server');
        });

        socket!.onConnectError((err) {
          debugPrint('[DoctorQueueWS] Connect Error: $err');
        });

        socket!.onError((err) {
          debugPrint('[DoctorQueueWS] Error: $err');
        });

        // Explicitly initiate connection after all listeners and auth are attached
        socket!.connect();
      } catch (e) {
        debugPrint('[DoctorQueueWS] Connection setup failed: $e');
      }
    }

    connect();

    controller.onCancel = () {
      debugPrint(
        '[DoctorQueueWS] Subscription cancelled, cleaning up listeners',
      );
      socket?.clearListeners();
      socket?.disconnect();
      socket?.dispose();
    };

    return controller.stream;
  }
}
