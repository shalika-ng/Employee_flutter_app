class NotificationsResponse {
  const NotificationsResponse({required this.notifications});

  final List<EmployeeNotification> notifications;
}

class EmployeeNotification {
  const EmployeeNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.isRead,
    required this.createdAt,
    required this.readAt,
  });

  factory EmployeeNotification.fromJson(Map<String, dynamic> json) {
    return EmployeeNotification(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? 'ANNOUNCEMENT',
      title: json['title']?.toString() ?? 'Notification',
      message: json['message']?.toString() ?? '',
      isRead: json['is_read'] == true,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '')
          ?.toLocal(),
      readAt: DateTime.tryParse(json['read_at']?.toString() ?? '')?.toLocal(),
    );
  }

  final String id;
  final String type;
  final String title;
  final String message;
  final bool isRead;
  final DateTime? createdAt;
  final DateTime? readAt;

  EmployeeNotification copyWith({bool? isRead, DateTime? readAt}) {
    return EmployeeNotification(
      id: id,
      type: type,
      title: title,
      message: message,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
      readAt: readAt ?? this.readAt,
    );
  }
}

class NotificationUnreadCount {
  const NotificationUnreadCount({required this.unreadCount});

  final int unreadCount;
}

class MarkAllReadResult {
  const MarkAllReadResult({required this.updatedCount});

  final int updatedCount;
}
