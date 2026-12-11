import 'package:flutter/material.dart';
import 'package:chattyapp/core/constants/app_spacing.dart';
import 'package:chattyapp/core/constants/app_text_styles.dart';
import 'package:chattyapp/core/theme/app_colors.dart';

class ChatBackupScreen extends StatefulWidget {
  const ChatBackupScreen({Key? key}) : super(key: key);

  @override
  State<ChatBackupScreen> createState() => _ChatBackupScreenState();
}

class _ChatBackupScreenState extends State<ChatBackupScreen> {
  bool _autoBackup = true;
  bool _includeVideos = false;
  String _backupFrequency = 'Daily';
  String _backupNetwork = 'Wi-Fi only';

  final List<String> _frequencyOptions = ['Daily', 'Weekly', 'Monthly', 'Never'];
  final List<String> _networkOptions = ['Wi-Fi only', 'Wi-Fi and cellular'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chat Backup'),
        backgroundColor: AppColor.primary,
        foregroundColor: AppColor.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _buildSection(
            'Backup Settings',
            [
              _buildSwitchTile(
                'Auto backup',
                'Automatically backup your chats',
                _autoBackup,
                (value) => setState(() => _autoBackup = value),
              ),
              _buildDropdownTile(
                'Backup frequency',
                _backupFrequency,
                (value) => setState(() => _backupFrequency = value!),
                _frequencyOptions,
              ),
              _buildDropdownTile(
                'Backup over',
                _backupNetwork,
                (value) => setState(() => _backupNetwork = value!),
                _networkOptions,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildSection(
            'Backup Content',
            [
              _buildSwitchTile(
                'Include videos',
                'Include videos in backup (uses more storage)',
                _includeVideos,
                (value) => setState(() => _includeVideos = value),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildSection(
            'Backup Actions',
            [
              ListTile(
                title: const Text('Back up now'),
                subtitle: const Text('Create a backup immediately'),
                trailing: const Icon(Icons.backup),
                onTap: () => _backupNow(),
              ),
              ListTile(
                title: const Text('Restore from backup'),
                subtitle: const Text('Restore chats from a previous backup'),
                trailing: const Icon(Icons.restore),
                onTap: () => _showRestoreDialog(),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildSection(
            'Backup Info',
            [
              ListTile(
                title: const Text('Last backup'),
                subtitle: const Text('Today at 3:00 AM'),
                trailing: const Icon(Icons.info_outline),
              ),
              ListTile(
                title: const Text('Backup size'),
                subtitle: const Text('245 MB'),
                trailing: const Icon(Icons.storage),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColor.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColor.primary.withOpacity(0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.cloud, color: AppColor.primary),
                    const SizedBox(width: 8),
                    Text(
                      'Cloud Backup',
                      style: AppTextStyles.bodyLarge.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColor.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Your chats are backed up securely to the cloud and encrypted end-to-end. Only you can access your backup data.',
                  style: AppTextStyles.bodyMedium,
                ),
              ],
            ),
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
    List<String> options,
  ) {
    return ListTile(
      title: Text(title),
      trailing: DropdownButton<String>(
        value: value,
        onChanged: onChanged,
        items: options.map((option) {
          return DropdownMenuItem(
            value: option,
            child: Text(option),
          );
        }).toList(),
      ),
    );
  }

  void _backupNow() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Creating Backup'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            const Text('Backing up your chats...'),
          ],
        ),
      ),
    );

    // Simulate backup process
    Future.delayed(const Duration(seconds: 3), () {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Backup completed successfully'),
          backgroundColor: Colors.green,
        ),
      );
    });
  }

  void _showRestoreDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore from Backup'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Available backups:'),
            const SizedBox(height: 16),
            ListTile(
              title: const Text('Today, 3:00 AM'),
              subtitle: const Text('245 MB'),
              trailing: const Text('Latest'),
            ),
            ListTile(
              title: const Text('Yesterday, 3:00 AM'),
              subtitle: const Text('243 MB'),
            ),
            ListTile(
              title: const Text('2 days ago, 3:00 AM'),
              subtitle: const Text('240 MB'),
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
                const SnackBar(
                  content: Text('Restore initiated. This may take a few minutes.'),
                ),
              );
            },
            child: const Text('Restore'),
          ),
        ],
      ),
    );
  }
}
