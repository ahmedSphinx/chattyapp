import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:chattyapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:chattyapp/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/services/app_logging_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/user.dart' as auth_user;

class EditProfileScreen extends StatefulWidget {
  final auth_user.User user; // Added user as a required parameter
  const EditProfileScreen({super.key, required this.user});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _aboutController;
  File? _selectedImage;
  late auth_user.User _currentUser; // Now it's always non-null
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _currentUser = widget.user; // Initialize from widget.user
    _nameController = TextEditingController(text: _currentUser.name);
    _aboutController = TextEditingController(text: _currentUser.about);
    AppLogging.logInfo('[EditProfileScreen] initState - User: ${_currentUser.name}'); // Log user name
  }

  @override
  void dispose() {
    _nameController.dispose();
    _aboutController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(source: ImageSource.gallery);

      if (pickedFile != null) {
        setState(() {
          _selectedImage = File(pickedFile.path);
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to pick image: ${e.toString()}')),
      );
    }
  }

  void _saveProfile() async {
    AppLogging.logInfo('[_saveProfile] called. _isLoading: $_isLoading');
    if (_formKey.currentState!.validate()) {
      AppLogging.logInfo('[_saveProfile] Form is valid.');
      setState(() {
        _isLoading = true;
      });
      try {
        final authBloc = context.read<AuthBloc>();
        AppLogging.logInfo('[_saveProfile] AuthBloc instance: $authBloc');
        AppLogging.logInfo('[_saveProfile] _currentUser: $_currentUser'); // _currentUser is guaranteed non-null
        await authBloc.updateUserProfile(
          name: _nameController.text.trim(),
          about: _aboutController.text.trim(),
          profilePicFile: _selectedImage,
        );
        AppLogging.logInfo('[_saveProfile] updateUserProfile completed.');
      } catch (e) {
        AppLogging.logError('[_saveProfile] Error during updateUserProfile: $e');
      } finally {
        setState(() {
          _isLoading = false;
        });
        AppLogging.logInfo('[_saveProfile] _isLoading set to false. Final _isLoading: $_isLoading');
      }
    } else {
      AppLogging.logInfo('[_saveProfile] Form is NOT valid.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth_user.User displayUser = _currentUser; // Now guaranteed non-null

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        backgroundColor: AppColor.primary,
        foregroundColor: AppColor.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _isLoading ? null : _saveProfile,
          ),
        ],
      ),
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          AppLogging.logInfo('[BlocListener] Received state: ${state.runtimeType}');
          if (state is AuthError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error updating profile: ${state.message}')),
            );
          } else if (state is AuthAuthenticated) {
            _currentUser = state.user;
            _nameController.text = _currentUser.name;
            _aboutController.text = _currentUser.about ?? '';

            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Profile updated successfully!')),
            );
            Navigator.pop(context);
          }
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                GestureDetector(
                  onTap: _pickImage,
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 80,
                        backgroundColor: AppColor.primary.withValues(alpha: 0.2),
                        backgroundImage: _selectedImage != null
                            ? FileImage(_selectedImage!)
                            : (displayUser.profilePicUrl != null && displayUser.profilePicUrl!.isNotEmpty ? CachedNetworkImageProvider(displayUser.profilePicUrl!) : null) as ImageProvider?,
                        child: _selectedImage == null && (displayUser.profilePicUrl == null || displayUser.profilePicUrl!.isEmpty)
                            ? Icon(
                                Icons.person,
                                size: 80,
                                color: AppColor.primary.withValues(alpha: 0.7),
                              )
                            : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: CircleAvatar(
                          backgroundColor: AppColor.accent,
                          radius: 24,
                          child: Icon(
                            Icons.camera_alt,
                            color: AppColor.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 32.h),
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: 'Name',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    prefixIcon: const Icon(Icons.person, color: AppColor.primary),
                    filled: true,
                    fillColor: AppColor.background,
                    contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 10),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your name';
                    }
                    return null;
                  },
                ),
                SizedBox(height: 16.h),
                TextFormField(
                  controller: _aboutController,
                  decoration: InputDecoration(
                    labelText: 'About',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    prefixIcon: const Icon(Icons.info_outline, color: AppColor.primary),
                    filled: true,
                    fillColor: AppColor.background,
                    contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 10),
                  ),
                  maxLines: 3,
                ),
                SizedBox(height: 32.h),
                ElevatedButton(
                  onPressed: _isLoading ? null : _saveProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primary,
                    foregroundColor: AppColor.white,
                    padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading ? const CircularProgressIndicator(color: AppColor.white) : const Text('Save Changes', style: TextStyle(fontSize: 18)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
