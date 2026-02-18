class NotificationData {
  final String id;
  final String? packageName;
  final String? title;
  final String? text;
  final String? subText;
  final String? summaryText;
  final String? bigText;
  final String? appName;
  final DateTime timestamp;
  final bool isOngoing;
  final bool isClearable;
  final String? category;
  final int? priority;
  final String? channelId;
  final String? groupKey;

  NotificationData({
    required this.id,
    this.packageName,
    this.title,
    this.text,
    this.subText,
    this.summaryText,
    this.bigText,
    this.appName,
    required this.timestamp,
    this.isOngoing = false,
    this.isClearable = true,
    this.category,
    this.priority,
    this.channelId,
    this.groupKey,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'packageName': packageName,
      'title': title,
      'text': text,
      'subText': subText,
      'summaryText': summaryText,
      'bigText': bigText,
      'appName': appName,
      'timestamp': timestamp.toIso8601String(),
      'isOngoing': isOngoing,
      'isClearable': isClearable,
      'category': category,
      'priority': priority,
      'channelId': channelId,
      'groupKey': groupKey,
    };
  }

  factory NotificationData.fromJson(Map<String, dynamic> json) {
    return NotificationData(
      id: json['id'],
      packageName: json['packageName'],
      title: json['title'],
      text: json['text'],
      subText: json['subText'],
      summaryText: json['summaryText'],
      bigText: json['bigText'],
      appName: json['appName'],
      timestamp: DateTime.parse(json['timestamp']),
      isOngoing: json['isOngoing'] ?? false,
      isClearable: json['isClearable'] ?? true,
      category: json['category'],
      priority: json['priority'],
      channelId: json['channelId'],
      groupKey: json['groupKey'],
    );
  }

  String get displayTitle => title ?? appName ?? packageName ?? 'Unknown';
  String get displayText => text ?? bigText ?? subText ?? summaryText ?? '';

  String get timeAgo {
    final difference = DateTime.now().difference(timestamp);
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
}
