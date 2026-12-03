
  import 'dart:async';

  import 'package:cloud_firestore/cloud_firestore.dart';
  import 'package:flutter/material.dart';
  import 'package:flutter_webrtc/flutter_webrtc.dart';

  import 'call_service.dart';

  class VoiceCallPage extends StatefulWidget {
    final String callId;
    final String remoteUserId;
    final String remoteUserName;
    final String institutionName;
    final bool isCaller;
    final Color color;

    const VoiceCallPage({
      super.key,
      required this.callId,
      required this.remoteUserId,
      required this.remoteUserName,
      required this.institutionName,
      required this.isCaller,
      required this.color,
    });

    @override
    State<VoiceCallPage> createState() => _VoiceCallPageState();
  }

  class _VoiceCallPageState extends State<VoiceCallPage> {
    final CallService _callService = CallService();

    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
        _callSubscription;

    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
        _remoteCandidateSubscription;

    StreamSubscription<RTCIceCandidate>? _localCandidateSubscription;

    final Set<String> _processedCandidates = <String>{};
    final List<RTCIceCandidate> _pendingCandidates = <RTCIceCandidate>[];

    bool _isMuted = false;
    bool _isSpeakerOn = true;
    bool _isConnected = false;
    bool _isEnding = false;
    bool _remoteDescriptionSet = false;
    bool _connectionTimeSaved = false;

    Timer? _timer;
    Duration _duration = Duration.zero;

    @override
    void initState() {
      super.initState();
      _initializeCall();
    }

    // ============================================================
    // INITIALIZE CALL
    // ============================================================

    Future<void> _initializeCall() async {
      try {
        await _callService.setSpeakerEnabled(true);
        await _callService.createPeerConnection();

        _callService.onIceConnectionStateChanged =
            (RTCIceConnectionState state) async {
          debugPrint('Status ICE panggilan: $state');

          if (state ==
                  RTCIceConnectionState.RTCIceConnectionStateConnected ||
              state ==
                  RTCIceConnectionState.RTCIceConnectionStateCompleted) {
            if (!_connectionTimeSaved) {
              _connectionTimeSaved = true;

              try {
                await _callService.markCallConnected(widget.callId);
              } catch (e) {
                debugPrint('Gagal menyimpan waktu koneksi: $e');
              }
            }

            _markConnected();
          } else if (state ==
              RTCIceConnectionState.RTCIceConnectionStateFailed) {
            debugPrint(
              'Koneksi ICE gagal. Periksa jaringan atau TURN server.',
            );
          }
        };

        _listenToLocalCandidates();
        _listenToCall();

        if (widget.isCaller) {
          await _initializeCaller();
        } else {
          await _initializeReceiver();
        }
      } catch (e) {
        debugPrint('Gagal menyiapkan panggilan: $e');

        if (mounted) {
          _showError('Gagal menyiapkan panggilan: $e');
        }
      }
    }

    // ============================================================
    // CALLER
    // ============================================================

    Future<void> _initializeCaller() async {
      await _callService.openMicrophone();

      final offer = await _callService.createOffer();

      final snapshot =
          await _callService.callReference(widget.callId).get();

      final data = snapshot.data();

      if (data == null) {
        throw Exception('Data panggilan tidak ditemukan.');
      }

      await _callService.saveOffer(
        callId: widget.callId,
        callerId: data['callerId']?.toString() ?? '',
        receiverId: data['receiverId']?.toString() ?? '',
        institutionId: data['institutionId']?.toString() ?? '',
        offer: offer,
      );

      await _listenToRemoteCandidates('receiver');
    }

    // ============================================================
    // RECEIVER
    // ============================================================

    Future<void> _initializeReceiver() async {
      await _callService.openMicrophone();
      await _waitForOffer();
      await _listenToRemoteCandidates('caller');
    }

    // ============================================================
    // WAIT FOR OFFER
    // ============================================================

    Future<void> _waitForOffer() async {
      final snapshot =
          await _callService.callReference(widget.callId).get();

      if (!snapshot.exists) {
        throw Exception('Panggilan tidak ditemukan.');
      }

      final data = snapshot.data();

      if (data == null) {
        throw Exception('Data panggilan kosong.');
      }

      final offer = data['offer'];

      if (offer is Map &&
          offer['sdp'] != null &&
          offer['type'] != null) {
        await _processOffer(offer);
        return;
      }

      final completer = Completer<void>();

      late StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>
          subscription;

      subscription = _callService.callStream(widget.callId).listen(
        (snapshot) async {
          final data = snapshot.data();

          if (data == null) return;

          final offer = data['offer'];

          if (offer is Map &&
              offer['sdp'] != null &&
              offer['type'] != null &&
              !completer.isCompleted) {
            try {
              await _processOffer(offer);
              completer.complete();
            } catch (e) {
              if (!completer.isCompleted) {
                completer.completeError(e);
              }
            }
          }
        },
      );

      try {
        await completer.future.timeout(const Duration(seconds: 30));
      } finally {
        await subscription.cancel();
      }
    }

    // ============================================================
    // PROCESS OFFER
    // ============================================================

    Future<void> _processOffer(dynamic offerData) async {
      if (_remoteDescriptionSet) return;

      final offer = RTCSessionDescription(
        offerData['sdp'].toString(),
        offerData['type'].toString(),
      );

      await _callService.setRemoteDescription(offer);
      _remoteDescriptionSet = true;

      await _addPendingCandidates();

      final answer = await _callService.createAnswer();

      await _callService.saveAnswer(
        callId: widget.callId,
        answer: answer,
      );
    }

    // ============================================================
    // LOCAL ICE
    // ============================================================

    void _listenToLocalCandidates() {
      _localCandidateSubscription = _callService.candidateStream.listen(
        (candidate) async {
          try {
            await _callService.saveCandidate(
              callId: widget.callId,
              type: widget.isCaller ? 'caller' : 'receiver',
              candidate: candidate,
            );
          } catch (e) {
            debugPrint('Gagal menyimpan ICE candidate: $e');
          }
        },
      );
    }

    // ============================================================
    // REMOTE ICE
    // ============================================================

    Future<void> _listenToRemoteCandidates(String type) async {
      await _remoteCandidateSubscription?.cancel();

      _remoteCandidateSubscription =
          _callService.candidateReference(widget.callId, type).snapshots().listen(
        (snapshot) async {
          for (final change in snapshot.docChanges) {
            if (change.type != DocumentChangeType.added) continue;

            final candidateId = change.doc.id;

            if (_processedCandidates.contains(candidateId)) continue;

            _processedCandidates.add(candidateId);

            final data = change.doc.data();

            if (data == null) continue;

            await _handleCandidate(data);
          }
        },
      );
    }

    // ============================================================
    // HANDLE CANDIDATE
    // ============================================================

    Future<void> _handleCandidate(Map<String, dynamic> data) async {
      final candidateValue = data['candidate'];

      if (candidateValue == null) return;

      final indexValue = data['sdpMLineIndex'];

      final int? index =
          indexValue is num ? indexValue.toInt() : null;

      final candidate = RTCIceCandidate(
        candidateValue.toString(),
        data['sdpMid']?.toString(),
        index,
      );

      if (!_remoteDescriptionSet) {
        _pendingCandidates.add(candidate);
        return;
      }

      await _callService.addCandidate(candidate);
    }

    // ============================================================
    // PENDING CANDIDATES
    // ============================================================

    Future<void> _addPendingCandidates() async {
      if (!_remoteDescriptionSet) return;

      final candidates =
          List<RTCIceCandidate>.from(_pendingCandidates);

      _pendingCandidates.clear();

      for (final candidate in candidates) {
        await _callService.addCandidate(candidate);
      }
    }

    // ============================================================
    // CALL STREAM
    // ============================================================

    void _listenToCall() {
      _callSubscription = _callService.callStream(widget.callId).listen(
        (snapshot) async {
          if (!snapshot.exists) return;

          final data = snapshot.data();

          if (data == null) return;

          final status = data['status']?.toString() ?? '';

          // CALLER RECEIVE ANSWER
          if (widget.isCaller) {
            final answer = data['answer'];

            if (answer is Map &&
                answer['sdp'] != null &&
                answer['type'] != null &&
                !_remoteDescriptionSet) {
              try {
                final remoteDescription = RTCSessionDescription(
                  answer['sdp'].toString(),
                  answer['type'].toString(),
                );

                await _callService.setRemoteDescription(remoteDescription);
                _remoteDescriptionSet = true;

                await _addPendingCandidates();
              } catch (e) {
                debugPrint('Gagal menerima answer: $e');

                if (mounted) {
                  _showError('Gagal menghubungkan panggilan.');
                }
              }
            }
          }

          if (status == 'rejected') {
            if (mounted && !_isEnding) {
              _showError('Panggilan ditolak.');

              await Future<void>.delayed(
                const Duration(milliseconds: 700),
              );

              if (mounted) Navigator.pop(context);
            }

            return;
          }

          if (status == 'ended') {
            if (mounted && !_isEnding) {
              Navigator.pop(context);
            }

            return;
          }

          if (status == 'connected') {
            _markConnected();
          }
        },
      );
    }

    // ============================================================
    // CONNECTED
    // ============================================================

    void _markConnected() {
      if (_isConnected || !mounted) return;

      setState(() {
        _isConnected = true;
      });

      _startTimer();
    }

    // ============================================================
    // TIMER
    // ============================================================

    void _startTimer() {
      if (_timer != null) return;

      _timer = Timer.periodic(
        const Duration(seconds: 1),
        (_) {
          if (!mounted) return;

          setState(() {
            _duration += const Duration(seconds: 1);
          });
        },
      );
    }

    String _formatDuration() {
      final hours = _duration.inHours;
      final minutes = _duration.inMinutes.remainder(60);
      final seconds = _duration.inSeconds.remainder(60);

      if (hours > 0) {
        return '${hours.toString().padLeft(2, '0')}:'
            '${minutes.toString().padLeft(2, '0')}:'
            '${seconds.toString().padLeft(2, '0')}';
      }

      return '${minutes.toString().padLeft(2, '0')}:'
          '${seconds.toString().padLeft(2, '0')}';
    }

    // ============================================================
    // MUTE
    // ============================================================

    Future<void> _toggleMute() async {
      if (_isEnding) return;

      final newValue = !_isMuted;

      try {
        await _callService.setMicrophoneEnabled(!newValue);

        if (!mounted) return;

        setState(() {
          _isMuted = newValue;
        });
      } catch (_) {
        if (mounted) {
          _showError('Tidak dapat mengubah mikrofon.');
        }
      }
    }

    // ============================================================
    // SPEAKER
    // ============================================================

    Future<void> _toggleSpeaker() async {
      if (_isEnding) return;

      final newValue = !_isSpeakerOn;

      try {
        await _callService.setSpeakerEnabled(newValue);

        if (!mounted) return;

        setState(() {
          _isSpeakerOn = newValue;
        });
      } catch (_) {
        if (mounted) {
          _showError('Tidak dapat mengubah speaker.');
        }
      }
    }

    // ============================================================
    // END CALL
    // ============================================================

    Future<void> _endCall() async {
      if (_isEnding) return;

      if (mounted) {
        setState(() {
          _isEnding = true;
        });
      }

      try {
        await _callService.finishCall(
          callId: widget.callId,
          finalStatus: 'ended',
        );
      } catch (e) {
        debugPrint('Gagal menyimpan status akhir panggilan: $e');
      }

      await _callService.closePeerConnection();

      if (mounted) {
        Navigator.pop(context);
      }
    }

    // ============================================================
    // ERROR
    // ============================================================

    void _showError(String message) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }

    // ============================================================
    // AVATAR
    // ============================================================

    Widget _buildAvatar() {
      return Container(
        width: 122,
        height: 122,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.13),
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.25),
            width: 2,
          ),
        ),
        child: const Icon(
          Icons.account_balance_rounded,
          size: 58,
          color: Colors.white,
        ),
      );
    }

    // ============================================================
    // CONTROL BUTTON
    // ============================================================

    Widget _controlButton({
      required IconData icon,
      required String label,
      required VoidCallback onTap,
      bool active = false,
    }) {
      return Column(
        children: [
          Material(
            color: active
                ? Colors.white
                : Colors.white.withValues(alpha: 0.13),
            shape: const CircleBorder(),
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: 60,
                height: 60,
                child: Icon(
                  icon,
                  color: active ? widget.color : Colors.white,
                  size: 25,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
        ],
      );
    }

    // ============================================================
    // BUILD
    // ============================================================

    @override
    Widget build(BuildContext context) {
      return PopScope(
        canPop: false,
        child: Scaffold(
          backgroundColor: widget.color,
          body: SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: _isEnding ? null : _endCall,
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              widget.institutionName,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Panggilan suara',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.65),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
                const Spacer(),
                _buildAvatar(),
                const SizedBox(height: 24),
                Text(
                  widget.remoteUserName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _isConnected
                      ? _formatDuration()
                      : widget.isCaller
                          ? 'Memanggil...'
                          : 'Menghubungkan...',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 14),
                if (!_isConnected)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 13,
                          height: 13,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          widget.isCaller
                              ? 'Menunggu petugas...'
                              : 'Menghubungkan panggilan...',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _controlButton(
                      icon: _isMuted
                          ? Icons.mic_off_rounded
                          : Icons.mic_rounded,
                      label: _isMuted ? 'Bunyikan' : 'Mute',
                      onTap: _toggleMute,
                      active: _isMuted,
                    ),
                    const SizedBox(width: 35),
                    _controlButton(
                      icon: _isSpeakerOn
                          ? Icons.volume_up_rounded
                          : Icons.phone_in_talk_rounded,
                      label: 'Speaker',
                      onTap: _toggleSpeaker,
                      active: _isSpeakerOn,
                    ),
                  ],
                ),
                const SizedBox(height: 38),
                GestureDetector(
                  onTap: _isEnding ? null : _endCall,
                  child: Container(
                    width: 70,
                    height: 70,
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: _isEnding
                        ? const Padding(
                            padding: EdgeInsets.all(22),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.call_end_rounded,
                            color: Colors.white,
                            size: 32,
                          ),
                  ),
                ),
                const SizedBox(height: 13),
                const Text(
                  'Akhiri panggilan',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 28),
              ],
            ),
          ),
        ),
      );
    }

    // ============================================================
    // DISPOSE
    // ============================================================

    @override
    void dispose() {
      _timer?.cancel();
      _callSubscription?.cancel();
      _remoteCandidateSubscription?.cancel();
      _localCandidateSubscription?.cancel();
      _callService.dispose();
      super.dispose();
    }
  }
