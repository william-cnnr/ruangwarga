
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

class CallService {
  CallService();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  RTCPeerConnection? _peerConnection;
  MediaStream? _localStream;

  void Function(RTCIceConnectionState state)?
      onIceConnectionStateChanged;

  final StreamController<MediaStream> _remoteStreamController =
      StreamController<MediaStream>.broadcast();

  final StreamController<RTCIceCandidate> _candidateController =
      StreamController<RTCIceCandidate>.broadcast();

  Stream<MediaStream> get remoteStream => _remoteStreamController.stream;
  Stream<RTCIceCandidate> get candidateStream => _candidateController.stream;
  MediaStream? get localStream => _localStream;

  static const Map<String, dynamic> _configuration = {
    'iceServers': [
      {
        'urls': [
          'stun:stun.l.google.com:19302',
          'stun:stun1.l.google.com:19302',
        ],
      },
    ],
  };

  DocumentReference<Map<String, dynamic>> callReference(String callId) {
    return _firestore.collection('calls').doc(callId);
  }

  CollectionReference<Map<String, dynamic>> candidateReference(
    String callId,
    String type,
  ) {
    return callReference(callId).collection('${type}_candidates');
  }

  // ============================================================
  // CREATE CALL
  // ============================================================

  Future<String> createOutgoingCall({
    required String callerId,
    required String receiverId,
    required String institutionId,
    required String institutionName,
    required String callerName,
    required String receiverName,
    String? conversationId,
  }) async {
    final ref = _firestore.collection('calls').doc();

    await ref.set({
      'callId': ref.id,
      'callerId': callerId,
      'callerName': callerName,
      'receiverId': receiverId,
      'receiverName': receiverName,
      'institutionId': institutionId,
      'institutionName': institutionName,
      'conversationId': conversationId,
      'type': 'voice',
      'status': 'ringing',
      'offer': null,
      'answer': null,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'connectedAt': null,
      'endedAt': null,
      'durationSeconds': 0,
    });

    return ref.id;
  }

  // ============================================================
  // ACCEPT / REJECT
  // ============================================================

