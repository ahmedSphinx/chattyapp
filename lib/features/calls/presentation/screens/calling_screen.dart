/*   String appId = "80844b30e4894e2f9ff6d3608ae2a92f"; // Replace with your Agora App ID
  String token = "007eJxTYPh1alU+165XZrIFa9X2pRyee4fX7KaJgsR6gyrznH+K+uUKDBYGFiYmScYGqSYWliapRmmWaWlmKcZmBhaJqUaJlkZp0+cezWgIZGRg+byQmZEBAkF8HoaS1OKS+OSMxLy81BwGBgAwciJT"; // Replace with your Agora Token
  String channelId = "test_channel"; // Use a consistent channel ID for the call */
import 'package:flutter/material.dart';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/services/app_logging_service.dart';
import '../../domain/entities/call.dart';

class CallsScreen extends StatefulWidget {
  final String receiverId;
  final String receiverName;
  final CallType callType;

  const CallsScreen({
    super.key,
    required this.receiverId,
    required this.receiverName,
    required this.callType,
  });

  @override
  State<CallsScreen> createState() => _CallsScreenState();
}

class _CallsScreenState extends State<CallsScreen> {
  String appId = "80844b30e4894e2f9ff6d3608ae2a92f"; // استبدل بـ App ID من Agora
  String token = "007eJxTYPh1alU+165XZrIFa9X2pRyee4fX7KaJgsR6gyrznH+K+uUKDBYGFiYmScYGqSYWliapRmmWaWlmKcZmBhaJqUaJlkZp0+cezWgIZGRg+byQmZEBAkF8HoaS1OKS+OSMxLy81BwGBgAwciJT"; // Replace with your Agora Token
  String channelId = "test_channel"; // يجب أن يكون مشتركًا بين المتصلين

  int? _remoteUid;
  bool _localUserJoined = false;
  late RtcEngine _engine;

  bool _isMicMuted = false;
  bool _isCameraOff = false;

  @override
  void initState() {
    super.initState();
    initAgora();
  }

  @override
  void dispose() {
    _engine.leaveChannel();
    _engine.release();
    super.dispose();
  }

  Future<void> initAgora() async {
    // طلب الصلاحيات
    await [
      Permission.microphone,
      if (widget.callType == CallType.video) Permission.camera,
    ].request();

    // إنشاء المحرك
    _engine = createAgoraRtcEngine();
    await _engine.initialize(RtcEngineContext(appId: appId));

    _engine.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (RtcConnection connection, int elapsed) {
          AppLogging.logInfo("local user ${connection.localUid} joined");
          setState(() {
            _localUserJoined = true;
          });
        },
        onUserJoined: (RtcConnection connection, int remoteUid, int elapsed) {
          AppLogging.logInfo("remote user $remoteUid joined");
          setState(() {
            _remoteUid = remoteUid;
          });
        },
        onUserOffline: (RtcConnection connection, int remoteUid, UserOfflineReasonType reason) {
          AppLogging.logInfo("remote user $remoteUid left channel");
          setState(() {
            _remoteUid = null;
          });
        },
        onTokenPrivilegeWillExpire: (RtcConnection connection, String token) {
          AppLogging.logInfo('[onTokenPrivilegeWillExpire] connection: ${connection.toJson()}, token: $token');
        },
      ),
    );

    // تفعيل الفيديو إذا كانت مكالمة فيديو
    if (widget.callType == CallType.video) {
      await _engine.enableVideo();
    }

    // الانضمام إلى القناة
    await _engine.joinChannel(
      token: token,
      channelId: channelId,
      uid: 0,
      options: const ChannelMediaOptions(),
    );
  }

  void _toggleMic() {
    setState(() {
      _isMicMuted = !_isMicMuted;
    });
    _engine.muteLocalAudioStream(_isMicMuted);
  }

  void _toggleCamera() {
    setState(() {
      _isCameraOff = !_isCameraOff;
    });
    _engine.muteLocalVideoStream(_isCameraOff);
  }

  Widget _localVideoView() {
    if (_localUserJoined) {
      return AgoraVideoView(
        controller: VideoViewController(
          rtcEngine: _engine,
          canvas: const VideoCanvas(uid: 0),
        ),
      );
    } else {
      return const Center(child: CircularProgressIndicator());
    }
  }

  Widget _remoteVideoView() {
    if (_remoteUid != null) {
      return AgoraVideoView(
        controller: VideoViewController.remote(
          rtcEngine: _engine,
          canvas: VideoCanvas(uid: _remoteUid),
          connection: RtcConnection(channelId: channelId), // ✅ ديناميكي
        ),
      );
    } else {
      return const Center(child: Text('Waiting for remote user...'));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.callType == CallType.audio ? 'Audio Call with ${widget.receiverName}' : 'Video Call with ${widget.receiverName}',
        ),
      ),
      body: Column(
        children: [
          if (widget.callType == CallType.video) ...[
            Expanded(
              child: Stack(
                children: [
                  Center(child: _remoteVideoView()),
                  Positioned(
                    top: 16,
                    left: 16,
                    width: 100,
                    height: 150,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: _localVideoView(),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            const Expanded(
              child: Center(
                child: Text('Audio Call Active'),
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                FloatingActionButton(
                  heroTag: 'mic',
                  onPressed: _toggleMic,
                  child: Icon(_isMicMuted ? Icons.mic_off : Icons.mic),
                ),
                if (widget.callType == CallType.video)
                  FloatingActionButton(
                    heroTag: 'cam',
                    onPressed: _toggleCamera,
                    child: Icon(_isCameraOff ? Icons.videocam_off : Icons.videocam),
                  ),
                FloatingActionButton(
                  heroTag: 'end',
                  backgroundColor: Colors.red,
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Icon(Icons.call_end),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
