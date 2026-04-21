import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:permission_handler/permission_handler.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../design/client/client_design.dart';

class LiveStreamScreen extends StatefulWidget {
  final String channelName;
  final bool isBroadcaster;
  final String merchantName;

  const LiveStreamScreen({
    super.key,
    required this.channelName,
    required this.isBroadcaster,
    this.merchantName = "Boutique En Direct",
  });

  @override
  State<LiveStreamScreen> createState() => _LiveStreamScreenState();
}

class _LiveStreamScreenState extends State<LiveStreamScreen> {
  late RtcEngine _engine;
  bool _localUserJoined = false;
  int? _remoteUid;
  bool _isMuted = false;
  bool _isVideoOff = false;

  final TextEditingController _commentController = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];

  @override
  void initState() {
    super.initState();
    initAgora();
  }

  Future<void> initAgora() async {
    try {
      // 1. Request permissions (Mobile only)
      if (!kIsWeb) {
        await [Permission.camera, Permission.microphone].request();
      }

      // 2. Create and Initialize Engine
      _engine = createAgoraRtcEngine();
      await _engine.initialize(const RtcEngineContext(
        appId: "2f6dd7fc3103410ab9bc91a488b30256",
      ));

      _engine.registerEventHandler(RtcEngineEventHandler(
        onJoinChannelSuccess: (RtcConnection connection, int elapsed) {
          if (!mounted) return;
          setState(() => _localUserJoined = true);
          
          if (widget.isBroadcaster) {
            FirebaseFirestore.instance.collection('live_chats').doc(widget.channelName).set({
              'merchantName': widget.merchantName,
              'status': 'active',
              'startedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
          }
        },
        onUserJoined: (RtcConnection connection, int remoteUid, int elapsed) {
          if (!mounted) return;
          setState(() => _remoteUid = remoteUid);
        },
        onUserOffline: (RtcConnection connection, int remoteUid, UserOfflineReasonType reason) {
          if (!mounted) return;
          setState(() => _remoteUid = null);
          if (!widget.isBroadcaster) {
            _showEndedDialog();
          }
        },
        onError: (ErrorCodeType err, String msg) {
          debugPrint("Agora Error: $err - $msg");
        },
      ));

      await _engine.enableVideo();
      if (widget.isBroadcaster) {
        await _engine.startPreview();
      }

      await _engine.joinChannel(
        token: "",
        channelId: widget.channelName,
        uid: 0,
        options: ChannelMediaOptions(
          clientRoleType: widget.isBroadcaster
              ? ClientRoleType.clientRoleBroadcaster
              : ClientRoleType.clientRoleAudience,
        ),
      );
    } catch (e) {
      debugPrint("Agora Init Catch: $e");
    }
  }

  void _sendMessage() async {
    if (_commentController.text.trim().isEmpty) return;
    
    final user = FirebaseAuth.instance.currentUser;
    final userName = user?.displayName ?? "Anonyme";
    final text = _commentController.text.trim();
    
    _commentController.clear();

    await FirebaseFirestore.instance
        .collection('live_chats')
        .doc(widget.channelName)
        .collection('messages')
        .add({
      'senderName': userName,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
      'isBroadcaster': widget.isBroadcaster,
    });
  }

  void _showEndedDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text("Live terminé"),
        content: const Text("Merci d'avoir regardé ce direct !"),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text("Retour"),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _commentController.dispose();
    if (_localUserJoined || widget.isBroadcaster) {
      try {
        if (widget.isBroadcaster) {
          FirebaseFirestore.instance.collection('live_chats').doc(widget.channelName).update({
            'status': 'ended',
          });
        }
        _engine.leaveChannel();
        _engine.release();
      } catch (e) {
        debugPrint("Dispose Error: $e");
      }
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          /// 📺 VIDEO VIEW
          _renderVideo(),

          /// 🌫️ GRADIENT OVERLAY
          _buildGradientOverlay(),

          /// 👤 HEADER
          _buildHeader(),

          /// 💬 CHAT & ACTIONS
          _buildBottomSection(),
        ],
      ),
    );
  }

  Widget _renderVideo() {
    if (widget.isBroadcaster) {
      return _localUserJoined
          ? AgoraVideoView(
              controller: VideoViewController(
                rtcEngine: _engine,
                canvas: const VideoCanvas(uid: 0),
              ),
            )
          : const Center(child: CircularProgressIndicator(color: Colors.white));
    } else {
      return _remoteUid != null
          ? AgoraVideoView(
              controller: VideoViewController.remote(
                rtcEngine: _engine,
                canvas: VideoCanvas(uid: _remoteUid!),
                connection: RtcConnection(channelId: widget.channelName),
              ),
            )
          : Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.wifi_off_rounded, color: Colors.white54, size: 64),
                  const SizedBox(height: 16),
                  Text(
                    "En attente du commerçant...",
                    style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 16),
                  ),
                ],
              ),
            );
    }
  }

  Widget _buildGradientOverlay() {
    return Positioned.fill(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withOpacity(0.5),
              Colors.transparent,
              Colors.transparent,
              Colors.black.withOpacity(0.6),
            ],
            stops: const [0.0, 0.2, 0.7, 1.0],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            /// Merchant Info
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: Colors.white24),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 14,
                    backgroundColor: ClientDesign.primary,
                    child: Icon(Icons.store, size: 16, color: Colors.white),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.merchantName,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                      Row(
                        children: [
                          const Icon(Icons.remove_red_eye, color: Colors.white70, size: 10),
                          const SizedBox(width: 4),
                          Text(
                            "LIVE",
                            style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 10),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Spacer(),
            
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                "EN DIRECT",
                style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900),
              ),
            ),
            const SizedBox(width: 12),
            
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomSection() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /// 💬 REAL-TIME CHAT LIST
              SizedBox(
                height: 200,
                width: MediaQuery.of(context).size.width * 0.7,
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('live_chats')
                      .doc(widget.channelName)
                      .collection('messages')
                      .orderBy('createdAt', descending: true)
                      .limit(20)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const SizedBox();
                    
                    final docs = snapshot.data!.docs;
                    return ListView.builder(
                      reverse: true,
                      itemCount: docs.length,
                      itemBuilder: (context, i) {
                        final msg = docs[i].data() as Map<String, dynamic>;
                        final bool isMerchant = msg['isBroadcaster'] ?? false;
                        
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                msg['senderName'] ?? "Anonyme",
                                style: TextStyle(
                                  color: isMerchant ? Colors.orangeAccent : Colors.white70,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.black38,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  msg['text'] ?? "",
                                  style: const TextStyle(color: Colors.white, fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              
              /// Action Row
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 50,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(25),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: TextField(
                        controller: _commentController,
                        style: const TextStyle(color: Colors.white),
                        onSubmitted: (_) => _sendMessage(),
                        decoration: const InputDecoration(
                          hintText: "Dites quelque chose...",
                          hintStyle: TextStyle(color: Colors.white54, fontSize: 14),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  
                  if (widget.isBroadcaster) ...[
                    _circleIcon(Icons.mic, () {
                      setState(() => _isMuted = !_isMuted);
                      _engine.muteLocalAudioStream(_isMuted);
                    }, _isMuted),
                    const SizedBox(width: 12),
                    _circleIcon(Icons.switch_camera, () {
                      _engine.switchCamera();
                    }),
                  ] else ...[
                    _circleIcon(Icons.send_rounded, _sendMessage, false, Colors.white),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _circleIcon(IconData icon, VoidCallback onTap, [bool active = false, Color? color]) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.black26,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white24),
        ),
        child: Icon(icon, color: active ? Colors.black : (color ?? Colors.white), size: 24),
      ),
    );
  }
}
