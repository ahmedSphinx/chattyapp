import 'package:flutter/material.dart';
import 'package:chattyapp/features/status/domain/entities/status_collection.dart';

class MyStatusCard extends StatelessWidget {
  final StatusCollection? ownStatus;
  final VoidCallback onTap;

  const MyStatusCard({
    super.key,
    this.ownStatus,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey[300]!),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            // Profile picture with add icon
            Stack(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundImage: ownStatus?.userProfilePic != null ? NetworkImage(ownStatus!.userProfilePic!) : null,
                  child: ownStatus?.userProfilePic == null ? const Icon(Icons.person, size: 24) : null,
                ),
                if (ownStatus == null || ownStatus!.items.isEmpty)
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: Theme.of(context).primaryColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(
                        Icons.add,
                        size: 12,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(width: 16),

            // Status info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'My status',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    ownStatus?.items.isNotEmpty == true ? 'Tap to view or add to status' : 'Tap to add status update',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),

            // Camera icon
            Icon(
              Icons.camera_alt_outlined,
              color: Colors.grey[600],
            ),
          ],
        ),
      ),
    );
  }
}
