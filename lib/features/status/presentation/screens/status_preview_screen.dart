import 'dart:io';
import 'package:flutter/material.dart';
import 'package:chattyapp/features/status/domain/entities/status_item.dart';
import 'package:chattyapp/features/status/presentation/bloc/status_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:video_player/video_player.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/services/app_logging_service.dart';
import '../bloc/status_event.dart';

class StatusPreviewScreen extends StatefulWidget {
  final StatusItem statusItem;
  final bool isEditing;

  const StatusPreviewScreen({
    Key? key,
    required this.statusItem,
    this.isEditing = false,
  }) : super(key: key);

  @override
  State<StatusPreviewScreen> createState() => _StatusPreviewScreenState();
}

class _StatusPreviewScreenState extends State<StatusPreviewScreen> {
  VideoPlayerController? _videoController;
  bool _isVideoInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializeVideoPlayer();
    AppLogging.logInfo('StatusPreviewScreen initialized for type: ${widget.statusItem.type}');
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  void _initializeVideoPlayer() {
    if (widget.statusItem.type == StatusType.video && widget.statusItem.localPath != null && File(widget.statusItem.localPath!).existsSync()) {
      _videoController = VideoPlayerController.file(File(widget.statusItem.localPath!));
      _videoController!.initialize().then((_) {
        setState(() {
          _isVideoInitialized = true;
        });
        _videoController!.setLooping(true);
        _videoController!.play();
      }).catchError((error) {
        AppLogging.logError('Failed to initialize video player: $error');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.isEditing ? 'Edit Status' : 'Status Preview',
          style: const TextStyle(color: Colors.white),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.white),
            onPressed: _editStatus,
          ),
        ],
      ),
      body: Column(
        children: [
          // Status Preview Area
          Expanded(
            flex: 3,
            child: _buildStatusPreview(),
          ),

          // Status Details and Actions
          Expanded(
            flex: 1,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: _buildStatusDetails(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusPreview() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: widget.statusItem.type == StatusType.text ? _getTextBackgroundColor() : Colors.black,
      ),
      child: Center(
        child: _buildStatusContent(),
      ),
    );
  }

  Widget _buildStatusContent() {
    switch (widget.statusItem.type) {
      case StatusType.text:
        return _buildTextStatusPreview();
      case StatusType.image:
        return _buildImageStatusPreview();
      case StatusType.video:
        return _buildVideoStatusPreview();
      case StatusType.audio:
        return _buildAudioStatusPreview();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildTextStatusPreview() {
    final textContent = widget.statusItem.textContent;
    if (textContent == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            textContent.text,
            textAlign: TextAlign.center,
            style: _getTextStyle(textContent.font),
          ),
          if (widget.statusItem.caption != null) ...[
            const SizedBox(height: 20),
            Text(
              widget.statusItem.caption!,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(
                color: Colors.white.withOpacity(0.8),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildImageStatusPreview() {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (widget.statusItem.localPath != null && File(widget.statusItem.localPath!).existsSync())
          Image.file(
            File(widget.statusItem.localPath!),
            fit: BoxFit.contain,
          )
        else if (widget.statusItem.mediaUrl != null)
          Image.network(
            widget.statusItem.mediaUrl!,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return const Center(
                child: Icon(Icons.broken_image, color: Colors.white, size: 64),
              );
            },
          )
        else
          const Center(
            child: Icon(Icons.image, color: Colors.white, size: 64),
          ),

        // Caption overlay
        if (widget.statusItem.caption != null)
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                widget.statusItem.caption!,
                style: AppTextStyles.bodyMedium.copyWith(color: Colors.white),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildVideoStatusPreview() {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_isVideoInitialized && _videoController != null)
          FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
              width: _videoController!.value.size.width,
              height: _videoController!.value.size.height,
              child: VideoPlayer(_videoController!),
            ),
          )
        else
          const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(color: Colors.white),
                SizedBox(height: 16),
                Text(
                  'Loading video...',
                  style: TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),

        // Video controls overlay
        if (_isVideoInitialized && _videoController != null)
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: Icon(
                    _videoController!.value.isPlaying ? Icons.pause : Icons.play_arrow,
                    color: Colors.white,
                    size: 32,
                  ),
                  onPressed: () {
                    setState(() {
                      _videoController!.value.isPlaying ? _videoController!.pause() : _videoController!.play();
                    });
                  },
                ),
                if (widget.statusItem.duration != null) ...[
                  const SizedBox(width: 16),
                  Text(
                    _formatDuration(widget.statusItem.duration!),
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ],
            ),
          ),

        // Caption overlay
        if (widget.statusItem.caption != null)
          Positioned(
            top: 20,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                widget.statusItem.caption!,
                style: AppTextStyles.bodyMedium.copyWith(color: Colors.white),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildAudioStatusPreview() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColor.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.audiotrack,
              color: Colors.white,
              size: 64,
            ),
          ),
          const SizedBox(height: 20),
          if (widget.statusItem.duration != null)
            Text(
              _formatDuration(widget.statusItem.duration!),
              style: const TextStyle(color: Colors.white, fontSize: 18),
            ),
          if (widget.statusItem.caption != null) ...[
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                widget.statusItem.caption!,
                style: AppTextStyles.bodyMedium.copyWith(color: Colors.white),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusDetails() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Status Details',
            style: AppTextStyles.h3.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          // Status type
          _buildDetailRow('Type', _getStatusTypeText()),

          // Duration for video/audio
          if (widget.statusItem.type == StatusType.video || widget.statusItem.type == StatusType.audio) ...[
            _buildDetailRow('Duration', _formatDuration(widget.statusItem.duration ?? 0)),
          ],

          // Caption
          if (widget.statusItem.caption != null) ...[
            _buildDetailRow('Caption', widget.statusItem.caption!),
          ],

          // Privacy info
          _buildDetailRow('Privacy', 'My Contacts'),

          // Expires at
          _buildDetailRow('Expires', _formatDateTime(widget.statusItem.expiresAt)),

          const Spacer(),

          // Action buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton(
                  onPressed: _postStatus,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(widget.isEditing ? 'Update' : 'Post Status'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: AppTextStyles.bodySmall.copyWith(
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTextStyles.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  // Helper methods
  Color _getTextBackgroundColor() {
    final textContent = widget.statusItem.textContent;
    if (textContent == null) return AppColor.primary;

    try {
      return Color(int.parse(textContent.backgroundColor.replaceFirst('#', '0xFF')));
    } catch (e) {
      return AppColor.primary;
    }
  }

  TextStyle _getTextStyle(String font) {
    switch (font.toLowerCase()) {
      case 'bold':
        return const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        );
      case 'italic':
        return const TextStyle(
          fontSize: 24,
          fontStyle: FontStyle.italic,
          color: Colors.white,
        );
      case 'mono':
        return const TextStyle(
          fontSize: 24,
          fontFamily: 'monospace',
          color: Colors.white,
        );
      default:
        return const TextStyle(
          fontSize: 24,
          color: Colors.white,
        );
    }
  }

  String _getStatusTypeText() {
    switch (widget.statusItem.type) {
      case StatusType.text:
        return 'Text Status';
      case StatusType.image:
        return 'Image Status';
      case StatusType.video:
        return 'Video Status';
      case StatusType.audio:
        return 'Audio Status';
      default:
        return 'Unknown';
    }
  }

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = dateTime.difference(now);

    if (difference.inDays == 0) {
      return 'Today at ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays == 1) {
      return 'Tomorrow at ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } else {
      return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    }
  }

  void _editStatus() {
    // Navigate back to edit screen with current data
    Navigator.pop(context, {'edit': true, 'statusItem': widget.statusItem});
  }

  void _postStatus() {
    AppLogging.logInfo('Posting status: ${widget.statusItem.type}');

    // Create status via BLoC
    if (widget.statusItem.type == StatusType.text) {
      context.read<StatusBloc>().add(CreateTextStatusRequested(
            text: widget.statusItem.textContent?.text ?? '',
            backgroundColor: widget.statusItem.textContent?.backgroundColor ?? '#FF5722',
            font: widget.statusItem.textContent?.font ?? 'default',
          ));
    } else {
      context.read<StatusBloc>().add(CreateMediaStatusRequested(
            mediaFile: File(widget.statusItem.localPath ?? ''),
            mediaType: widget.statusItem.type,
            caption: widget.statusItem.caption,
          ));
    }

    // Navigate back with success
    Navigator.pop(context, {'posted': true});
  }
}
