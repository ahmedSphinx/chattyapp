import 'package:chattyapp/core/constants/app_spacing.dart';
import 'package:chattyapp/core/constants/app_text_styles.dart';
import 'package:chattyapp/core/routing/routes.dart';
import 'package:chattyapp/core/theme/app_colors.dart';
import 'package:chattyapp/features/chat/presentation/screens/chats_list_screen.dart';
import 'package:chattyapp/features/status/presentation/screens/status_screen.dart';
import 'package:chattyapp/features/status/presentation/screens/create_media_status_screen.dart';
import 'package:chattyapp/features/status/domain/entities/status_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  static const String routeName = '/home';

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late final TabController _tabController;
  late final AnimationController _fabAnimationController;
  late final Animation<double> _fabScaleAnimation;
  int _currentTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_onTabChanged);

    _fabAnimationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _fabScaleAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _fabAnimationController, curve: Curves.easeInOut),
    );
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) {
      _fabAnimationController.forward().then((_) {
        setState(() {
          _currentTabIndex = _tabController.index;
        });
        _fabAnimationController.reverse();
      });
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _fabAnimationController.dispose();
    super.dispose();
  }

  void _showMoreOptions() {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: AppColor.grey.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              _buildBottomSheetItem(
                icon: Icons.group_add_rounded,
                title: 'New group',
                subtitle: 'Create a group with your contacts',
                onTap: () {
                  Navigator.pop(context);
                },
              ),
              _buildBottomSheetItem(
                icon: Icons.broadcast_on_personal_rounded,
                title: 'New broadcast',
                subtitle: 'Send message to multiple contacts',
                onTap: () {
                  Navigator.pop(context);
                },
              ),
              _buildBottomSheetItem(
                icon: Icons.star_rounded,
                title: 'Starred messages',
                subtitle: 'View your important messages',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, Routes.starredMessagesScreen);
                },
              ),
              _buildBottomSheetItem(
                icon: Icons.settings_rounded,
                title: 'Settings',
                subtitle: 'Privacy, notifications, theme',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, Routes.settingsScreen);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomSheetItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColor.primary.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppColor.primary, size: 22),
      ),
      title: Text(title, style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle, style: AppTextStyles.bodySmall.copyWith(color: AppColor.textSecondary)),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        title: Text(
          'ChattyApp',
          style: AppTextStyles.h3.copyWith(
            color: AppColor.white,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded),
            tooltip: 'Search',
            onPressed: () {
              HapticFeedback.selectionClick();
              Navigator.pushNamed(context, Routes.searchScreen);
            },
          ),
          IconButton(
            icon: const Icon(Icons.camera_alt_rounded),
            tooltip: 'Camera',
            onPressed: () {
              HapticFeedback.selectionClick();
            },
          ),
          IconButton(
            icon: const Icon(Icons.more_vert_rounded),
            tooltip: 'More options',
            onPressed: _showMoreOptions,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: TabBar(
            controller: _tabController,
            indicatorColor: AppColor.white,
            indicatorWeight: 3,
            indicatorSize: TabBarIndicatorSize.label,
            labelStyle: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
              letterSpacing: 1.0,
            ),
            unselectedLabelStyle: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.normal,
              letterSpacing: 0.5,
            ),
            labelColor: AppColor.white,
            unselectedLabelColor: AppColor.white.withOpacity(0.7),
            tabs: const [
              Tab(text: 'CHATS'),
              Tab(text: 'STATUS'),
              Tab(text: 'CALLS'),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        physics: const BouncingScrollPhysics(),
        children: [
          const ChatsListScreen(),
          const StatusScreen(),
          _buildCallsTab(),
        ],
      ),
      floatingActionButton: _buildAnimatedFAB(),
    );
  }

  Widget _buildCallsTab() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColor.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.call_rounded,
              size: 48,
              color: AppColor.primary.withOpacity(0.7),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'No recent calls',
            style: AppTextStyles.h4.copyWith(
              color: AppColor.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Your call history will appear here',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColor.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.pushNamed(context, Routes.selectContactsScreen);
            },
            icon: const Icon(Icons.add_call),
            label: const Text('Start a call'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedFAB() {
    final fabData = _getFabData(_currentTabIndex);

    return ScaleTransition(
      scale: ReverseAnimation(_fabScaleAnimation),
      child: FloatingActionButton.extended(
        heroTag: 'home_fab_${_currentTabIndex}',
        onPressed: () {
          HapticFeedback.mediumImpact();
          _onFabPressed(_currentTabIndex);
        },
        icon: Icon(fabData.icon, color: AppColor.white),
        label: Text(
          fabData.label,
          style: const TextStyle(
            color: AppColor.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        elevation: 4,
        highlightElevation: 8,
      ),
    );
  }

  ({IconData icon, String label}) _getFabData(int tabIndex) {
    switch (tabIndex) {
      case 0:
        return (icon: Icons.chat_rounded, label: 'Chat');
      case 1:
        return (icon: Icons.camera_alt_rounded, label: 'Status');
      case 2:
        return (icon: Icons.add_call, label: 'Call');
      default:
        return (icon: Icons.add, label: 'New');
    }
  }

  void _onFabPressed(int tabIndex) {
    switch (tabIndex) {
      case 0:
        Navigator.pushNamed(context, Routes.selectContactsScreen);
        break;
      case 1:
        _showStatusCreationOptions();
        break;
      case 2:
        Navigator.pushNamed(context, Routes.selectContactsScreen);
        break;
    }
  }

  void _showStatusCreationOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.text_fields, color: Colors.blue[700]),
              ),
              title: const Text('Text Status'),
              subtitle: const Text('Share your thoughts with text'),
              onTap: () {
                Navigator.pop(context);
                _navigateToTextStatusCreation();
              },
            ),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.camera_alt, color: Colors.green[700]),
              ),
              title: const Text('Camera'),
              subtitle: const Text('Take a photo or video'),
              onTap: () {
                Navigator.pop(context);
                _openCamera();
              },
            ),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.purple[50],
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.photo_library, color: Colors.purple[700]),
              ),
              title: const Text('Gallery'),
              subtitle: const Text('Choose from your photos'),
              onTap: () {
                Navigator.pop(context);
                _openGallery();
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _navigateToTextStatusCreation() {
    Navigator.pushNamed(context, Routes.createTextStatusScreen);
  }

  void _openCamera() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateMediaStatusScreen(
          mediaType: StatusType.image, // Default to image, user can switch to video
        ),
      ),
    );
  }

  void _openGallery() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateMediaStatusScreen(
          mediaType: StatusType.image, // Default to image, user can pick video too
        ),
      ),
    );
  }
}
