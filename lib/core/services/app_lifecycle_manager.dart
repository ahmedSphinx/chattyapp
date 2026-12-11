import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:chattyapp/core/services/media_cleanup_service.dart';
import 'package:chattyapp/core/services/offline_queue_manager.dart';
import 'package:chattyapp/core/services/reaction_cache_service.dart';
import 'package:chattyapp/core/database/local_database_service.dart';

import 'app_logging_service.dart';

/// Manages app lifecycle events and coordinates service cleanup/sync
class AppLifecycleManager with WidgetsBindingObserver {
  final MediaCleanupService _mediaCleanupService;
  final OfflineQueueManager _offlineQueueManager;
  final ReactionCacheService _reactionCacheService;
  final LocalDatabaseService _databaseService;

  Timer? _periodicCleanupTimer;
  bool _isInitialized = false;

  // Configuration
  final Duration cleanupInterval;
  final bool runCleanupOnResume;
  final bool syncOnResume;

  AppLifecycleManager({
    required MediaCleanupService mediaCleanupService,
    required OfflineQueueManager offlineQueueManager,
    required ReactionCacheService reactionCacheService,
    required LocalDatabaseService databaseService,
    this.cleanupInterval = const Duration(hours: 6),
    this.runCleanupOnResume = true,
    this.syncOnResume = true,
  })  : _mediaCleanupService = mediaCleanupService,
        _offlineQueueManager = offlineQueueManager,
        _reactionCacheService = reactionCacheService,
        _databaseService = databaseService;

  /// Initialize the lifecycle manager
  void initialize() {
    if (_isInitialized) return;

    WidgetsBinding.instance.addObserver(this);
    _startPeriodicCleanup();
    _isInitialized = true;

    // Run initial cleanup after a short delay
    Future.delayed(const Duration(seconds: 10), () {
      _runBackgroundCleanup();
    });
  }

  /// Start periodic cleanup timer
  void _startPeriodicCleanup() {
    _periodicCleanupTimer?.cancel();
    _periodicCleanupTimer = Timer.periodic(cleanupInterval, (_) {
      _runBackgroundCleanup();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _onAppResumed();
        break;
      case AppLifecycleState.paused:
        _onAppPaused();
        break;
      case AppLifecycleState.inactive:
        _onAppInactive();
        break;
      case AppLifecycleState.detached:
        _onAppDetached();
        break;
      case AppLifecycleState.hidden:
        // App is hidden but still running
        break;
    }
  }

  /// Called when app comes to foreground
  void _onAppResumed() {
    AppLogging.logInfo('[AppLifecycleManager] App resumed');

    // Sync pending messages
    if (syncOnResume) {
      _offlineQueueManager.processQueue();
    }

    // Run cleanup if needed
    if (runCleanupOnResume) {
      _runBackgroundCleanup();
    }
  }

  /// Called when app goes to background
  void _onAppPaused() {
    AppLogging.logInfo('[AppLifecycleManager] App paused');

    // Flush any pending reaction updates
    _reactionCacheService.dispose();
  }

  /// Called when app is inactive (e.g., phone call)
  void _onAppInactive() {
    AppLogging.logInfo('[AppLifecycleManager] App inactive');
  }

  /// Called when app is about to be terminated
  void _onAppDetached() {
    AppLogging.logInfo('[AppLifecycleManager] App detached');
    dispose();
  }

  /// Run background cleanup tasks
  Future<void> _runBackgroundCleanup() async {
    try {
      AppLogging.logInfo('[AppLifecycleManager] Running background cleanup...');

      // 1. Clean up old messages from local DB
      final deletedMessages = await _databaseService.cleanupOldMessages();
      if (deletedMessages > 0) {
        AppLogging.logInfo('[AppLifecycleManager] Cleaned up $deletedMessages old messages');
      }

      // 2. Clean up media files
      final cleanupResult = await _mediaCleanupService.runFullCleanup();
      AppLogging.logInfo('[AppLifecycleManager] Media cleanup: $cleanupResult');

      // 3. Get cache stats for monitoring
      final stats = await _mediaCleanupService.getCacheStats();
      AppLogging.logInfo('[AppLifecycleManager] Cache stats: ${stats['totalSizeFormatted']} (${stats['usagePercent']}% of limit)');
    } catch (e) {
      AppLogging.logError('[AppLifecycleManager] Cleanup error: $e');
    }
  }

  /// Force run cleanup (can be called from settings)
  Future<CleanupResult> forceCleanup() async {
    return await _mediaCleanupService.runFullCleanup();
  }

  /// Get current cache statistics
  Future<Map<String, dynamic>> getCacheStats() async {
    return await _mediaCleanupService.getCacheStats();
  }

  /// Get pending sync count
  Future<int> getPendingSyncCount() async {
    return await _offlineQueueManager.getPendingCount();
  }

  /// Dispose resources
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _periodicCleanupTimer?.cancel();
    _offlineQueueManager.dispose();
    _reactionCacheService.dispose();
    _isInitialized = false;
  }
}
