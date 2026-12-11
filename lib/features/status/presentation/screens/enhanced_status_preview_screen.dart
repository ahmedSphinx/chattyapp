import 'dart:io';
import 'package:flutter/material.dart';
import 'package:chattyapp/features/status/domain/entities/status_item.dart';
import 'package:chattyapp/features/status/domain/entities/status_privacy_settings.dart';
import 'package:chattyapp/features/status/presentation/bloc/status_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:video_player/video_player.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/services/app_logging_service.dart';
import '../bloc/status_event.dart';

/// Enhanced Status Preview Screen with:
/// - Multiple status preview support
/// - Privacy settings selection
/// - Status scheduling
/// - Edit existing status support
class EnhancedStatusPreviewScreen extends StatefulWidget {
  final List<StatusItem> statusItems;
  final bool isEditing;
  final int initialIndex;

  const EnhancedStatusPreviewScreen({
    Key? key,
    required this.statusItems,
    this.isEditing = false,
    this.initialIndex = 0,
  }) : super(key: key);

  @override
  State<EnhancedStatusPreviewScreen> createState() => _EnhancedStatusPreviewScreenState();
}

class _EnhancedStatusPreviewScreenState extends State<EnhancedStatusPreviewScreen> {
  late PageController _pageController;
  late int _currentIndex;

  // Privacy settings
  StatusVisibility _selectedVisibility = StatusVisibility.contacts;
  bool _allowReplies = true;
  bool _allowReactions = true;

  // Scheduling
  bool _isScheduled = false;
  DateTime? _scheduledTime;

