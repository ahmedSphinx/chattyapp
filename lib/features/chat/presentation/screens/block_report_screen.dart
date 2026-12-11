import 'package:chattyapp/core/constants/app_spacing.dart';
import 'package:chattyapp/core/constants/app_text_styles.dart';
import 'package:chattyapp/core/theme/app_colors.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class BlockReportScreen extends StatefulWidget {
  final String userId;
  final String userName;

  const BlockReportScreen({
    super.key,
    required this.userId,
    required this.userName,
  });

  @override
  State<BlockReportScreen> createState() => _BlockReportScreenState();
}

class _BlockReportScreenState extends State<BlockReportScreen> {
  bool _isBlocked = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkBlockStatus();
  }

  Future<void> _checkBlockStatus() async {
    final currentUserId = FirebaseAuth.instance.currentUser!.uid;
    final doc = await FirebaseFirestore.instance.collection('users').doc(currentUserId).get();

    final blockedUsers = List<String>.from(doc.data()?['blockedUsers'] ?? []);

    setState(() {
      _isBlocked = blockedUsers.contains(widget.userId);
      _isLoading = false;
    });
  }

  Future<void> _toggleBlock() async {
    final currentUserId = FirebaseAuth.instance.currentUser!.uid;

    if (_isBlocked) {
      // Unblock user
      await FirebaseFirestore.instance.collection('users').doc(currentUserId).update({
        'blockedUsers': FieldValue.arrayRemove([widget.userId])
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${widget.userName} unblocked')),
        );
      }
    } else {
      // Block user
      await FirebaseFirestore.instance.collection('users').doc(currentUserId).update({
        'blockedUsers': FieldValue.arrayUnion([widget.userId])
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${widget.userName} blocked')),
        );
      }
    }

    setState(() {
      _isBlocked = !_isBlocked;
    });
  }

  Future<void> _reportUser(String reason) async {
    final currentUserId = FirebaseAuth.instance.currentUser!.uid;

    await FirebaseFirestore.instance.collection('reports').add({
      'reportedBy': currentUserId,
      'reportedUser': widget.userId,
      'reason': reason,
      'timestamp': FieldValue.serverTimestamp(),
      'status': 'pending',
    });

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Report submitted successfully')),
      );
    }
  }

  void _showReportDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Report User'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Spam'),
              onTap: () {
                Navigator.pop(context);
                _reportUser('Spam');
              },
            ),
            ListTile(
              title: const Text('Inappropriate Content'),
              onTap: () {
                Navigator.pop(context);
                _reportUser('Inappropriate Content');
              },
            ),
            ListTile(
              title: const Text('Harassment'),
              onTap: () {
                Navigator.pop(context);
                _reportUser('Harassment');
              },
            ),
            ListTile(
              title: const Text('Fake Account'),
              onTap: () {
                Navigator.pop(context);
                _reportUser('Fake Account');
              },
            ),
            ListTile(
              title: const Text('Other'),
              onTap: () {
                Navigator.pop(context);
                _reportUser('Other');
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

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Block & Report')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Block & Report'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // User Info
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    child: Text(
                      widget.userName.isNotEmpty ? widget.userName[0].toUpperCase() : '?',
                      style: AppTextStyles.h2,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.userName,
                          style: AppTextStyles.h3,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          _isBlocked ? 'Blocked' : 'Active',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: _isBlocked ? AppColor.error : AppColor.success,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Block/Unblock Section
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    _isBlocked ? Icons.block : Icons.block_outlined,
                    color: AppColor.error,
                  ),
                  title: Text(_isBlocked ? 'Unblock User' : 'Block User'),
                  subtitle: Text(
                    _isBlocked ? 'You won\'t receive messages from this user' : 'Block this user from messaging you',
                  ),
                  trailing: Switch(
                    value: _isBlocked,
                    onChanged: (value) => _toggleBlock(),
                    activeColor: AppColor.error,
                  ),
                ),
                if (_isBlocked)
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColor.error.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, color: AppColor.error, size: 20),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              'This user is blocked. They cannot send you messages.',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColor.error,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.md),

          // Report Section
          Card(
            child: ListTile(
              leading: const Icon(Icons.report, color: AppColor.warning),
              title: const Text('Report User'),
              subtitle: const Text('Report inappropriate behavior'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: _showReportDialog,
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Info Section
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColor.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.info_outline, color: AppColor.primary, size: 20),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'About Blocking',
                      style: AppTextStyles.bodyLarge.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColor.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '• Blocked users cannot send you messages\n'
                  '• They won\'t be notified that you blocked them\n'
                  '• You can unblock them anytime\n'
                  '• Previous messages will remain',
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
