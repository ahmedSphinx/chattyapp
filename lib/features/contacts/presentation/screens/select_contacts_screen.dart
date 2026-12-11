import 'package:chattyapp/features/contacts/presentation/bloc/contacts_bloc.dart';
import 'package:chattyapp/features/contacts/presentation/bloc/contacts_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/routing/routes.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/services/app_logging_service.dart';

class SelectContactsScreen extends StatefulWidget {
  const SelectContactsScreen({super.key});

  static const String routeName = '/select-contacts';

  @override
  State<SelectContactsScreen> createState() => _SelectContactsScreenState();
}

class _SelectContactsScreenState extends State<SelectContactsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<ContactsBloc>().getContacts();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select contact'),
        actions: [
          IconButton(icon: const Icon(Icons.search), onPressed: () {}),
          IconButton(icon: const Icon(Icons.more_vert), onPressed: () {}),
        ],
      ),
      body: BlocBuilder<ContactsBloc, ContactsState>(
        builder: (context, state) {
          if (state is ContactsLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is ContactsError) {
            return Center(child: Text(state.message));
          }
          if (state is ContactsLoaded) {
            return ListView.builder(
              itemCount: state.contacts.length,
              itemBuilder: (context, index) {
                final contact = state.contacts[index];
                final displayName = contact.displayName ?? 'Unknown';
                final hasPhone = contact.phones != null && contact.phones!.isNotEmpty;
                final phoneNumber = hasPhone ? (contact.phones!.first.value ?? '') : '';

                return ListTile(
                  leading: CircleAvatar(
                    child: Text(displayName.isNotEmpty ? displayName[0].toUpperCase() : '?'),
                  ),
                  title: Text(displayName),
                  subtitle: Text(phoneNumber.isNotEmpty ? phoneNumber : 'No phone number'),
                  onTap: () async {
                    try {
                      // Validate phone number exists
                      if (contact.phones == null || contact.phones!.isEmpty) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Contact has no phone number')),
                        );
                        return;
                      }

                      final currentUserId = FirebaseAuth.instance.currentUser?.uid;
                      if (currentUserId == null) return;

                      final phone = contact.phones!.first.value;
                      if (phone == null || phone.isEmpty) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Invalid phone number')),
                        );
                        return;
                      }

                      // Query for user with this phone number
                      final userQuery = await FirebaseFirestore.instance.collection('users').where('phoneNumber', isEqualTo: phone).get();

                      if (!mounted) return;

                      if (userQuery.docs.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('This contact is not using ChattyApp'),
                          ),
                        );
                        return;
                      }

                      final receiver = userQuery.docs.first.data();
                      final receiverId = receiver['uid'] as String?;

                      if (receiverId == null) return;

                      // Check if it's the same user
                      if (receiverId == currentUserId) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('You cannot chat with yourself')),
                        );
                        return;
                      }

                      // Navigate to chat screen directly without sending a message
                      Navigator.pushNamed(context, Routes.chatScreen, arguments: {
                        'receiverId': receiverId,
                        'receiverName': receiver['name'] ?? contact.displayName ?? 'Unknown',
                        'receiverProfilePic': receiver['profilePicUrl'] ?? '',
                      });
                    } catch (e) {
                      AppLogging.logError('Error selecting contact: $e');
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error: ${e.toString()}')),
                      );
                    }
                  },
                );
              },
            );
          }
          return const Center(child: Text('No contacts found.'));
        },
      ),
    );
  }
}
