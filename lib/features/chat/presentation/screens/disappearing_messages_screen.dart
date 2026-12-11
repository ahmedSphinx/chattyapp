import 'package:chattyapp/core/constants/app_spacing.dart';
import 'package:chattyapp/core/constants/app_text_styles.dart';
import 'package:chattyapp/core/theme/app_colors.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class DisappearingMessagesScreen extends StatefulWidget {
  final String chatId;
  final String receiverName;

  const DisappearingMessagesScreen({
    super.key,
    required this.chatId,
    required this.receiverName,
  });

  @override
  State<DisappearingMessagesScreen> createState() => _DisappearingMessagesScreenState();
}

class _DisappearingMessagesScreenState extends State<DisappearingMessagesScreen> {
  int? _selectedDuration; // in hours, null means off
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final doc = await FirebaseFirestore.instance.collection('chats').doc(widget.chatId).get();

    setState(() {
      _selectedDuration = doc.data()?['disappearingMessagesDuration'] as int?;
      _isLoading = false;
    });
  }

  Future<void> _updateSettings(int? duration) async {
    await FirebaseFirestore.instance.collection('chats').doc(widget.chatId).set({
      'disappearingMessagesDuration': duration,
      'disappearingMessagesUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    setState(() {
      _selectedDuration = duration;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            duration == null ? 'Disappearing messages turned off' : 'Messages will disappear after ${_formatDuration(duration)}',
          ),
        ),
      );
    }
  }

  String _formatDuration(int hours) {
    if (hours < 24) {
      return '$hours ${hours == 1 ? 'hour' : 'hours'}';
    } else {
      final days = hours ~/ 24;
      return '$days ${days == 1 ? 'day' : 'days'}';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Disappearing Messages')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Disappearing Messages'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // Info Card
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColor.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.info_outline, color: AppColor.primary, size: 20),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'About Disappearing Messages',
                      style: AppTextStyles.bodyLarge.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColor.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'When turned on, new messages sent in this chat will disappear after the selected duration. This setting won\'t affect messages sent before.',
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Duration Options
          Card(
            child: Column(
              children: [
                _buildDurationOption(
                  title: 'Off',
                  subtitle: 'Messages won\'t disappear',
                  value: null,
                ),
                const Divider(height: 1),
                _buildDurationOption(
                  title: '1 hour',
                  subtitle: 'Messages disappear after 1 hour',
                  value: 1,
                ),
                const Divider(height: 1),
                _buildDurationOption(
                  title: '24 hours',
                  subtitle: 'Messages disappear after 1 day',
                  value: 24,
                ),
                const Divider(height: 1),
                _buildDurationOption(
                  title: '7 days',
                  subtitle: 'Messages disappear after 1 week',
                  value: 168,
                ),
                const Divider(height: 1),
                _buildDurationOption(
                  title: '30 days',
                  subtitle: 'Messages disappear after 1 month',
                  value: 720,
                ),
              ],
            ),
          ),

          if (_selectedDuration != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColor.warning.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                border: Border.all(
                  color: AppColor.warning.withOpacity(0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.timer, color: AppColor.warning, size: 20),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Disappearing messages is ON. New messages will disappear after ${_formatDuration(_selectedDuration!)}.',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColor.warning,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDurationOption({
    required String title,
    required String subtitle,
    required int? value,
  }) {
    final isSelected = _selectedDuration == value;

    return ListTile(
      title: Text(
        title,
        style: AppTextStyles.bodyLarge.copyWith(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? AppColor.primary : null,
        ),
      ),
      subtitle: Text(subtitle),
      trailing: isSelected ? Icon(Icons.check_circle, color: AppColor.primary) : null,
      onTap: () => _updateSettings(value),
    );
  }
}