  // Video controllers for video statuses
  final Map<int, VideoPlayerController> _videoControllers = {};
  final Map<int, bool> _videoInitialized = {};

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: _currentIndex);
    _initializeVideoPlayers();
    AppLogging.logInfo('EnhancedStatusPreviewScreen initialized with ${widget.statusItems.length} items');
  }

  @override
  void dispose() {
    _pageController.dispose();
    for (var controller in _videoControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _initializeVideoPlayers() {
    for (int i = 0; i < widget.statusItems.length; i++) {
      final item = widget.statusItems[i];
      if (item.type == StatusType.video && item.localPath != null && File(item.localPath!).existsSync()) {
        _videoControllers[i] = VideoPlayerController.file(File(item.localPath!));
        _videoControllers[i]!.initialize().then((_) {
          setState(() {
            _videoInitialized[i] = true;
          });
          _videoControllers[i]!.setLooping(true);
          if (i == _currentIndex) {
            _videoControllers[i]!.play();
          }
        }).catchError((error) {
          AppLogging.logError('Failed to initialize video player: $error');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // App Bar
            _buildAppBar(),

            // Status Preview Area with PageView for multiple items
            Expanded(
              flex: 3,
              child: _buildStatusPreviewArea(),
            ),

            // Page Indicators (for multiple statuses)
            if (widget.statusItems.length > 1) _buildPageIndicators(),

            // Settings and Actions Panel
            Expanded(
              flex: 2,
              child: _buildSettingsPanel(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          Expanded(
            child: Text(
              widget.isEditing
                  ? 'Edit Status'
                  : widget.statusItems.length > 1
                      ? 'Preview (${_currentIndex + 1}/${widget.statusItems.length})'
                      : 'Status Preview',
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.white),
            onPressed: _editCurrentStatus,
            tooltip: 'Edit Status',
          ),
        ],
      ),
    );
  }

  Widget _buildStatusPreviewArea() {
    return PageView.builder(
      controller: _pageController,
      itemCount: widget.statusItems.length,
      onPageChanged: (index) {
        setState(() {
          // Pause previous video
          if (_videoControllers.containsKey(_currentIndex)) {
            _videoControllers[_currentIndex]?.pause();
          }
          _currentIndex = index;
          // Play current video
          if (_videoControllers.containsKey(_currentIndex)) {
            _videoControllers[_currentIndex]?.play();
          }
        });
      },
      itemBuilder: (context, index) {
        return _buildStatusContent(widget.statusItems[index], index);
      },
    );
  }

  Widget _buildStatusContent(StatusItem item, int index) {
    return Container(
      decoration: BoxDecoration(
        color: item.type == StatusType.text ? _getTextBackgroundColor(item) : Colors.black,
      ),
      child: Center(
        child: _buildContentByType(item, index),
      ),
    );
  }

  Widget _buildContentByType(StatusItem item, int index) {
    switch (item.type) {
      case StatusType.text:
        return _buildTextPreview(item);
      case StatusType.image:
        return _buildImagePreview(item);
      case StatusType.video:
        return _buildVideoPreview(item, index);
      case StatusType.audio:
        return _buildAudioPreview(item);
    }
  }

  Widget _buildTextPreview(StatusItem item) {
    final textContent = item.textContent;
    if (textContent == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Text(
        textContent.text,
        textAlign: TextAlign.center,
        style: _getTextStyle(textContent.font),
      ),
    );
  }

  Widget _buildImagePreview(StatusItem item) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (item.localPath != null && File(item.localPath!).existsSync())
          Image.file(File(item.localPath!), fit: BoxFit.contain)
        else if (item.mediaUrl != null)
          Image.network(item.mediaUrl!, fit: BoxFit.contain)
        else
          const Center(child: Icon(Icons.image, color: Colors.white, size: 64)),
        if (item.caption != null)
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                item.caption!,
                style: const TextStyle(color: Colors.white),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildVideoPreview(StatusItem item, int index) {
    final controller = _videoControllers[index];
    final isInitialized = _videoInitialized[index] ?? false;

    return Stack(
      fit: StackFit.expand,
      children: [
        if (isInitialized && controller != null)
          FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
              width: controller.value.size.width,
              height: controller.value.size.height,
              child: VideoPlayer(controller),
            ),
          )
        else
          const Center(
            child: CircularProgressIndicator(color: Colors.white),
          ),

        // Play/Pause overlay
        if (isInitialized && controller != null)
          Center(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  controller.value.isPlaying ? controller.pause() : controller.play();
                });
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.black38,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  controller.value.isPlaying ? Icons.pause : Icons.play_arrow,
                  color: Colors.white,
                  size: 48,
                ),
              ),
            ),
          ),

        if (item.caption != null)
          Positioned(
            top: 20,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                item.caption!,
                style: const TextStyle(color: Colors.white),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildAudioPreview(StatusItem item) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: AppColor.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.audiotrack, color: Colors.white, size: 64),
          ),
          if (item.duration != null) ...[
            const SizedBox(height: 16),
            Text(
              _formatDuration(item.duration!),
              style: const TextStyle(color: Colors.white, fontSize: 18),
            ),
          ],
          if (item.caption != null) ...[
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                item.caption!,
                style: const TextStyle(color: Colors.white),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPageIndicators() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(widget.statusItems.length, (index) {
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: _currentIndex == index ? 24 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: _currentIndex == index ? AppColor.primary : Colors.white38,
              borderRadius: BorderRadius.circular(4),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildSettingsPanel() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Privacy Settings Section
            _buildSectionHeader('Privacy Settings', Icons.lock_outline),
            const SizedBox(height: 12),
            _buildPrivacySelector(),

            const SizedBox(height: 16),

            // Interaction Settings
            _buildInteractionSettings(),

            const SizedBox(height: 16),

            // Scheduling Section
            _buildSectionHeader('Schedule', Icons.schedule),
            const SizedBox(height: 12),
            _buildSchedulingSection(),

            const SizedBox(height: 24),

            // Action Buttons
            _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColor.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: AppTextStyles.h4.copyWith(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildPrivacySelector() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          _buildPrivacyOption(
            StatusVisibility.contacts,
            'My Contacts',
            'All your contacts can view',
            Icons.people,
          ),
          Divider(height: 1, color: Colors.grey.shade300),
          _buildPrivacyOption(
            StatusVisibility.everyone,
            'Everyone',
            'Anyone can view your status',
            Icons.public,
          ),
          Divider(height: 1, color: Colors.grey.shade300),
          _buildPrivacyOption(
            StatusVisibility.selectedContacts,
            'Selected Contacts',
            'Only selected contacts can view',
            Icons.person_add,
          ),
          Divider(height: 1, color: Colors.grey.shade300),
          _buildPrivacyOption(
            StatusVisibility.exceptContacts,
            'Except Contacts',
            'Hide from selected contacts',
            Icons.person_remove,
          ),
        ],
      ),
    );
  }

  Widget _buildPrivacyOption(
    StatusVisibility visibility,
    String title,
    String subtitle,
    IconData icon,
  ) {
    final isSelected = _selectedVisibility == visibility;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedVisibility = visibility;
        });
        // Show contact selector for selected/except contacts
        if (visibility == StatusVisibility.selectedContacts || visibility == StatusVisibility.exceptContacts) {
          _showContactSelector(visibility);
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? AppColor.primary : Colors.grey),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      color: isSelected ? AppColor.primary : Colors.black87,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            if (isSelected) const Icon(Icons.check_circle, color: AppColor.primary),
          ],
        ),
      ),
    );
  }

  Widget _buildInteractionSettings() {
    return Column(
      children: [
        SwitchListTile(
          title: const Text('Allow Replies'),
          subtitle: const Text('Let viewers reply to your status'),
          value: _allowReplies,
          onChanged: (value) => setState(() => _allowReplies = value),
          activeColor: AppColor.primary,
          contentPadding: EdgeInsets.zero,
        ),
        SwitchListTile(
          title: const Text('Allow Reactions'),
          subtitle: const Text('Let viewers react with emojis'),
          value: _allowReactions,
          onChanged: (value) => setState(() => _allowReactions = value),
          activeColor: AppColor.primary,
          contentPadding: EdgeInsets.zero,
        ),
      ],
    );
  }

  Widget _buildSchedulingSection() {
    return Column(
      children: [
        SwitchListTile(
          title: const Text('Schedule Status'),
          subtitle: Text(_isScheduled && _scheduledTime != null ? 'Scheduled for ${_formatDateTime(_scheduledTime!)}' : 'Post at a specific time'),
          value: _isScheduled,
          onChanged: (value) {
            setState(() {
              _isScheduled = value;
              if (value && _scheduledTime == null) {
                _scheduledTime = DateTime.now().add(const Duration(hours: 1));
              }
            });
            if (value) {
              _showDateTimePicker();
            }
          },
          activeColor: AppColor.primary,
          contentPadding: EdgeInsets.zero,
        ),
        if (_isScheduled && _scheduledTime != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: OutlinedButton.icon(
              onPressed: _showDateTimePicker,
              icon: const Icon(Icons.edit_calendar),
              label: Text('Change: ${_formatDateTime(_scheduledTime!)}'),
            ),
          ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () => Navigator.pop(context),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Cancel'),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 2,
          child: ElevatedButton.icon(
            onPressed: _postStatuses,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColor.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: Icon(_isScheduled ? Icons.schedule_send : Icons.send),
            label: Text(
              _isScheduled
                  ? 'Schedule${widget.statusItems.length > 1 ? ' All' : ''}'
                  : widget.isEditing
                      ? 'Update'
                      : 'Post${widget.statusItems.length > 1 ? ' All (${widget.statusItems.length})' : ''}',
            ),
          ),
        ),
      ],
    );
  }

  // Helper Methods
  Color _getTextBackgroundColor(StatusItem item) {
    final textContent = item.textContent;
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
        return const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white);
      case 'italic':
        return const TextStyle(fontSize: 24, fontStyle: FontStyle.italic, color: Colors.white);
      case 'mono':
      case 'monospace':
        return const TextStyle(fontSize: 24, fontFamily: 'monospace', color: Colors.white);
      default:
        return const TextStyle(fontSize: 24, color: Colors.white);
    }
  }

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final isToday = dateTime.day == now.day && dateTime.month == now.month && dateTime.year == now.year;
    final isTomorrow = dateTime.day == now.day + 1 && dateTime.month == now.month && dateTime.year == now.year;

    final time = '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';

    if (isToday) return 'Today at $time';
    if (isTomorrow) return 'Tomorrow at $time';
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} at $time';
  }

  void _editCurrentStatus() {
    Navigator.pop(context, {
      'edit': true,
      'statusItem': widget.statusItems[_currentIndex],
      'index': _currentIndex,
    });
  }

  void _showContactSelector(StatusVisibility visibility) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Text(
                    visibility == StatusVisibility.selectedContacts ? 'Select Contacts to Share With' : 'Select Contacts to Hide From',
                    style: AppTextStyles.h4,
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                itemCount: 20, // Placeholder - would be actual contacts
                itemBuilder: (context, index) {
                  return CheckboxListTile(
                    title: Text('Contact ${index + 1}'),
                    subtitle: Text('+1 234 567 890$index'),
                    value: false,
                    onChanged: (value) {
                      // Handle contact selection
                    },
                    secondary: CircleAvatar(
                      child: Text('C${index + 1}'),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDateTimePicker() async {
    final now = DateTime.now();

    // Pick date
    final date = await showDatePicker(
      context: context,
      initialDate: _scheduledTime ?? now.add(const Duration(hours: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 7)),
    );

    if (date == null) return;

    // Pick time
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_scheduledTime ?? now.add(const Duration(hours: 1))),
    );

    if (time == null) return;

    setState(() {
      _scheduledTime = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  void _postStatuses() {
    AppLogging.logInfo('Posting ${widget.statusItems.length} status(es)');

    final privacySettings = StatusPrivacySettings(
      visibility: _selectedVisibility,
      allowReplies: _allowReplies,
      allowReactions: _allowReactions,
    );

    for (final item in widget.statusItems) {
      if (item.type == StatusType.text) {
        context.read<StatusBloc>().add(CreateTextStatusRequested(
              text: item.textContent?.text ?? '',
              backgroundColor: item.textContent?.backgroundColor ?? '#FF5722',
              font: item.textContent?.font ?? 'default',
              privacySettings: privacySettings,
            ));
      } else {
        context.read<StatusBloc>().add(CreateMediaStatusRequested(
              mediaFile: File(item.localPath ?? ''),
              mediaType: item.type,
              caption: item.caption,
              privacySettings: privacySettings,
            ));
      }
    }

    // Navigate back with success
    Navigator.pop(context, {
      'posted': true,
      'count': widget.statusItems.length,
      'scheduled': _isScheduled,
      'scheduledTime': _scheduledTime?.toIso8601String(),
    });
  }
}
