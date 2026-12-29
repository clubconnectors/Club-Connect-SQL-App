import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/root_screen.dart';
import 'services/app_update_service.dart';
import 'services/push_notifications_manager.dart';
import 'services/sse_service.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

class ClubConnectApp extends StatefulWidget {
  const ClubConnectApp({super.key, this.prefs});

  final SharedPreferences? prefs;

  @override
  State<ClubConnectApp> createState() => _ClubConnectAppState();
}

class _ClubConnectAppState extends State<ClubConnectApp>
    with WidgetsBindingObserver {
  late final AppState _appState = AppState(prefs: widget.prefs);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _appState.bootstrap();
    // Check for compulsory Google Play in-app update on startup
    AppUpdateService.instance.checkForImmediateUpdate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SSEService.instance.disconnect();
    super.dispose();
  }

  DateTime? _lastResumeRefreshTime;
  static const Duration _minResumeRefreshInterval = Duration(minutes: 5);

  /// Manage SSE connection based on app lifecycle.
  /// Disconnects in background (saves battery/server connections),
  /// reconnects when coming to foreground.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Re-check for mandatory update whenever app returns to foreground
    if (state == AppLifecycleState.resumed) {
      AppUpdateService.instance.checkForImmediateUpdate();
    }

    final token = _appState.currentToken;
    if (token == null) return;

    switch (state) {
      case AppLifecycleState.resumed:
        // App came back to foreground — reconnect SSE and refresh data if cooldown elapsed
        SSEService.instance.connect(_appState, token);
        final now = DateTime.now();
        if (_lastResumeRefreshTime == null ||
            now.difference(_lastResumeRefreshTime!) >= _minResumeRefreshInterval) {
          _lastResumeRefreshTime = now;
          _appState.refreshAll();
        }
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        // App going to background — disconnect SSE to save resources
        SSEService.instance.disconnect();
        break;
      case AppLifecycleState.inactive:
        // Transitional state — do nothing
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Club Connect',
      scaffoldMessengerKey: scaffoldMessengerKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      builder: (context, child) {
        final screenWidth = MediaQuery.of(context).size.width;
        final baseTheme = Theme.of(context);
        
        double scale(double baseSize) {
          final s = screenWidth / 375.0;
          return baseSize * s.clamp(0.85, 1.25);
        }
        
        return Theme(
          data: baseTheme.copyWith(
            textTheme: baseTheme.textTheme.copyWith(
              displaySmall: baseTheme.textTheme.displaySmall?.copyWith(fontSize: scale(34)),
              headlineMedium: baseTheme.textTheme.headlineMedium?.copyWith(fontSize: scale(26)),
              titleLarge: baseTheme.textTheme.titleLarge?.copyWith(fontSize: scale(20)),
              titleMedium: baseTheme.textTheme.titleMedium?.copyWith(fontSize: scale(16)),
              bodyLarge: baseTheme.textTheme.bodyLarge?.copyWith(fontSize: scale(16)),
              bodyMedium: baseTheme.textTheme.bodyMedium?.copyWith(fontSize: scale(14)),
              bodySmall: baseTheme.textTheme.bodySmall?.copyWith(fontSize: scale(12)),
            ),
          ),
          child: child!,
        );
      },
      home: AnimatedBuilder(
        animation: _appState,
        builder: (context, _) => RootScreen(appState: _appState),
      ),
    );
  }
}
