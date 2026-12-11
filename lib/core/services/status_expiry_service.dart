import 'dart:async';
import 'package:chattyapp/features/status/domain/repositories/status_repository.dart';

import 'app_logging_service.dart';

class StatusExpiryService {
  final StatusRepository _statusRepository;
  Timer? _cleanupTimer;

  static const Duration CLEANUP_INTERVAL = Duration(hours: 1);
  static const Duration STATUS_TTL = Duration(hours: 24);

  StatusExpiryService(this._statusRepository);

  /// Start the expiry service
  void start() {
    _cleanupTimer?.cancel();
    _cleanupTimer = Timer.periodic(CLEANUP_INTERVAL, (_) => _performCleanup());

    // Run initial cleanup
    _performCleanup();
  }

  /// Stop the expiry service
  void stop() {
    _cleanupTimer?.cancel();
    _cleanupTimer = null;
  }

  /// Perform cleanup of expired statuses
  Future<void> _performCleanup() async {
    try {
      final expiredIds = await _statusRepository.cleanExpiredStatuses();
      if (expiredIds.isNotEmpty) {
        AppLogging.logInfo('Cleaned up ${expiredIds.length} expired statuses');
      }

      // Also cleanup local cache
      await _statusRepository.cleanupLocalCache();
    } catch (e) {
      AppLogging.logError('Error during status cleanup: $e');
    }
  }

  /// Force cleanup now
  Future<void> forceCleanup() async {
    await _performCleanup();
  }

  /// Check if a status is expired
  bool isStatusExpired(DateTime createdAt) {
    return DateTime.now().difference(createdAt) > STATUS_TTL;
  }

  /// Get remaining time for a status
  Duration getRemainingTime(DateTime createdAt) {
    final elapsed = DateTime.now().difference(createdAt);
    final remaining = STATUS_TTL - elapsed;
    return remaining.isNegative ? Duration.zero : remaining;
  }

  /// Format remaining time as string
  String formatRemainingTime(DateTime createdAt) {
    final remaining = getRemainingTime(createdAt);

    if (remaining == Duration.zero) {
      return 'Expired';
    }

    if (remaining.inHours > 0) {
      return '${remaining.inHours}h ${remaining.inMinutes % 60}m';
    } else {
      return '${remaining.inMinutes}m';
    }
  }

  void dispose() {
    stop();
  }
}
