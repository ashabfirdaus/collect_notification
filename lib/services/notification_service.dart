import 'dart:async';
import 'dart:convert';
import 'package:flutter/widgets.dart'; // For AppLifecycleState
import 'package:flutter_notification_listener/flutter_notification_listener.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/notification_data.dart';

class NotificationService {
  static NotificationService? _instance;
  static NotificationService get instance =>
      _instance ??= NotificationService._();

  NotificationService._();

  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final StreamController<List<NotificationData>> _notificationController =
      StreamController<List<NotificationData>>.broadcast();

  List<NotificationData> _notifications = [];
  bool _isListening = false;
  StreamSubscription? _subscription;

  // Getters
  bool get isListening => _isListening;
  Stream<List<NotificationData>> get notificationStream =>
      _notificationController.stream;
  List<NotificationData> get notifications => List.unmodifiable(_notifications);

  // Initialize the service
  Future<void> initialize() async {
    print('=== SERVICE INIT START ===');
    print(
        '[Service1] Initializing NotificationService at ${DateTime.now()}...');

    print('[Service2] About to load stored notifications...');
    // Load stored notifications first
    await _loadStoredNotifications();
    print(
        '[Service3] Stored notifications loaded: ${_notifications.length} items ✓');

    // Force emit initial data to stream - THIS IS CRUCIAL
    print(
        '[Service4] Updating stream with ${_notifications.length} notifications');
    if (!_notificationController.isClosed) {
      _notificationController.add(_notifications);
      print('[Service5] Stream updated ✓');
    } else {
      print('[Service_ERROR] Stream is already closed!');
    }

    // Small delay to ensure stream subscribers receive the data
    print('[Service6] Waiting 100ms for stream subscribers...');
    await Future.delayed(const Duration(milliseconds: 100));
    print('[Service7] Delay completed ✓');

    // Check and cleanup any existing listener state
    print('[Service8] About to cleanup previous state...');
    await _cleanupPreviousState();
    print('[Service9] Cleanup completed ✓');

    // Enable auto-start to allow background recording
    print('[Service10] About to check auto-start setting...');
    await _checkAutoStart();
    print('[Service11] Auto-start check completed ✓');

    print('=== SERVICE INIT COMPLETE ===');
    print('[ServiceOK] NotificationService initialized successfully');
  }

  // Cleanup any previous listener state
  Future<void> _cleanupPreviousState() async {
    try {
      // Ensure any previous service is stopped
      if (_isListening) {
        await stopListening();
      }

      // Small delay to allow cleanup
      await Future.delayed(const Duration(milliseconds: 300));
    } catch (e) {
      print('Error during cleanup: $e');
    }
  }

  Future<void> _checkAutoStart() async {
    try {
      final shouldAutoStart = await _storage.read(key: 'auto_start_enabled');
      if (shouldAutoStart == 'true') {
        print('Auto-start is enabled, will check permission later');
        // Don't check permission here during initialization to avoid hanging
        // This will be handled by the UI layer after initialization
      }
    } catch (e) {
      print('Error checking auto-start setting: $e');
    }
  }

  Future<void> setAutoStart(bool enabled) async {
    await _storage.write(key: 'auto_start_enabled', value: enabled.toString());
  }

  // Get auto-start setting without checking permission
  Future<bool> getAutoStartEnabled() async {
    try {
      final shouldAutoStart = await _storage.read(key: 'auto_start_enabled');
      return shouldAutoStart == 'true';
    } catch (e) {
      return false;
    }
  }

  // Completely stop background recording
  Future<void> stopBackgroundRecording() async {
    await stopListening();
    await setAutoStart(false);
  }

