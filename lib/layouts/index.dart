import 'dart:async';
import 'package:flutter/material.dart';
import '../services/notification_service.dart';
import '../models/notification_data.dart';

class CollectNotif extends StatefulWidget {
  const CollectNotif({super.key});

  @override
  State<CollectNotif> createState() => _CollectNotifState();
}

class _CollectNotifState extends State<CollectNotif>
    with WidgetsBindingObserver {
  final NotificationService _notificationService = NotificationService.instance;
  bool _isInitialized = false;
  bool _hasPermission = false;
  String _loadingMessage = 'Initializing...';

  @override
  void initState() {
    super.initState();
    print('=== INITSTATE START ===');
    WidgetsBinding.instance.addObserver(this);
    _initializeApp();

    // Failsafe: Force end loading after 15 seconds
    print('UI: Failsafe timer will trigger in 15 seconds');
    Timer(const Duration(seconds: 15), () {
      print('=== FAILSAFE TIMER FIRED ===');
      print('UI: Failsafe timer triggered at ${DateTime.now()}');
      print('UI: _isInitialized: $_isInitialized, mounted: $mounted');

      if (!_isInitialized && mounted) {
        print('UI: Failsafe activating - forcing end of loading');
        setState(() {
          _isInitialized = true;
          _hasPermission = false;
        });
        print('UI: setState completed');

        _showMessage(
            'Initialization took too long. App is ready for manual use.');
      } else {
        if (_isInitialized) {
          print('UI: Failsafe skipped - already initialized');
        }
        if (!mounted) {
          print('UI: Failsafe skipped - widget not mounted');
        }
      }
    });
    print('=== INITSTATE COMPLETE ===');
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    // Pass lifecycle changes to the notification service for better handling
    _notificationService.handleAppLifecycleChange(state);
  }

  Future<void> _initializeApp() async {
    print('=== UI INIT START ===');
    print('UI: Starting app initialization at ${DateTime.now()}');

    try {
      print('UI[1]: About to call initialize()...');

      // Add timeout untuk prevent hanging
      await _notificationService.initialize().timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          print('UI[ERROR]: Service initialization TIMED OUT');
          throw TimeoutException(
              'Service initialization timed out', const Duration(seconds: 10));
        },
      );

      print('UI[2]: Service initialized successfully ✓');
      print('UI[3]: Skipping permission check and auto-start for faster test');
      _hasPermission = false;

      print('UI[4]: About to setState(_isInitialized = true)...');
      setState(() {
        print('SETSTATE[CALLBACK]: Setting _isInitialized = true');
        _isInitialized = true;
      });
      print('UI[5]: setState completed, _isInitialized = true ✓');
      print('=== UI INIT COMPLETE ===');
    } catch (e) {
      print('=== UI INIT ERROR ===');
      print('UI: Exception caught: $e');

      print('UI: Setting _isInitialized = true in catch block');
      setState(() {
        print(
            'SETSTATE[CATCH]: Setting _isInitialized = true from error handler');
        _isInitialized = true;
        _hasPermission = false;
      });

      print('UI: Error handler completed');
    }
  }

  // Non-blocking start listening
  void _startListeningAsync() {
    Future(() async {
      try {
        await _notificationService.startListening();
        if (mounted) {
          setState(() {});
        }
      } catch (e) {
        print('UI: Error starting listener: $e');
      }
    });
  }

  // Check auto-start setting after initialization
  Future<void> _checkAutoStartAfterInit() async {
    try {
      print('UI: [AutoStart1] About to get auto-start setting...');
      final autoStartEnabled = await _notificationService.getAutoStartEnabled();
      print('UI: [AutoStart2] Auto-start enabled: $autoStartEnabled ✓');

      print('UI: [AutoStart3] Checking conditions...');
      print('UI:   - autoStartEnabled: $autoStartEnabled');
      print('UI:   - _hasPermission: $_hasPermission');
      print('UI:   - isListening: ${_notificationService.isListening}');

      if (autoStartEnabled &&
          _hasPermission &&
          !_notificationService.isListening) {
        print('UI: [AutoStart4] All conditions met, starting listener...');
        _startListeningAsync();
        print('UI: [AutoStart5] Listener start requested ✓');
      } else {
        print('UI: [AutoStart_SKIP] Conditions not met, skipping auto-start');
      }
    } catch (e) {
      print('UI: [AutoStart_ERROR] Error checking auto-start after init: $e');
    }
  }

  Future<void> _requestPermission() async {
    try {
      await _notificationService.requestNotificationAccess();

      // Check permission again after request
      await Future.delayed(const Duration(seconds: 2));
      _hasPermission = await _notificationService.isNotificationAccessGranted();

      if (_hasPermission) {
        await _notificationService.startListening();
        _showMessage('Permission granted! Recording notifications...');
      } else {
        _showMessage('Permission required to record notifications');
      }

      setState(() {});
    } catch (e) {
      _showMessage('Error: $e');
    }
  }

  Future<void> _toggleRecording() async {
    try {
      if (_notificationService.isListening) {
        await _notificationService.stopListening();
        _showMessage('Recording stopped');
      } else {
        await _notificationService.startListening();
        _showMessage('Recording started');
      }
      setState(() {});
    } catch (e) {
      _showMessage('Error: $e');
    }
  }

  Future<void> _clearNotifications() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Notifications'),
        content: const Text('Delete all recorded notifications?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _notificationService.clearAllNotifications();
      _showMessage('All notifications cleared');
    }
  }

  Future<void> _disableBackgroundRecording() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Stop Background Recording'),
        content: const Text(
            'This will completely stop notification recording, even when the app is closed. You can re-enable it by starting recording again.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Stop'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _notificationService.stopBackgroundRecording();
      _showMessage('Background recording stopped');
      setState(() {});
    }
  }

  Future<void> _testStorage() async {
    final result = await _notificationService.testStorageFunctionality();
    _showMessage(result ? 'Storage test passed!' : 'Storage test failed!');
  }

  Future<void> _forceSave() async {
    await _notificationService.forceSaveNotifications();
    _showMessage('Data force saved to storage');
  }

  void _showMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  @override
  Widget build(BuildContext context) {
    print('BUILD: Rebuilding...  _isInitialized=$_isInitialized');

    if (!_isInitialized) {
      print('BUILD: Showing LOADING screen');
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(_loadingMessage),
              const SizedBox(height: 8),
              Text(
                'This may take a few seconds...',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      );
    }

    print('BUILD: Showing CONTENT screen');
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Recorder'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          if (_hasPermission)
            IconButton(
              onPressed: _toggleRecording,
              icon: Icon(
                _notificationService.isListening
                    ? Icons.stop
                    : Icons.play_arrow,
                color: _notificationService.isListening
                    ? Colors.red
                    : Colors.green,
              ),
              tooltip: _notificationService.isListening
                  ? 'Stop Recording'
                  : 'Start Recording',
            ),
          if (_hasPermission && _notificationService.isListening)
            Container(
              margin: const EdgeInsets.only(right: 8),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.circle, color: Colors.red, size: 12),
                  SizedBox(width: 4),
                  Text('REC',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'clear') {
                _clearNotifications();
              } else if (value == 'disable_background') {
                _disableBackgroundRecording();
              } else if (value == 'test_storage') {
                _testStorage();
              } else if (value == 'force_save') {
                _forceSave();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'clear',
                child: Row(
                  children: [
                    Icon(Icons.delete),
                    SizedBox(width: 8),
                    Text('Clear All'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'force_save',
                child: Row(
                  children: [
                    Icon(Icons.save),
                    SizedBox(width: 8),
                    Text('Force Save Data'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'test_storage',
                child: Row(
                  children: [
                    Icon(Icons.storage),
                    SizedBox(width: 8),
                    Text('Test Storage'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'disable_background',
                child: Row(
                  children: [
                    Icon(Icons.power_settings_new),
                    SizedBox(width: 8),
                    Text('Stop Background Recording'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body:
          !_hasPermission ? _buildPermissionView() : _buildNotificationsList(),
    );
  }

  Widget _buildPermissionView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.notifications_off,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 24),
            const Text(
              'Permission Required',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'This app needs notification access permission to record notifications in the background.\n\nPlease look for "Notification Recorder" in the notification access settings.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: _requestPermission,
              icon: const Icon(Icons.settings),
              label: const Text('Grant Permission'),
              style: ElevatedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () async {
                _hasPermission =
                    await _notificationService.isNotificationAccessGranted();
                if (_hasPermission && !_notificationService.isListening) {
                  await _notificationService.startListening();
                }
                setState(() {});
              },
              child: const Text('Check Permission Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationsList() {
    return StreamBuilder<List<NotificationData>>(
      stream: _notificationService.notificationStream,
      initialData: _notificationService.notifications, // Add initial data
      builder: (context, snapshot) {
        // Use connection state to handle loading
        if (snapshot.connectionState == ConnectionState.waiting &&
            (snapshot.data?.isEmpty ?? true)) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Loading notifications...'),
              ],
            ),
          );
        }

        final notifications = snapshot.data ?? [];

        if (notifications.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.notifications,
                    size: 80,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No notifications recorded yet',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _notificationService.isListening
                        ? 'Listening for notifications...'
                        : _hasPermission
                            ? 'Tap play button to start recording'
                            : 'Grant permission first to start recording',
                    style: TextStyle(
                      color: Colors.grey[500],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  // Status card
                  if (!_hasPermission || !_notificationService.isListening)
                    Card(
                      color: Colors.orange[50],
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Icon(
                                  _hasPermission
                                      ? Icons.check_circle
                                      : Icons.warning,
                                  color: _hasPermission
                                      ? Colors.green
                                      : Colors.orange,
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Permission: ${_hasPermission ? 'Granted' : 'Required'}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  _notificationService.isListening
                                      ? Icons.check_circle
                                      : Icons.warning,
                                  color: _notificationService.isListening
                                      ? Colors.green
                                      : Colors.orange,
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Listener: ${_notificationService.isListening ? 'Active' : 'Inactive'}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        }

        return Column(
          children: [
            // Status bar
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              color: _notificationService.isListening
                  ? Colors.green[50]
                  : Colors.orange[50],
              child: Row(
                children: [
                  Icon(
                    _notificationService.isListening
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: _notificationService.isListening
                        ? Colors.green
                        : Colors.orange,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _notificationService.isListening
                        ? '${notifications.length} notifications recorded'
                        : 'Recording stopped - ${notifications.length} saved',
                    style: TextStyle(
                      color: _notificationService.isListening
                          ? Colors.green[800]
                          : Colors.orange[800],
                    ),
                  ),
                ],
              ),
            ),

            // Notifications list
            Expanded(
              child: ListView.builder(
                itemCount: notifications.length,
                itemBuilder: (context, index) {
                  final notification = notifications[index];
                  return Card(
                    margin:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            _getAppColor(notification.packageName ?? ''),
                        child: Icon(
                          _getAppIcon(notification.packageName ?? ''),
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        notification.displayTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (notification.displayText.isNotEmpty)
                            Text(
                              notification.displayText,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Text(
                                notification.appName ??
                                    notification.packageName ??
                                    'Unknown',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _formatTime(notification.timestamp),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[500],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      isThreeLine: notification.displayText.isNotEmpty,
                      // trailing: IconButton(
                      //   icon: const Icon(Icons.delete_outline, size: 20),
                      //   onPressed: () {
                      //     _notificationService
                      //         .deleteNotification(notification.id);
                      //   },
                      // ),
                      onTap: () => _showNotificationDetails(notification),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  void _showNotificationDetails(NotificationData notification) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          minChildSize: 0.3,
          expand: false,
          builder: (context, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Notification Details',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: scrollController,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildDetailItem(
                              'App', notification.appName ?? 'Unknown'),
                          _buildDetailItem(
                              'Package', notification.packageName ?? 'Unknown'),
                          _buildDetailItem(
                              'Title', notification.title ?? 'No title'),
                          _buildDetailItem(
                              'Text', notification.text ?? 'No text'),
                          _buildDetailItem(
                              'Time', notification.timestamp.toString()),
                          if (notification.channelId?.isNotEmpty ?? false)
                            _buildDetailItem(
                                'Channel', notification.channelId!),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDetailItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 4),
          Text(value),
        ],
      ),
    );
  }

  Color _getAppColor(String packageName) {
    if (packageName.isEmpty) return Colors.grey;
    final colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.teal
    ];
    return colors[packageName.hashCode.abs() % colors.length];
  }

  IconData _getAppIcon(String packageName) {
    final name = packageName.toLowerCase();
    if (name.contains('whatsapp')) return Icons.chat;
    if (name.contains('gmail')) return Icons.email;
    if (name.contains('phone')) return Icons.phone;
    if (name.contains('sms')) return Icons.sms;
    if (name.contains('music')) return Icons.music_note;
    if (name.contains('calendar')) return Icons.event;
    return Icons.notifications;
  }
}
