 
import 'package:cached_network_image/cached_network_image.dart';
import 'package:chattyapp/core/theme/app_colors.dart';
import 'package:chattyapp/core/extensions/sizedbox_extensions.dart';
import 'package:chattyapp/features/auth/domain/entities/user.dart' as auth_user;
import 'package:chattyapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:chattyapp/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/routing/routes.dart';
import '../../../../core/services/app_logging_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    try {
      final authBloc = context.read<AuthBloc>();
      AppLogging.logInfo('AuthBloc instance in ProfileScreen initState: $authBloc');
      authBloc.checkAuthStatus();
    } catch (e) {
      AppLogging.logError('Error accessing AuthBloc in ProfileScreen initState: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: AppColor.primary,
        foregroundColor: AppColor.white,
      ),
      body: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) {
          if (state is AuthLoading) {
            return const Center(child: CircularProgressIndicator());
          } else if (state is AuthAuthenticated) {
            final auth_user.User user = state.user;

            return _buildProfileContent(context, user);
          } else if (state is AuthError) {
            return Center(child: Text('Error: ${state.message}'));
          }
          return const Center(child: Text('Please log in to view your profile.'));
        },
      ),
    );
  }

  Widget _buildProfileContent(BuildContext context, auth_user.User user) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      child: Column(
        children: [
          _buildProfileHeader(context, user),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16.0),
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.person, color: AppColor.primary),
                          title: Text('Name', style: theme.textTheme.bodyLarge),
                          subtitle: Text(user.name, style: theme.textTheme.bodyMedium),
                        ),
                        ListTile(
                          leading: const Icon(Icons.phone, color: AppColor.primary),
                          title: Text('Phone Number', style: theme.textTheme.bodyLarge),
                          subtitle: Text(user.phoneNumber, style: theme.textTheme.bodyMedium),
                        ),
                        ListTile(
                          leading: const Icon(Icons.info, color: AppColor.primary),
                          title: Text('About', style: theme.textTheme.bodyLarge),
                          subtitle: Text(user.about ?? 'Hey there! I am using ChattyApp.', style: theme.textTheme.bodyMedium),
                        ),
                      ],
                    ),
                  ),
                ),
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.edit, color: AppColor.accent),
                        title: const Text('Edit Profile'),
                        onTap: () {
                          Navigator.pushNamed(context, Routes.editProfileScreen, arguments: {'user': user});
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.lock, color: AppColor.accent),
                        title: const Text('Change Password'),
                        onTap: () {
                          Navigator.pushNamed(context, Routes.changePasswordScreen);
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.logout, color: Colors.redAccent),
                        title: const Text('Logout'),
                        onTap: () {
                          context.read<AuthBloc>().signOut();
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileHeader(BuildContext context, auth_user.User user) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40.0, horizontal: 16.0),
      decoration: const BoxDecoration(
        color: AppColor.primary,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Column(
        children: [
          /*   */
          CircleAvatar(
            radius: 60,
            backgroundColor: AppColor.white.withValues(alpha: 0.8),
            backgroundImage: user.profilePicUrl != null && user.profilePicUrl!.isNotEmpty ? CachedNetworkImageProvider(user.profilePicUrl!) : null,
            child: user.profilePicUrl == null || user.profilePicUrl!.isEmpty
                ? Icon(
                    Icons.person,
                    size: 60,
                    color: AppColor.primary.withValues(alpha: 0.7),
                  )
                : null,
          ),
          horizontalSpace(16.h),
          Text(
            user.name,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: AppColor.white,
                  fontWeight: FontWeight.bold,
                ),
          ),
          horizontalSpace(4.h),
          Text(
            user.about ?? 'Hey there! I am using ChattyApp.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColor.white.withValues(alpha: 0.8),
                ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
