import 'package:flutter/material.dart';
import 'package:chattyapp/core/constants/app_spacing.dart';
import 'package:chattyapp/core/constants/app_text_styles.dart';
import 'package:chattyapp/core/theme/app_colors.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({Key? key}) : super(key: key);

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  bool _messageNotifications = true;
  bool _groupNotifications = true;
  bool _callNotifications = true;
  bool _statusNotifications = true;
  bool _vibration = true;
  bool _popupNotifications = true;
  String _notificationTone = 'Default';
  String _ringtone = 'Default';

  final List<String> _toneOptions = ['Default', 'None', 'Chime', 'Bell', 'Whistle'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        backgroundColor: AppColor.primary,
        foregroundColor: AppColor.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _buildSection(
            'Message notifications',
            [
              _buildSwitchTile(
                'Messages',
                'Show notifications for new messages',
                _messageNotifications,
                (value) => setState(() => _messageNotifications = value),
              ),
              _buildSwitchTile(
                'Group messages',
                'Show notifications for group messages',
                _groupNotifications,
                (value) => setState(() => _groupNotifications = value),
              ),
              _buildSwitchTile(
                'Status updates',
                'Show notifications for status updates',
                _statusNotifications,
                (value) => setState(() => _statusNotifications = value),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildSection(
            'Call notifications',
            [
              _buildSwitchTile(
                'Calls',
                'Show notifications for incoming calls',
                _callNotifications,
                (value) => setState(() => _callNotifications = value),
              ),
              _buildDropdownTile(
                'Ringtone',
                _ringtone,
                (value) => setState(() => _ringtone = value!),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildSection(
            'Notification settings',
            [
              _buildDropdownTile(
                'Notification tone',
                _notificationTone,
                (value) => setState(() => _notificationTone = value!),
              ),
              _buildSwitchTile(
                'Vibration',
                'Vibrate when receiving notifications',
                _vibration,
                (value) => setState(() => _vibration = value),
              ),
              _buildSwitchTile(
                'Popup notifications',
                'Show popup notifications on screen',
                _popupNotifications,
                (value) => setState(() => _popupNotifications = value),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildSection(
            'Do not disturb',
            [
              ListTile(
                title: const Text('Quiet hours'),
                subtitle: const Text('Set quiet hours for notifications'),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () {
                  _showQuietHoursDialog();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: AppSpacing.sm, bottom: AppSpacing.sm),
          child: Text(
            title,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColor.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Card(
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildSwitchTile(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return SwitchListTile(
      title: Text(title),
      subtitle: Text(subtitle),
      value: value,
      onChanged: onChanged,
      activeColor: AppColor.primary,
    );
  }

  Widget _buildDropdownTile(
    String title,
    String value,
    ValueChanged<String?> onChanged,
  ) {
    return ListTile(
      title: Text(title),
      trailing: DropdownButton<String>(
        value: value,
        onChanged: onChanged,
        items: _toneOptions.map((option) {
          return DropdownMenuItem(
            value: option,
            child: Text(option),
          );
        }).toList(),
      ),
    );
  }

  void _showQuietHoursDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Quiet Hours'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Set quiet hours when notifications will be muted:'),
            const SizedBox(height: 16),
            Row(
              children: [
                const Text('From: '),
                TextButton(
                  onPressed: () async {
                    final time = await showTimePicker(
                      context: context,
                      initialTime: const TimeOfDay(hour: 22, minute: 0),
                    );
                    // Handle time selection
                  },
                  child: const Text('10:00 PM'),
                ),
              ],
            ),
            Row(
              children: [
                const Text('To: '),
                TextButton(
                  onPressed: () async {
                    final time = await showTimePicker(
                      context: context,
                      initialTime: const TimeOfDay(hour: 7, minute: 0),
                    );
                    // Handle time selection
                  },
                  child: const Text('7:00 AM'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            CheckboxListTile(
              title: const Text('Enable quiet hours'),
              value: false,
              onChanged: (value) {
                // Handle checkbox change
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Quiet hours updated')),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