  // Check if notification access permission is granted
  Future<bool> isNotificationAccessGranted() async {
    try {
      print('=== PERMISSION CHECK START ===');
      print('[Perm1] Checking notification permission at ${DateTime.now()}');

      print('[Perm2] About to call NotificationsListener.initialize()...');
      // Initialize with timeout
      await NotificationsListener.initialize().timeout(
        const Duration(seconds: 3),
        onTimeout: () {
          print('[Perm_ERROR] NotificationsListener.initialize() TIMED OUT');
          throw TimeoutException(
              'Initialize timed out', const Duration(seconds: 3));
        },
      );
      print('[Perm3] initialize() completed ✓');

      print('[Perm4] Waiting 200ms...');
      await Future.delayed(const Duration(milliseconds: 200));
      print('[Perm5] Delay completed ✓');

      print('[Perm6] About to call NotificationsListener.startService()...');
      // Try to start service to check if permission is granted with timeout
      bool? result = await NotificationsListener.startService().timeout(
        const Duration(seconds: 3),
        onTimeout: () {
          print(
              '[Perm_TIMEOUT] NotificationsListener.startService() TIMED OUT');
          return false;
        },
      );
      print('[Perm7] startService() returned: $result ✓');

      if (result == true) {
        print('[Perm8] Permission GRANTED, stopping service...');
        // Immediately stop to avoid conflicts
        try {
          await NotificationsListener.stopService().timeout(
            const Duration(seconds: 2),
            onTimeout: () {
              print('[Perm9] Stop service timed out, continuing anyway');
              return null; // Return null for timeout
            },
          );
          print('[Perm10] stopService() completed ✓');
        } catch (e) {
          print('[Perm_CATCH] Error stopping service: $e');
        }
        await Future.delayed(const Duration(milliseconds: 100));
        print('=== PERMISSION CHECK COMPLETE (GRANTED) ===');
        return true;
      }

      print('=== PERMISSION CHECK COMPLETE (DENIED) ===');
      return false;
    } catch (e) {
      print('=== PERMISSION CHECK ERROR ===');
      print('[Perm_ERROR] Error checking notification permission: $e');
      return false;
    }
  }

  // Test if permission is actually working by attempting to start service
  Future<bool> testNotificationPermission() async {
    try {
      await NotificationsListener.initialize();
      await Future.delayed(const Duration(milliseconds: 300));

      // Try to start service to check if permission is granted
      bool? result = await NotificationsListener.startService();

      if (result == true) {
        await NotificationsListener.stopService();
        await Future.delayed(const Duration(milliseconds: 100));
        return true;
      }

      return false;
    } catch (e) {
      print('Error testing notification permission: $e');
      return false;
    }
  }

  // Request notification access permission
  Future<bool> requestNotificationAccess() async {
    try {
      await NotificationsListener.openPermissionSettings();
      // Give some time for user to grant permission
      await Future.delayed(const Duration(seconds: 2));
      return true;
    } catch (e) {
      return false;
    }
  }

  // Start listening for notifications
  Future<void> startListening() async {
    if (_isListening) return;

    try {
      print('Starting notification listener...');

      // First, ensure any previous service is properly stopped
      await _ensureServiceStopped();

      // Initialize the listener with retry
      await _initializeWithRetry();

      // Start the service with retry
      bool started = await _startServiceWithRetry();

      if (started) {
        // Get receive port with retry mechanism
        final receivePort = await _getReceivePortWithRetry();

        if (receivePort != null) {
          _subscription = receivePort.listen(
            (evt) => _onNotificationReceived(evt),
            onError: (error) {
              print('Receive port error: $error');
              // Try to restart on error
              Future.delayed(const Duration(seconds: 2), () {
                if (_isListening) {
                  _restartListening();
                }
              });
            },
          );
          _isListening = true;
          print('Notification listener started successfully');

          // Enable auto-start for future app launches
          await setAutoStart(true);
        } else {
          throw Exception('Failed to get receive port after retries');
        }
      } else {
        throw Exception(
            'Failed to start notification service. Check if permission is granted.');
      }
    } catch (e) {
      print('Error starting notification listener: $e');
      _isListening = false;
      // If it fails, try to open settings
      await NotificationsListener.openPermissionSettings();
      rethrow;
    }
  }

  // Ensure service is properly stopped
  Future<void> _ensureServiceStopped() async {
    try {
      await _subscription?.cancel();
      _subscription = null;
      await NotificationsListener.stopService();
      await Future.delayed(const Duration(milliseconds: 500));
    } catch (e) {
      print('Error stopping service: $e');
    }
  }

  // Initialize listener with retry
  Future<void> _initializeWithRetry({int maxRetries = 3}) async {
    for (int i = 0; i < maxRetries; i++) {
      try {
        await NotificationsListener.initialize();
        return;
      } catch (e) {
        print('Initialize attempt ${i + 1} failed: $e');
        if (i == maxRetries - 1) rethrow;
        await Future.delayed(Duration(milliseconds: 500 * (i + 1)));
      }
    }
  }

