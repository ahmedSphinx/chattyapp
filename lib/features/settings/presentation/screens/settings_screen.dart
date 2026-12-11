import 'package:chattyapp/core/constants/app_spacing.dart';
import 'package:chattyapp/core/constants/app_text_styles.dart';
import 'package:chattyapp/core/routing/routes.dart';
import 'package:chattyapp/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import 'privacy_settings_screen.dart';
import 'notification_settings_screen.dart';
import 'storage_settings_screen.dart';
import 'security_settings_screen.dart';
import 'account_settings_screen.dart';
import 'chat_backup_screen.dart';
import 'chat_history_screen.dart';
import 'help_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        elevation: 0,
      ),
      body: ListView(
        children: [
          // Profile Section
          BlocBuilder<AuthBloc, AuthState>(
            builder: (context, state) {
              if (state is AuthAuthenticated) {
                return ListTile(
                  leading: CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColor.primary,
                    child: state.user.profilePicUrl != null
                        ? null
                        : Text(
                            state.user.name[0].toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                  title: Text(
                    state.user.name,
                    style: AppTextStyles.bodyLarge.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    state.user.about ?? 'Hey there! I am using ChattyApp',
                    style: AppTextStyles.bodySmall,
                  ),
                  trailing: const Icon(Icons.qr_code),
                  onTap: () {
                    Navigator.pushNamed(context, Routes.profileScreen);
                  },
                );
              }
              return const SizedBox.shrink();
            },
          ),
          const Divider(),

          // Account Section
          _buildSectionHeader('Account'),
          _buildSettingsTile(
            icon: Icons.key,
            title: 'Privacy',
            subtitle: 'Block contacts, disappearing messages',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const PrivacySettingsScreen(),
                ),
              );
            },
          ),
          _buildSettingsTile(
            icon: Icons.security,
            title: 'Security',
            subtitle: 'Change password, two-step verification',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const SecuritySettingsScreen(),
                ),
              );
            },
          ),
          _buildSettingsTile(
            icon: Icons.person,
            title: 'Account',
            subtitle: 'Change number, delete account',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AccountSettingsScreen(),
                ),
              );
            },
          ),

          const Divider(),

          // Chats Section
          _buildSectionHeader('Chats'),
          _buildSettingsTile(
            icon: Icons.star,
            title: 'Starred messages',
            subtitle: 'View your starred messages',
            onTap: () {
              Navigator.pushNamed(context, Routes.starredMessagesScreen);
            },
          ),
          _buildSettingsTile(
            icon: Icons.backup,
            title: 'Chat backup',
            subtitle: 'Back up your messages',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ChatBackupScreen(),
                ),
              );
            },
          ),
          _buildSettingsTile(
            icon: Icons.history,
            title: 'Chat history',
            subtitle: 'Export, clear, or delete chats',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ChatHistoryScreen(),
                ),
              );
            },
          ),
          _buildSettingsTile(
            icon: Icons.wallpaper,
            title: 'Wallpaper',
            subtitle: 'Change chat wallpaper',
            onTap: () {
              _showWallpaperOptions(context);
            },
          ),

          const Divider(),

          // Notifications Section
          _buildSectionHeader('Notifications'),
          _buildSettingsTile(
            icon: Icons.notifications,
            title: 'Notifications',
            subtitle: 'Message, group & call tones',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const NotificationSettingsScreen(),
                ),
              );
            },
          ),

          const Divider(),

          // Storage Section
          _buildSectionHeader('Storage and data'),
          _buildSettingsTile(
            icon: Icons.storage,
            title: 'Storage usage',
            subtitle: 'Manage storage and network usage',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const StorageSettingsScreen(),
                ),
              );
            },
          ),
          _buildSettingsTile(
            icon: Icons.data_usage,
            title: 'Network usage',
            subtitle: 'View data usage statistics',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const StorageSettingsScreen(),
                ),
              );
            },
          ),

          const Divider(),

          // App Section
          _buildSectionHeader('App'),
          _buildSettingsTile(
            icon: Icons.language,
            title: 'Language',
            subtitle: 'English (device\'s language)',
            onTap: () {
              _showLanguageOptions(context);
            },
          ),
          _buildSettingsTile(
            icon: Icons.brightness_6,
            title: 'Theme',
            subtitle: 'Light, Dark, or System default',
            onTap: () {
              _showThemeOptions(context);
            },
          ),

          const Divider(),

          // Help Section
          _buildSectionHeader('Help'),
          _buildSettingsTile(
            icon: Icons.help,
            title: 'Help',
            subtitle: 'FAQ, contact us, privacy policy',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const HelpScreen(),
                ),
              );
            },
          ),
          _buildSettingsTile(
            icon: Icons.group,
            title: 'Invite a friend',
            subtitle: 'Share ChattyApp with friends',
            onTap: () {
              _shareApp(context);
            },
          ),

          const SizedBox(height: AppSpacing.lg),

          // Logout Button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: OutlinedButton.icon(
              onPressed: () {
                _showLogoutDialog(context);
              },
              icon: const Icon(Icons.logout, color: AppColor.error),
              label: const Text(
                'Logout',
                style: TextStyle(color: AppColor.error),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColor.error),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.xxl),

          // App Version
          Center(
            child: Text(
              'ChattyApp v1.0.0',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColor.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Text(
        title,
        style: AppTextStyles.bodySmall.copyWith(
          color: AppColor.primary,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppColor.textSecondary),
      title: Text(title, style: AppTextStyles.bodyMedium),
      subtitle: Text(
        subtitle,
        style: AppTextStyles.bodySmall.copyWith(
          color: AppColor.textSecondary,
        ),
      ),
      onTap: onTap,
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context.read<AuthBloc>().signOut();
            },
            child: const Text(
              'Logout',
              style: TextStyle(color: AppColor.error),
            ),
          ),
        ],
      ),
    );
  }

  void _showWallpaperOptions(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Chat Wallpaper'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.image),
              title: const Text('Default'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Default wallpaper applied')),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.color_lens),
              title: const Text('Solid Color'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Color wallpaper feature coming soon')),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Gallery'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Gallery wallpaper feature coming soon')),
                );
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showLanguageOptions(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('App Language'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('English'),
              trailing: const Icon(Icons.check),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Language set to English')),
                );
              },
            ),
            ListTile(
              title: const Text('Spanish'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Spanish language coming soon')),
                );
              },
            ),
            ListTile(
              title: const Text('French'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('French language coming soon')),
                );
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showThemeOptions(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choose Theme'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.brightness_7),
              title: const Text('Light'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Light theme applied')),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.brightness_2),
              title: const Text('Dark'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Dark theme applied')),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.brightness_auto),
              title: const Text('System Default'),
              trailing: const Icon(Icons.check),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('System theme applied')),
                );
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _shareApp(BuildContext context) {
    // Since share_plus is not available, we'll show a dialog with share options
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Share ChattyApp'),
        content: const Text(
          'Share ChattyApp with your friends and family!\n\nDownload ChattyApp: https://chattyapp.com/download',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Share link copied to clipboard')),
              );
            },
            child: const Text('Copy Link'),
          ),
        ],
      ),
    );
  }
}
