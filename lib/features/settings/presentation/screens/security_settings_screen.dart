import 'package:flutter/material.dart';
import 'package:chattyapp/core/constants/app_spacing.dart';
import 'package:chattyapp/core/constants/app_text_styles.dart';
import 'package:chattyapp/core/theme/app_colors.dart';

class SecuritySettingsScreen extends StatefulWidget {
  const SecuritySettingsScreen({Key? key}) : super(key: key);

  @override
  State<SecuritySettingsScreen> createState() => _SecuritySettingsScreenState();
}

class _SecuritySettingsScreenState extends State<SecuritySettingsScreen> {
  bool _twoStepVerification = false;
  bool _fingerprintLock = true;
  bool _showSecurityNotifications = true;
  String _autoLockTime = '1 minute';

  final List<String> _lockTimeOptions = ['Immediately', '1 minute', '5 minutes', '30 minutes'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Security'),
        backgroundColor: AppColor.primary,
        foregroundColor: AppColor.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _buildSection(
            'Account Security',
            [
              ListTile(
                title: const Text('Change Password'),
                subtitle: const Text('Update your account password'),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () => _showChangePasswordDialog(),
              ),
              _buildSwitchTile(
                'Two-step verification',
                'Add extra security to your account',
                _twoStepVerification,
                (value) => setState(() => _twoStepVerification = value),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildSection(
            'App Lock',
            [
              _buildSwitchTile(
                'Fingerprint lock',
                'Use fingerprint to unlock the app',
                _fingerprintLock,
                (value) => setState(() => _fingerprintLock = value),
              ),
              _buildDropdownTile(
                'Auto-lock',
                _autoLockTime,
                (value) => setState(() => _autoLockTime = value!),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildSection(
            'Security Notifications',
            [
              _buildSwitchTile(
                'Security alerts',
                'Get notified about security events',
                _showSecurityNotifications,
                (value) => setState(() => _showSecurityNotifications = value),
              ),
              ListTile(
                title: const Text('Active Sessions'),
                subtitle: const Text('Manage devices signed into your account'),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () => _showActiveSessionsDialog(),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildSection(
            'Advanced',
            [
              ListTile(
                title: const Text('Security Checkup'),
                subtitle: const Text('Review your security settings'),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () => _showSecurityCheckupDialog(),
              ),
              ListTile(
                title: const Text('Download Security Report'),
                subtitle: const Text('Get a report of your security activity'),
                trailing: const Icon(Icons.download),
                onTap: () => _downloadSecurityReport(),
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
        items: _lockTimeOptions.map((option) {
          return DropdownMenuItem(
            value: option,
            child: Text(option),
          );
        }).toList(),
      ),
    );
  }

  void _showChangePasswordDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Current Password',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'New Password',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Confirm New Password',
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
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Password changed successfully')),
              );
            },
            child: const Text('Change'),
          ),
        ],
      ),
    );
  }

  void _showActiveSessionsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Active Sessions'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.phone_android),
              title: const Text('This device'),
              subtitle: const Text('Last active: Now'),
              trailing: const Text('Current'),
            ),
            ListTile(
              leading: const Icon(Icons.computer),
              title: const Text('Web Browser'),
              subtitle: const Text('Last active: 2 hours ago'),
              trailing: TextButton(
                onPressed: () {},
                child: const Text('Revoke'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showSecurityCheckupDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Security Checkup'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.check_circle, color: Colors.green),
              title: const Text('Password strength'),
              subtitle: const Text('Strong'),
            ),
            ListTile(
              leading: Icon(Icons.check_circle, color: Colors.green),
              title: const Text('Two-step verification'),
              subtitle: Text(_twoStepVerification ? 'Enabled' : 'Disabled'),
            ),
            ListTile(
              leading: Icon(Icons.check_circle, color: Colors.green),
              title: const Text('App lock'),
              subtitle: Text(_fingerprintLock ? 'Enabled' : 'Disabled'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _downloadSecurityReport() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Security report downloaded to Downloads folder'),
        duration: Duration(seconds: 2),
      ),
    );
  }
}