  // Start service with retry
  Future<bool> _startServiceWithRetry({int maxRetries = 3}) async {
    for (int i = 0; i < maxRetries; i++) {
      try {
        bool? result = await NotificationsListener.startService();
        if (result == true) {
          return true;
        }
        print('Start service attempt ${i + 1} returned: $result');
      } catch (e) {
        print('Start service attempt ${i + 1} failed: $e');
      }

      if (i < maxRetries - 1) {
        await Future.delayed(Duration(milliseconds: 1000 * (i + 1)));
      }
    }
    return false;
  }

  // Get receive port with retry
  Future<dynamic> _getReceivePortWithRetry({int maxRetries = 5}) async {
    for (int i = 0; i < maxRetries; i++) {
      try {
        final receivePort = NotificationsListener.receivePort;
        if (receivePort != null) {
          print('Receive port obtained on attempt ${i + 1}');
          return receivePort;
        }
        print('Receive port is null on attempt ${i + 1}, retrying...');
      } catch (e) {
        print('Get receive port attempt ${i + 1} failed: $e');
      }

      if (i < maxRetries - 1) {
        await Future.delayed(Duration(milliseconds: 500 * (i + 1)));
      }
    }
    return null;
  }

  // Restart listening (for error recovery)
  Future<void> _restartListening() async {
    print('Restarting notification listener...');
    await stopListening();
    await Future.delayed(const Duration(seconds: 1));
    try {
      await startListening();
    } catch (e) {
      print('Failed to restart listener: $e');
    }
  }

  // Stop listening for notifications
  Future<void> stopListening() async {
    if (!_isListening) return;

    try {
      print('Stopping notification listener...');
      await _subscription?.cancel();
      _subscription = null;
      await NotificationsListener.stopService();
      _isListening = false;
      print('Notification listener stopped');

      // Keep auto-start enabled for background recording
      // User can disable it manually if needed
      // await setAutoStart(false);
    } catch (e) {
      print('Error stopping notification listener: $e');
    }
  }

  // Handle received notifications
  void _onNotificationReceived(NotificationEvent evt) async {
    try {
      print(evt.packageName);
      if (evt.packageName == 'com.scma.hris') {
        final notificationData = NotificationData(
          id: evt.id?.toString() ??
              DateTime.now().millisecondsSinceEpoch.toString(),
          packageName: evt.packageName,
          title: evt.title,
          text: evt.text,
          subText: null, // Not available in this version
          summaryText: null, // Not available in this version
          bigText: null, // Not available in this version
          appName: await _getAppName(evt.packageName),
          timestamp: DateTime.now(),
          isOngoing: false, // Not available in this version
          isClearable: true, // Not available in this version
          category: null, // Not available in this version
          priority: null, // Not available in this version
          channelId: evt.channelId,
          groupKey: null, // Not available in this version
        );

        // Add to list (newest first)
        _notifications.insert(0, notificationData);

        // Keep only last 1000 notifications to prevent memory issues
        if (_notifications.length > 1000) {
          _notifications = _notifications.take(1000).toList();
        }

        // Save and notify listeners
        await _saveNotifications();
        _notificationController.add(_notifications);
      }
    } catch (e) {
      print('Error handling notification: $e');
    }
  }

  // Get app name from package name (simplified version)
  Future<String?> _getAppName(String? packageName) async {
    if (packageName == null) return null;

    // Create a more readable app name from package name
    final parts = packageName.split('.');
    if (parts.isNotEmpty) {
      String appName = parts.last;
      // Capitalize first letter and replace common patterns
      appName = appName.replaceAllMapped(RegExp(r'[a-z][A-Z]'),
          (match) => '${match.group(0)![0]} ${match.group(0)![1]}');
      return appName[0].toUpperCase() + appName.substring(1);
    }
    return packageName;
  }

  // Clear all notifications
  Future<void> clearAllNotifications() async {
    _notifications.clear();
    await _saveNotifications();
    _notificationController.add(_notifications);
  }

  // Delete specific notification
  Future<void> deleteNotification(String id) async {
    _notifications.removeWhere((notification) => notification.id == id);
    await _saveNotifications();
    _notificationController.add(_notifications);
  }

  // Get filtered notifications by package name
  List<NotificationData> getNotificationsByPackage(String packageName) {
    return _notifications.where((n) => n.packageName == packageName).toList();
  }

  // Get unique package names
  Set<String> getUniquePackageNames() {
    return _notifications
        .where((n) => n.packageName != null)
        .map((n) => n.packageName!)
        .toSet();
  }

