import 'package:flutter/material.dart';
import 'package:chattyapp/core/constants/app_spacing.dart';
import 'package:chattyapp/core/constants/app_text_styles.dart';
import 'package:chattyapp/core/theme/app_colors.dart';

class PrivacySettingsScreen extends StatefulWidget {
  const PrivacySettingsScreen({Key? key}) : super(key: key);

  @override
  State<PrivacySettingsScreen> createState() => _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends State<PrivacySettingsScreen> {
  bool _readReceipts = true;
  bool _onlineStatus = true;
  bool _lastSeen = true;
  String _profilePhotoVisibility = 'Everyone';
  String _aboutVisibility = 'Everyone';
  String _statusVisibility = 'My contacts';

  final List<String> _visibilityOptions = ['Everyone', 'My contacts', 'Nobody'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy'),
        backgroundColor: AppColor.primary,
        foregroundColor: AppColor.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _buildSection(
            'Who can see my personal info',
            [
              _buildDropdownTile(
                'Profile photo',
                _profilePhotoVisibility,
                (value) => setState(() => _profilePhotoVisibility = value!),
              ),
              _buildDropdownTile(
                'About',
                _aboutVisibility,
                (value) => setState(() => _aboutVisibility = value!),
              ),
              _buildDropdownTile(
                'Status',
                _statusVisibility,
                (value) => setState(() => _statusVisibility = value!),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildSection(
            'Last seen and online',
            [
              _buildSwitchTile(
                'Last seen',
                'Share when you were last online',
                _lastSeen,
                (value) => setState(() => _lastSeen = value),
              ),
              _buildSwitchTile(
                'Online status',
                'Share when you\'re online',
                _onlineStatus,
                (value) => setState(() => _onlineStatus = value),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildSection(
            'Messages',
            [
              _buildSwitchTile(
                'Read receipts',
                'Show blue ticks when messages are read',
                _readReceipts,
                (value) => setState(() => _readReceipts = value),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildSection(
            'Blocked contacts',
            [
              ListTile(
                title: const Text('Blocked contacts'),
                subtitle: const Text('Manage blocked users'),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () {
                  _showBlockedContactsDialog(context);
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
        items: _visibilityOptions.map((option) {
          return DropdownMenuItem(
            value: option,
            child: Text(option),
          );
        }).toList(),
      ),
    );
  }

  void _showBlockedContactsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Blocked Contacts'),
        content: SizedBox(
          width: double.maxFinite,
          height: 300,
          child: Column(
            children: [
              const Text('You have no blocked contacts'),
              const SizedBox(height: 16),
              Expanded(
                child: ListView(
                  children: [
                    // Placeholder for blocked contacts
                    ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.person),
                      ),
                      title: const Text('John Doe'),
                      subtitle: const Text('Blocked 2 days ago'),
                      trailing: TextButton(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Contact unblocked')),
                          );
                        },
                        child: const Text('Unblock'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Show add blocked contact dialog
              _showAddBlockedContactDialog(context);
            },
            child: const Text('Block Contact'),
          ),
        ],
      ),
    );
  }

  void _showAddBlockedContactDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Block Contact'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Enter phone number or select from contacts:'),
            const SizedBox(height: 16),
            TextField(
              decoration: const InputDecoration(
                labelText: 'Phone Number',
                border: OutlineInputBorder(),
                prefixText: '+',
              ),
              keyboardType: TextInputType.phone,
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
                const SnackBar(content: Text('Contact blocked successfully')),
              );
            },
            child: const Text('Block'),
          ),
        ],
      ),
    );
  }
}
