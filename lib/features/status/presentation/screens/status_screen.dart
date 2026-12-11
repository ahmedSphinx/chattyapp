import 'package:chattyapp/core/routing/routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:chattyapp/features/status/presentation/bloc/status_bloc.dart';
import 'package:chattyapp/features/status/presentation/bloc/status_event.dart';
import 'package:chattyapp/features/status/presentation/bloc/status_state.dart';
import 'package:chattyapp/features/status/presentation/widgets/status_list_item.dart';
import 'package:chattyapp/features/status/presentation/widgets/my_status_card.dart';
import 'package:chattyapp/features/status/presentation/screens/status_viewer_screen.dart';
import 'package:chattyapp/features/status/presentation/screens/create_media_status_screen.dart';
import 'package:chattyapp/features/status/domain/entities/status_item.dart';

class StatusScreen extends StatefulWidget {
  const StatusScreen({super.key});

  @override
  State<StatusScreen> createState() => _StatusScreenState();
}

class _StatusScreenState extends State<StatusScreen> {
  @override
  void initState() {
    super.initState();
    // Load status collections on screen init
    context.read<StatusBloc>().add(LoadStatusCollectionsRequested());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          context.read<StatusBloc>().add(RefreshStatusesRequested());
        },
        child: BlocBuilder<StatusBloc, StatusState>(
          builder: (context, state) {
            return CustomScrollView(
              slivers: [
                // App bar
                SliverAppBar(
                  title: const Text('Status'),
                  floating: true,
                  snap: true,
                  actions: [
                    IconButton(
                      onPressed: () => _showStatusOptions(context),
                      icon: const Icon(Icons.more_vert_rounded),
                    ),
                  ],
                ),

                // My Status section
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'My Status',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        MyStatusCard(
                          ownStatus: state is StatusLoaded ? state.ownStatus : null,
                          onTap: () => _showCreateStatusOptions(context),
                        ),
                      ],
                    ),
                  ),
                ),

                // Recent updates section
                if (state is StatusLoaded && state.collections.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
                      child: Text(
                        'Recent updates',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[600],
                        ),
                      ),
                    ),
                  ),

                  // Status list
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final collection = state.sortedCollections[index];
                        return StatusListItem(
                          collection: collection,
                          onTap: () => _viewStatus(context, collection),
                        );
                      },
                      childCount: state.collections.length,
                    ),
                  ),
                ] else if (state is StatusLoaded) ...[
                  // Empty state
                  SliverFillRemaining(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.camera_alt_outlined,
                            size: 64,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No status updates',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Share your moments with contacts',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ] else if (state is StatusLoading) ...[
                  // Loading state
                  const SliverFillRemaining(
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  ),
                ] else if (state is StatusError) ...[
                  // Error state
                  SliverFillRemaining(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 64,
                            color: Colors.red[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Failed to load statuses',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            state.message,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[500],
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () {
                              context.read<StatusBloc>().add(LoadStatusCollectionsRequested());
                            },
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),

      // Floating action button for creating status
      floatingActionButton: FloatingActionButton(
        heroTag: 'status_camera_fab',
        onPressed: () => _showCreateStatusOptions(context),
        child: const Icon(Icons.camera_alt),
      ),
    );
  }

  void _showStatusOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: const Text('Status Privacy'),
              subtitle: const Text('Control who can see your status'),
              onTap: () {
                Navigator.pop(context);
                _showPrivacySettings(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.visibility_outlined),
              title: const Text('View My Status'),
              subtitle: const Text('Preview your current status'),
              onTap: () {
                Navigator.pop(context);
                _viewMyStatus(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.volume_off_outlined),
              title: const Text('Muted Updates'),
              subtitle: const Text('Manage muted status updates'),
              onTap: () {
                Navigator.pop(context);
                // TODO: Navigate to muted updates screen
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showPrivacySettings(BuildContext context) {
    // TODO: Navigate to status privacy settings
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Status privacy settings coming soon')),
    );
  }

  void _viewMyStatus(BuildContext context) {
    final state = context.read<StatusBloc>().state;
    if (state is StatusLoaded && state.ownStatus != null && state.ownStatus!.items.isNotEmpty) {
      Navigator.pushNamed(
        context,
        Routes.previewUserStatus,
        arguments: {'statusItem': state.ownStatus!.items.first},
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You have no status to view')),
      );
    }
  }

  void _showCreateStatusOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.text_fields),
              title: const Text('Text Status'),
              onTap: () {
                Navigator.pop(context);
                _createTextStatus(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Camera'),
              onTap: () {
                Navigator.pop(context);
                _openCamera(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Gallery'),
              onTap: () {
                Navigator.pop(context);
                _openGallery(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _createTextStatus(BuildContext context) {
    Navigator.pushNamed(context, '/create-text-status');
  }

  void _openCamera(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateMediaStatusScreen(
          mediaType: StatusType.image,
        ),
      ),
    );
  }

  void _openGallery(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateMediaStatusScreen(
          mediaType: StatusType.image,
        ),
      ),
    );
  }

  void _viewStatus(BuildContext context, collection) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StatusViewerScreen(
          collection: collection,
          initialIndex: 0,
        ),
      ),
    );
  }
}
