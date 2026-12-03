import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'call_service.dart';
import 'voice_call_page.dart';

class IncomingCallListener extends StatefulWidget {
  final Widget child;
  final Color color;

  const IncomingCallListener({
    super.key,
    required this.child,
    this.color = const Color(0xFF2563EB),
  });

  @override
  State<IncomingCallListener> createState() =>
      _IncomingCallListenerState();
}

class _IncomingCallListenerState
    extends State<IncomingCallListener> {
  final CallService _service = CallService();

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
      _subscription;

  final Set<String> _handledCallIds = <String>{};

  bool _dialogOpen = false;
  bool _openingCall = false;

  @override
  void initState() {
    super.initState();
    _listenForCalls();
  }

  void _listenForCalls() {
    final String? uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) return;

    _subscription = _service.incomingCallsStream(uid).listen(
      (snapshot) {
        for (final doc in snapshot.docs) {
          final data = doc.data();
          final String status =
              (data['status'] ?? '').toString();

          if (status != 'ringing') continue;
          if (_handledCallIds.contains(doc.id)) continue;
          if (_dialogOpen || _openingCall) continue;

          _handledCallIds.add(doc.id);

          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _showIncomingCall(doc.id, data);
            }
          });

          break;
        }
      },
      onError: (Object error) {
        debugPrint('Stream panggilan masuk error: $error');
      },
    );
  }

  Future<void> _showIncomingCall(
    String callId,
    Map<String, dynamic> data,
  ) async {
    if (!mounted || _dialogOpen || _openingCall) return;

    _dialogOpen = true;

    final String callerName =
        (data['callerName'] ?? 'Warga').toString();

    final String institutionName =
        (data['institutionName'] ?? 'Layanan RuangWarga')
            .toString();

    final bool? accepted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          contentPadding: const EdgeInsets.fromLTRB(
            24,
            24,
            24,
            18,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: widget.color.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.call_rounded,
                  size: 36,
                  color: widget.color,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Panggilan Masuk',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                callerName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                institutionName,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(dialogContext, false);
                      },
                      icon: const Icon(Icons.call_end_rounded),
                      label: const Text('Tolak'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        minimumSize: const Size(0, 48),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(dialogContext, true);
                      },
                      icon: const Icon(Icons.call_rounded),
                      label: const Text('Terima'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 48),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );

    _dialogOpen = false;

    if (!mounted) return;

    if (accepted == true) {
      await _acceptCall(callId, data);
    } else if (accepted == false) {
      try {
        await _service.rejectCall(callId);
      } catch (e) {
        debugPrint('Gagal menolak panggilan: $e');
      }
    }
  }

  Future<void> _acceptCall(
    String callId,
    Map<String, dynamic> data,
  ) async {
    if (_openingCall) return;

    _openingCall = true;

    try {
      final DocumentSnapshot<Map<String, dynamic>> latest =
          await _service.callReference(callId).get();

      if (!latest.exists) {
        throw Exception('Panggilan sudah tidak tersedia.');
      }

      final Map<String, dynamic> latestData =
          latest.data() ?? <String, dynamic>{};

      if ((latestData['status'] ?? '').toString() != 'ringing') {
        return;
      }

      await _service.acceptCall(callId);

      if (!mounted) return;

      final String callerId =
          (latestData['callerId'] ?? '').toString();

      final String callerName =
          (latestData['callerName'] ?? 'Warga').toString();

      final String institutionName =
          (latestData['institutionName'] ?? 'RuangWarga')
              .toString();

      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => VoiceCallPage(
            callId: callId,
            remoteUserId: callerId,
            remoteUserName: callerName,
            institutionName: institutionName,
            isCaller: false,
            color: widget.color,
          ),
        ),
      );
    } catch (e, stackTrace) {
      debugPrint('Gagal menerima panggilan: $e');
      debugPrint('$stackTrace');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Tidak dapat menerima panggilan: $e'),
          ),
        );
      }
    } finally {
      _openingCall = false;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _service.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}