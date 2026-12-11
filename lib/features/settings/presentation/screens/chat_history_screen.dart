import 'package:flutter/material.dart';
import 'package:chattyapp/core/constants/app_spacing.dart';
import 'package:chattyapp/core/constants/app_text_styles.dart';
import 'package:chattyapp/core/theme/app_colors.dart';

class ChatHistoryScreen extends StatelessWidget {
  const ChatHistoryScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chat History'),
        backgroundColor: AppColor.primary,
        foregroundColor: AppColor.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _buildSection(
            'Export Chats',
            [
              ListTile(
                title: const Text('Export chat history'),
                subtitle: const Text('Export your chats as a text file'),
                trailing: const Icon(Icons.file_download),
                onTap: () => _showExportDialog(context),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildSection(
            'Clear Chats',
            [
              ListTile(
                title: const Text('Clear all chats'),
                subtitle: const Text('Delete all messages but keep the chats'),
                trailing: const Icon(Icons.clear_all),
                onTap: () => _showClearAllDialog(context),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildSection(
            'Delete Chats',
            [
              ListTile(
                title: const Text('Delete all chats'),
                subtitle: const Text('Delete all chats and messages'),
                trailing: const Icon(Icons.delete_forever, color: Colors.red),
                onTap: () => _showDeleteAllDialog(context),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildSection(
            'Chat Statistics',
            [
              ListTile(
                title: const Text('Total messages'),
                trailing: const Text('12,456'),
              ),
              ListTile(
                title: const Text('Total chats'),
                trailing: const Text('23'),
              ),
              ListTile(
                title: const Text('Storage used'),
                trailing: const Text('1.2 GB'),
              ),
              ListTile(
                title: const Text('Oldest message'),
                trailing: const Text('Jan 15, 2023'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.red.withOpacity(0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.warning, color: Colors.red),
                    const SizedBox(width: 8),
                    Text(
                      'Warning',
                      style: AppTextStyles.bodyLarge.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Colors.red[800],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Deleting chat history is permanent and cannot be undone. Make sure to export important conversations before deleting.',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: Colors.red[800],
                  ),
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

  void _showExportDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Export Chat History'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Choose export format:'),
            const SizedBox(height: 16),
            ListTile(
              title: const Text('Text file (.txt)'),
              leading: Radio(value: 'txt', groupValue: 'txt', onChanged: (v) {}),
            ),
            ListTile(
              title: const Text('JSON file (.json)'),
              leading: Radio(value: 'json', groupValue: 'txt', onChanged: (v) {}),
            ),
            const SizedBox(height: 16),
            CheckboxListTile(
              title: const Text('Include media files'),
              value: false,
              onChanged: (v) {},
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
              _startExport(context);
            },
            child: const Text('Export'),
          ),
        ],
      ),
    );
  }

  void _startExport(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Exporting Chats'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            const Text('Preparing your chat history...'),
          ],
        ),
      ),
    );

    Future.delayed(const Duration(seconds: 4), () {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Chat history exported to Downloads folder'),
          backgroundColor: Colors.green,
        ),
      );
    });
  }

  void _showClearAllDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Chats'),
        content: const Text(
          'This will delete all messages from all chats but keep the chat list. Are you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('All chat messages cleared'),
                  backgroundColor: Colors.orange,
                ),
              );
            },
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }

  void _showDeleteAllDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete All Chats'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'This will permanently delete all chats and messages. This action cannot be undone.',
            ),
            const SizedBox(height: 16),
            TextField(
              decoration: const InputDecoration(
                labelText: 'Type "DELETE ALL" to confirm',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('All chats deleted permanently'),
                  backgroundColor: Colors.red,
                ),
              );
            },
            child: const Text('Delete All'),
          ),
        ],
      ),
    );
  }
}
