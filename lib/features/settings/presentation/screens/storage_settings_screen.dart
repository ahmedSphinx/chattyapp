import 'package:flutter/material.dart';
import 'package:chattyapp/core/constants/app_spacing.dart';
import 'package:chattyapp/core/constants/app_text_styles.dart';
import 'package:chattyapp/core/theme/app_colors.dart';

class StorageSettingsScreen extends StatefulWidget {
  const StorageSettingsScreen({Key? key}) : super(key: key);

  @override
  State<StorageSettingsScreen> createState() => _StorageSettingsScreenState();
}

class _StorageSettingsScreenState extends State<StorageSettingsScreen> {
  bool _autoDownloadPhotos = true;
  bool _autoDownloadVideos = false;
  bool _autoDownloadAudio = true;
  bool _autoDownloadDocuments = false;
  String _mediaQuality = 'Auto';

  final List<String> _qualityOptions = ['Auto', 'Best quality', 'Data saver'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Storage and data'),
        backgroundColor: AppColor.primary,
        foregroundColor: AppColor.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _buildSection(
            'Storage usage',
            [
              ListTile(
                title: const Text('Manage storage'),
                subtitle: const Text('Free up space by deleting items'),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () {
                  _showStorageBreakdown();
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildSection(
            'Media auto-download',
            [
              const Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: Text(
                  'When using mobile data',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              _buildSwitchTile(
                'Photos',
                'Auto-download photos',
                _autoDownloadPhotos,
                (value) => setState(() => _autoDownloadPhotos = value),
              ),
              _buildSwitchTile(
                'Videos',
                'Auto-download videos',
                _autoDownloadVideos,
                (value) => setState(() => _autoDownloadVideos = value),
              ),
              _buildSwitchTile(
                'Audio',
                'Auto-download audio messages',
                _autoDownloadAudio,
                (value) => setState(() => _autoDownloadAudio = value),
              ),
              _buildSwitchTile(
                'Documents',
                'Auto-download documents',
                _autoDownloadDocuments,
                (value) => setState(() => _autoDownloadDocuments = value),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildSection(
            'Media upload quality',
            [
              _buildDropdownTile(
                'Photo upload quality',
                _mediaQuality,
                (value) => setState(() => _mediaQuality = value!),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildSection(
            'Network usage',
            [
              ListTile(
                title: const Text('Network usage'),
                subtitle: const Text('View data usage statistics'),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () {
                  _showNetworkUsage();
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
        items: _qualityOptions.map((option) {
          return DropdownMenuItem(
            value: option,
            child: Text(option),
          );
        }).toList(),
      ),
    );
  }

  void _showStorageBreakdown() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Storage Usage'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildStorageItem('Photos', '2.1 GB', 0.4),
            _buildStorageItem('Videos', '1.8 GB', 0.35),
            _buildStorageItem('Audio', '450 MB', 0.15),
            _buildStorageItem('Documents', '120 MB', 0.1),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _performStorageCleanup();
            },
            child: const Text('Free up space'),
          ),
        ],
      ),
    );
  }

  Widget _buildStorageItem(String type, String size, double percentage) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(type)),
          Text(size),
          const SizedBox(width: 8),
          Expanded(
            child: LinearProgressIndicator(
              value: percentage,
              backgroundColor: Colors.grey[300],
              valueColor: AlwaysStoppedAnimation<Color>(AppColor.primary),
            ),
          ),
        ],
      ),
    );
  }

  void _showNetworkUsage() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Network Usage'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text('Messages sent'),
              trailing: Text('1,234'),
            ),
            ListTile(
              title: Text('Messages received'),
              trailing: Text('2,456'),
            ),
            ListTile(
              title: Text('Data sent'),
              trailing: Text('45.2 MB'),
            ),
            ListTile(
              title: Text('Data received'),
              trailing: Text('123.8 MB'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _resetNetworkUsage();
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  void _performStorageCleanup() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Cleaning Storage'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            const Text('Freeing up storage space...'),
          ],
        ),
      ),
    );

    // Simulate cleanup process
    Future.delayed(const Duration(seconds: 3), () {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Storage cleanup completed. 156 MB freed'),
          backgroundColor: Colors.green,
        ),
      );
    });
  }

  void _resetNetworkUsage() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Network Usage'),
        content: const Text(
          'This will reset all network usage statistics. Are you sure?',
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
                  content: Text('Network usage statistics reset'),
                ),
              );
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }
}
