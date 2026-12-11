import 'package:flutter/material.dart';
import 'package:chattyapp/core/constants/app_spacing.dart';
import 'package:chattyapp/core/constants/app_text_styles.dart';
import 'package:chattyapp/core/theme/app_colors.dart';
import '../../../auth/presentation/screens/privacy_policy_screen.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Help'),
        backgroundColor: AppColor.primary,
        foregroundColor: AppColor.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _buildSection(
            'Frequently Asked Questions',
            [
              _buildFAQTile(
                'How do I backup my chats?',
                'Go to Settings > Chats > Chat backup to configure automatic backups.',
              ),
              _buildFAQTile(
                'How do I change my profile picture?',
                'Go to Settings > Profile and tap on your profile picture to change it.',
              ),
              _buildFAQTile(
                'How do I delete a message?',
                'Long press on a message and select delete. You can delete for yourself or everyone.',
              ),
              _buildFAQTile(
                'How do I block someone?',
                'Go to the chat, tap the contact name, and select "Block contact".',
              ),
              _buildFAQTile(
                'How do I enable two-step verification?',
                'Go to Settings > Account > Security > Two-step verification.',
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildSection(
            'Contact Support',
            [
              ListTile(
                leading: const Icon(Icons.email),
                title: const Text('Email Support'),
                subtitle: const Text('support@chattyapp.com'),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () => _contactSupport(context, 'email'),
              ),
              ListTile(
                leading: const Icon(Icons.chat),
                title: const Text('Live Chat'),
                subtitle: const Text('Chat with our support team'),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () => _contactSupport(context, 'chat'),
              ),
              ListTile(
                leading: const Icon(Icons.phone),
                title: const Text('Phone Support'),
                subtitle: const Text('+1 (555) 123-4567'),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () => _contactSupport(context, 'phone'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildSection(
            'Legal',
            [
              ListTile(
                leading: const Icon(Icons.privacy_tip),
                title: const Text('Privacy Policy'),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const PrivacyPolicyScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.description),
                title: const Text('Terms of Service'),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () => _showTermsOfService(context),
              ),
              ListTile(
                leading: const Icon(Icons.gavel),
                title: const Text('Licenses'),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () => _showLicenses(context),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildSection(
            'App Information',
            [
              ListTile(
                leading: const Icon(Icons.info),
                title: const Text('App Version'),
                trailing: const Text('1.0.0'),
              ),
              ListTile(
                leading: const Icon(Icons.update),
                title: const Text('Check for Updates'),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () => _checkForUpdates(context),
              ),
              ListTile(
                leading: const Icon(Icons.bug_report),
                title: const Text('Report a Bug'),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () => _reportBug(context),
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
              children: [
                Icon(Icons.support_agent, size: 48, color: AppColor.primary),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Need More Help?',
                  style: AppTextStyles.bodyLarge.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColor.primary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Our support team is available 24/7 to help you with any questions or issues.',
                  style: AppTextStyles.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.md),
                ElevatedButton(
                  onPressed: () => _contactSupport(context, 'priority'),
                  child: const Text('Contact Support'),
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

  Widget _buildFAQTile(String question, String answer) {
    return ExpansionTile(
      title: Text(question),
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Text(
            answer,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColor.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  void _contactSupport(BuildContext context, String method) {
    String message = '';
    switch (method) {
      case 'email':
        message = 'Opening email client...';
        break;
      case 'chat':
        message = 'Connecting to live chat...';
        break;
      case 'phone':
        message = 'Opening phone dialer...';
        break;
      case 'priority':
        message = 'Creating priority support ticket...';
        break;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _showTermsOfService(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Terms of Service'),
        content: const SingleChildScrollView(
          child: Text(
            'By using ChattyApp, you agree to our terms of service. '
            'These terms govern your use of our messaging platform and services. '
            'Please read them carefully as they contain important information about your rights and obligations.',
          ),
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

  void _showLicenses(BuildContext context) {
    showLicensePage(
      context: context,
      applicationName: 'ChattyApp',
      applicationVersion: '1.0.0',
    );
  }

  void _checkForUpdates(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Check for Updates'),
        content: const Text('You are using the latest version of ChattyApp.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _reportBug(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Report a Bug'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Describe the issue you encountered:'),
            const SizedBox(height: 16),
            TextField(
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Please provide details about the bug...',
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
                const SnackBar(
                  content: Text('Bug report submitted. Thank you!'),
                ),
              );
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }
}