  Future<void> acceptCall(String callId) async {
    await callReference(callId).update({
      'status': 'accepted',
      'acceptedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> rejectCall(String callId) async {
    await finishCall(
      callId: callId,
      finalStatus: 'rejected',
    );
  }

  // ============================================================
  // CONNECTED TIME
  // ============================================================

  Future<void> markCallConnected(String callId) async {
    final ref = callReference(callId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);

      if (!snapshot.exists) return;

      final data = snapshot.data() ?? {};

      if (data['connectedAt'] != null ||
          data['endedAt'] != null) {
        return;
      }

      transaction.update(ref, {
        'status': 'connected',
        'connectedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // ============================================================
  // FINISH CALL
  // ============================================================

  Future<void> finishCall({
    required String callId,
    required String finalStatus,
  }) async {
    final ref = callReference(callId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);

      if (!snapshot.exists) return;

      final data = snapshot.data() ?? {};

      if (data['endedAt'] != null) return;

      final connectedAt = data['connectedAt'];
      int durationSeconds = 0;

      if (connectedAt is Timestamp) {
        durationSeconds = DateTime.now()
            .difference(connectedAt.toDate())
            .inSeconds;

        if (durationSeconds < 0) {
          durationSeconds = 0;
        }
      }

      transaction.update(ref, {
        'status': finalStatus,
        'endedAt': FieldValue.serverTimestamp(),
        'durationSeconds': durationSeconds,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // ============================================================
  // OFFER / ANSWER
  // ============================================================

  Future<void> saveOffer({
    required String callId,
    required String callerId,
    required String receiverId,
    required String institutionId,
    required RTCSessionDescription offer,
  }) async {
    await callReference(callId).update({
      'callerId': callerId,
      'receiverId': receiverId,
      'institutionId': institutionId,
      'type': 'voice',
      'offer': {
        'type': offer.type,
        'sdp': offer.sdp,
      },
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> saveAnswer({
    required String callId,
    required RTCSessionDescription answer,
  }) async {
    await callReference(callId).update({
      'answer': {
        'type': answer.type,
        'sdp': answer.sdp,
      },
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateCallStatus({
    required String callId,
    required String status,
  }) async {
    try {
      await callReference(callId).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  // ============================================================
  // STREAMS
  // ============================================================

  Stream<DocumentSnapshot<Map<String, dynamic>>> callStream(
    String callId,
  ) {
    return callReference(callId).snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> incomingCallsStream(
    String userId,
  ) {
    return _firestore
        .collection('calls')
        .where('receiverId', isEqualTo: userId)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> institutionCallsStream(
    String institutionId,
  ) {
    return _firestore
        .collection('calls')
        .where('institutionId', isEqualTo: institutionId)
        .snapshots();
  }

  // ============================================================
  // WEBRTC
  // ============================================================

  Future<void> createPeerConnection() async {
    await closePeerConnection();

    _peerConnection = await createWebRtcPeerConnection(_configuration);

    _peerConnection!.onIceConnectionState =
        (RTCIceConnectionState state) {
      onIceConnectionStateChanged?.call(state);
    };

    _peerConnection!.onIceCandidate = (RTCIceCandidate candidate) {
      if (!_candidateController.isClosed) {
        _candidateController.add(candidate);
      }
    };

    _peerConnection!.onTrack = (RTCTrackEvent event) {
      if (event.track.kind == 'audio') {
        event.track.enabled = true;
      }

      if (event.streams.isNotEmpty &&
          !_remoteStreamController.isClosed) {
        final stream = event.streams.first;

        for (final track in stream.getAudioTracks()) {
          track.enabled = true;
        }

        _remoteStreamController.add(stream);
      }
    };
  }

  Future<void> openMicrophone() async {
    final peer = _peerConnection;

    if (peer == null) {
      throw Exception('Peer connection belum dibuat.');
    }

    await _localStream?.dispose();
    _localStream = null;

    final stream = await navigator.mediaDevices.getUserMedia({
      'audio': {
        'echoCancellation': true,
        'noiseSuppression': true,
        'autoGainControl': true,
      },
      'video': false,
    });

    _localStream = stream;

    final tracks = stream.getAudioTracks();

    if (tracks.isEmpty) {
      throw Exception('Mikrofon tidak menghasilkan audio track.');
    }

    for (final track in tracks) {
      track.enabled = true;
      await peer.addTrack(track, stream);
    }

    await Helper.setSpeakerphoneOn(true);
  }

  Future<RTCSessionDescription> createOffer() async {
    final peer = _peerConnection;

    if (peer == null) {
      throw Exception('Peer connection belum dibuat.');
    }

    final offer = await peer.createOffer({
      'offerToReceiveAudio': true,
      'offerToReceiveVideo': false,
    });

    await peer.setLocalDescription(offer);
    return offer;
  }

  Future<RTCSessionDescription> createAnswer() async {
    final peer = _peerConnection;

    if (peer == null) {
      throw Exception('Peer connection belum dibuat.');
    }

    final answer = await peer.createAnswer({
      'offerToReceiveAudio': true,
      'offerToReceiveVideo': false,
    });

    await peer.setLocalDescription(answer);
    return answer;
  }

  Future<void> setRemoteDescription(
    RTCSessionDescription description,
  ) async {
    final peer = _peerConnection;

    if (peer == null) {
      throw Exception('Peer connection belum dibuat.');
    }

    await peer.setRemoteDescription(description);
  }

  Future<void> addCandidate(RTCIceCandidate candidate) async {
    final peer = _peerConnection;
    if (peer == null) return;

    try {
      await peer.addCandidate(candidate);
    } catch (_) {}
  }

  Future<void> saveCandidate({
    required String callId,
    required String type,
    required RTCIceCandidate candidate,
  }) async {
    final value = candidate.candidate;

    if (value == null || value.isEmpty) return;

    await candidateReference(callId, type).add({
      'candidate': value,
      'sdpMid': candidate.sdpMid,
      'sdpMLineIndex': candidate.sdpMLineIndex,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setMicrophoneEnabled(bool enabled) async {
    for (final track
        in _localStream?.getAudioTracks() ?? <MediaStreamTrack>[]) {
      track.enabled = enabled;
    }
  }

  Future<void> setSpeakerEnabled(bool enabled) async {
    await Helper.setSpeakerphoneOn(enabled);
  }

  // ============================================================
  // CLOSE / DISPOSE
  // ============================================================

  Future<void> closePeerConnection() async {
    try {
      for (final track
          in _localStream?.getTracks() ?? <MediaStreamTrack>[]) {
        try {
          track.stop();
        } catch (_) {}
      }
    } catch (_) {}

    try {
      await _localStream?.dispose();
    } catch (_) {}

    _localStream = null;

    try {
      await _peerConnection?.close();
    } catch (_) {}

    _peerConnection = null;
  }

  Future<void> deleteCall(String callId) async {
    try {
      await callReference(callId).delete();
    } catch (_) {}
  }

  Future<void> dispose() async {
    await closePeerConnection();

    if (!_remoteStreamController.isClosed) {
      await _remoteStreamController.close();
    }

    if (!_candidateController.isClosed) {
      await _candidateController.close();
    }
  }
}

Future<RTCPeerConnection> createWebRtcPeerConnection(
  Map<String, dynamic> configuration,
) {
  return createPeerConnection(configuration);
}
