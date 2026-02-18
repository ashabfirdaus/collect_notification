import 'package:flutter/material.dart';
import '../models/notification_data.dart';

class NotificationItem extends StatelessWidget {
  final NotificationData notification;
  final VoidCallback? onDelete;
  final VoidCallback? onTap;

  const NotificationItem({
    Key? key,
    required this.notification,
    this.onDelete,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with app name and time
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // App icon placeholder
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: _getAppColor(),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      _getAppIcon(),
                      size: 20,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),

                  // App name and package
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          notification.appName ??
                              notification.packageName ??
                              'Unknown App',
                          style:
                              Theme.of(context).textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                        if (notification.packageName != null)
                          Text(
                            notification.packageName!,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: Colors.grey[600],
                                ),
                          ),
                      ],
                    ),
                  ),

                  // Time and delete button
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        notification.timeAgo,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: Colors.grey[600],
                            ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (notification.isOngoing)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.orange[100],
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'ONGOING',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: Colors.orange[800],
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                            ),
                          if (onDelete != null) ...[
                            const SizedBox(width: 4),
                            InkWell(
                              onTap: onDelete,
                              child: Icon(
                                Icons.delete_outline,
                                size: 18,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ],
              ),

              // Notification content
              if (notification.displayTitle.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  notification.displayTitle,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],

              if (notification.displayText.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  notification.displayText,
                  style: Theme.of(context).textTheme.bodyMedium,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],

              // Additional info
              if (notification.channelId != null ||
                  notification.category != null) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    if (notification.channelId != null)
                      _buildInfoChip(
                        context,
                        'Channel: ${notification.channelId}',
                        Icons.notifications,
                      ),
                    if (notification.category != null)
                      _buildInfoChip(
                        context,
                        'Category: ${notification.category}',
                        Icons.category,
                      ),
                    if (notification.priority != null)
                      _buildInfoChip(
                        context,
                        'Priority: ${notification.priority}',
                        Icons.priority_high,
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoChip(BuildContext context, String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: Colors.grey[600]),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Colors.grey[600],
                ),
          ),
        ],
      ),
    );
  }

  Color _getAppColor() {
    // Generate a color based on package name
    if (notification.packageName == null) return Colors.grey;

    final hash = notification.packageName.hashCode;
    final colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.teal,
      Colors.red,
      Colors.indigo,
      Colors.pink,
    ];

    return colors[hash.abs() % colors.length];
  }

  IconData _getAppIcon() {
    // Return appropriate icon based on package name
    final packageName = notification.packageName?.toLowerCase();

    if (packageName == null) return Icons.apps;

    if (packageName.contains('whatsapp')) return Icons.chat;
    if (packageName.contains('telegram')) return Icons.send;
    if (packageName.contains('gmail') || packageName.contains('email'))
      return Icons.email;
    if (packageName.contains('phone') || packageName.contains('call'))
      return Icons.phone;
    if (packageName.contains('sms') || packageName.contains('message'))
      return Icons.sms;
    if (packageName.contains('calendar')) return Icons.event;
    if (packageName.contains('music') || packageName.contains('spotify'))
      return Icons.music_note;
    if (packageName.contains('camera')) return Icons.camera_alt;
    if (packageName.contains('gallery') || packageName.contains('photo'))
      return Icons.photo;
    if (packageName.contains('maps')) return Icons.map;
    if (packageName.contains('browser') || packageName.contains('chrome'))
      return Icons.web;
    if (packageName.contains('youtube')) return Icons.play_arrow;
    if (packageName.contains('instagram')) return Icons.camera;
    if (packageName.contains('facebook')) return Icons.group;
    if (packageName.contains('twitter')) return Icons.chat_bubble;

    return Icons.notification_important;
  }
}
