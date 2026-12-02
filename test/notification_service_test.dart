import 'dart:convert';

import 'package:attendence_employee/core/network/api_client.dart';
import 'package:attendence_employee/core/storage/secure_storage_service.dart';
import 'package:attendence_employee/features/notifications/services/notification_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('parses an unread count returned as data.count', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/api/v1/notifications/me/unread-count');
      expect(request.headers['Authorization'], 'Bearer access-token');
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {'count': 3},
        }),
        200,
      );
    });

    final result = await NotificationService(
      apiClient: ApiClient(client: client),
      storage: _MemoryStorage(),
    ).getUnreadCount();

    expect(result.unreadCount, 3);
  });

  test('uses the current access token when fetching unread count', () async {
    final client = MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer current-token');
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {'unread_count': 6},
        }),
        200,
      );
    });

    final result = await NotificationService(
      apiClient: ApiClient(client: client),
      storage: _MemoryStorage(),
    ).getUnreadCount(token: 'current-token');

    expect(result.unreadCount, 6);
  });

  test('rejects invalid unread counts instead of reporting zero', () async {
    final client = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'data': {'count': 'invalid'},
        }),
        200,
      );
    });

    final service = NotificationService(
      apiClient: ApiClient(client: client),
      storage: _MemoryStorage(),
    );
    await expectLater(service.getUnreadCount(), throwsA(isA<ApiException>()));
  });

  test('parses a read response whose data is the notification', () async {
    final client = MockClient((request) async {
      expect(request.method, 'PATCH');
      expect(request.url.path, '/api/v1/notifications/me/n-1/read');
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'id': 'n-1',
            'title': 'Approved',
            'message': 'Your request was approved.',
            'is_read': true,
          },
        }),
        200,
      );
    });

    final result = await NotificationService(
      apiClient: ApiClient(client: client),
      storage: _MemoryStorage(),
    ).markOneAsRead('n-1');

    expect(result!.id, 'n-1');
    expect(result.isRead, isTrue);
  });

  test('accepts a read response without a notification payload', () async {
    final client = MockClient((request) async {
      return http.Response(
        jsonEncode({'success': true, 'message': 'Notification marked read.'}),
        200,
      );
    });

    final result = await NotificationService(
      apiClient: ApiClient(client: client),
      storage: _MemoryStorage(),
    ).markOneAsRead('n-1');

    expect(result, isNull);
  });
}

class _MemoryStorage extends SecureStorageService {
  @override
  Future<String?> readToken() async => 'access-token';
}
