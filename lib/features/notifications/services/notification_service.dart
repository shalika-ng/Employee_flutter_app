import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../models/notification_models.dart';

class NotificationService {
  NotificationService({ApiClient? apiClient, SecureStorageService? storage})
    : _apiClient = apiClient ?? ApiClient(),
      _storage = storage ?? SecureStorageService();

  final ApiClient _apiClient;
  final SecureStorageService _storage;

  Future<String> _token() async {
    final token = await _storage.readToken();
    if (token == null || token.isEmpty) {
      throw ApiException(
        'Authentication token not found. Please log in again.',
      );
    }
    return token;
  }

  Future<NotificationsResponse> getMyNotifications() async {
    final response = await _apiClient.get(
      ApiConstants.myNotificationsEndpoint,
      token: await _token(),
    );
    final data = response['data'];
    final map = data is Map<String, dynamic>
        ? data
        : (data is Map ? data.map((k, v) => MapEntry('$k', v)) : null);
    if (map == null) {
      throw ApiException('Invalid notifications response from server.');
    }
    final list = map['notifications'];
    if (list is! List) {
      throw ApiException('Invalid notifications list from server.');
    }
    return NotificationsResponse(
      notifications: list
          .whereType<Map>()
          .map(
            (item) => EmployeeNotification.fromJson(
              item.map((key, value) => MapEntry('$key', value)),
            ),
          )
          .toList(),
    );
  }

  Future<NotificationUnreadCount> getUnreadCount() async {
    final response = await _apiClient.get(
      ApiConstants.myNotificationsUnreadCountEndpoint,
      token: await _token(),
    );
    final data = response['data'];
    final map = data is Map<String, dynamic>
        ? data
        : (data is Map ? data.map((k, v) => MapEntry('$k', v)) : null);
    if (map == null) {
      throw ApiException('Invalid unread count response from server.');
    }
    final raw = map['unread_count'];
    return NotificationUnreadCount(
      unreadCount: raw is int ? raw : int.tryParse(raw?.toString() ?? '') ?? 0,
    );
  }

  Future<MarkAllReadResult> markAllAsRead() async {
    final response = await _apiClient.post(
      ApiConstants.myNotificationsReadAllEndpoint,
      token: await _token(),
    );
    final data = response['data'];
    final map = data is Map<String, dynamic>
        ? data
        : (data is Map ? data.map((k, v) => MapEntry('$k', v)) : null);
    if (map == null) {
      throw ApiException('Invalid mark-all-read response from server.');
    }
    final raw = map['updated_count'];
    return MarkAllReadResult(
      updatedCount: raw is int ? raw : int.tryParse(raw?.toString() ?? '') ?? 0,
    );
  }

  Future<EmployeeNotification> markOneAsRead(String notificationId) async {
    final path =
        '${ApiConstants.myNotificationsReadPrefix}${Uri.encodeComponent(notificationId)}/read';
    final response = await _apiClient.post(path, token: await _token());
    final data = response['data'];
    final map = data is Map<String, dynamic>
        ? data
        : (data is Map ? data.map((k, v) => MapEntry('$k', v)) : null);
    if (map == null) {
      throw ApiException('Invalid notification update response from server.');
    }
    final rawNotification = map['notification'];
    if (rawNotification is! Map) {
      throw ApiException('Invalid notification payload from server.');
    }
    return EmployeeNotification.fromJson(
      rawNotification.map((key, value) => MapEntry('$key', value)),
    );
  }
}
