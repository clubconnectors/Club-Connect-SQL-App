import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';

class AppUpdateService {
  AppUpdateService._();
  static final AppUpdateService instance = AppUpdateService._();

  bool _isChecking = false;

  /// Checks for an update on Google Play and triggers an immediate full-screen update if available.
  Future<void> checkForImmediateUpdate() async {
    // In-app updates via Play Core API are only available on Android.
    if (!Platform.isAndroid || _isChecking) return;

    _isChecking = true;
    try {
      final updateInfo = await InAppUpdate.checkForUpdate();

      if (updateInfo.updateAvailability == UpdateAvailability.updateAvailable) {
        if (updateInfo.immediateUpdateAllowed) {
          // Triggers Google Play's blocking, non-dismissible full-screen update UI
          await InAppUpdate.performImmediateUpdate();
        }
      }
    } catch (e) {
      debugPrint('In-app update check failed or not running in Play Store environment: $e');
    } finally {
      _isChecking = false;
    }
  }
}