  // Save notifications to secure storage
  Future<void> _saveNotifications() async {
    try {
      final jsonList = _notifications.map((n) => n.toJson()).toList();
      final jsonString = jsonEncode(jsonList);
      print(
          'Saving ${_notifications.length} notifications (${jsonString.length} chars)');
      await _storage.write(key: 'notifications', value: jsonString);
      print('Notifications saved successfully');
    } catch (e) {
      print('Error saving notifications: $e');
    }
  }

  // Load notifications from secure storage
  Future<void> _loadStoredNotifications() async {
    try {
      print('Loading stored notifications...');
      final jsonString = await _storage.read(key: 'notifications');
      print('Raw JSON string length: ${jsonString?.length ?? 0}');

      if (jsonString != null && jsonString.isNotEmpty) {
        final jsonList = jsonDecode(jsonString) as List<dynamic>;
        print('Decoded JSON list length: ${jsonList.length}');

        _notifications = jsonList
            .map((json) {
              try {
                return NotificationData.fromJson(json);
              } catch (parseError) {
                print('Error parsing notification: $parseError');
                print('Problematic JSON: $json');
                return null;
              }
            })
            .where((notification) => notification != null)
            .cast<NotificationData>()
            .toList();

        print('Successfully loaded ${_notifications.length} notifications');
      } else {
        print('No stored notifications found');
        _notifications = [];
      }
    } catch (e) {
      print('Error loading stored notifications: $e');
      _notifications = [];
    }
  }

  // Export notifications as JSON
  Future<String> exportNotificationsAsJson() async {
    final jsonList = _notifications.map((n) => n.toJson()).toList();
    return jsonEncode(jsonList);
  }

  // Test storage functionality
  Future<bool> testStorageFunctionality() async {
    try {
      // Save current count
      await _storage.write(key: 'test_key', value: 'test_value');

      // Read it back
      final result = await _storage.read(key: 'test_key');

      if (result == 'test_value') {
        await _storage.delete(key: 'test_key'); // Cleanup
        return true;
      } else {
        return false;
      }
    } catch (e) {
      return false;
    }
  }

  // Force save current notifications
  Future<void> forceSaveNotifications() async {
    await _saveNotifications();
  }

  // Force update stream - useful for debugging
  void forceUpdateStream() {
    if (!_notificationController.isClosed) {
      _notificationController.add(_notifications);
    }
  }

  // Get statistics
  Map<String, dynamic> getStatistics() {
    final total = _notifications.length;
    final packageStats = <String, int>{};

    for (final notification in _notifications) {
      if (notification.packageName != null) {
        packageStats[notification.packageName!] =
            (packageStats[notification.packageName!] ?? 0) + 1;
      }
    }

    final topApps = packageStats.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return {
      'total': total,
      'uniqueApps': packageStats.length,
      'topApps': topApps
          .take(5)
          .map((e) => {
                'package': e.key,
                'count': e.value,
              })
          .toList(),
    };
  }

  // Debug method to check service state
  Map<String, dynamic> getDebugInfo() {
    return {
      'notificationCount': _notifications.length,
      'isListening': _isListening,
      'streamHasListener': _notificationController.hasListener,
      'streamIsClosed': _notificationController.isClosed,
      'firstNotification':
          _notifications.isNotEmpty ? _notifications.first.toJson() : null,
    };
  }

  // Dispose resources
  void dispose() {
    print('Disposing NotificationService...');
    stopListening();
    _notificationController.close();
  }

  // Handle app lifecycle changes
  Future<void> handleAppLifecycleChange(AppLifecycleState state) async {
    print('App lifecycle changed to: $state');

    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        // App going to background - save data but keep listening
        await forceSaveNotifications();
        break;

      case AppLifecycleState.resumed:
        // App came back from background - check if service is still running
        await _checkServiceAfterResume();
        break;

      case AppLifecycleState.inactive:
        // App is inactive but visible
        break;

      case AppLifecycleState.hidden:
        // App is hidden
        break;
    }
  }

  // Check service state after app resume
  Future<void> _checkServiceAfterResume() async {
    try {
      // Small delay to let the system stabilize
      await Future.delayed(const Duration(milliseconds: 500));

      // If we should be listening but aren't, try to restart
      final shouldAutoStart = await _storage.read(key: 'auto_start_enabled');
      if (shouldAutoStart == 'true' && !_isListening) {
        print('Restarting service after app resume...');
        final hasPermission = await isNotificationAccessGranted();
        if (hasPermission) {
          await startListening();
        }
      }
    } catch (e) {
      print('Error checking service after resume: $e');
    }
  }
}
