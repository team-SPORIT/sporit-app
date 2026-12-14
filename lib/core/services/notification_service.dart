import 'dart:convert';

import 'package:http/http.dart' as http;

import '../constants/api.dart';
import '../models/app_notification.dart';
import 'auth_service.dart';
import 'server_error.dart';

// 알림 페이지에 보여줄, 나에게 온 알림 목록.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  // 최신순으로 받는다.
  Future<List<AppNotification>> fetchMine() async {
    final response = await http.get(
      Uri.parse(Api.notifications),
      headers: AuthService.instance.authHeaders(),
    );

    if (response.statusCode >= 400) {
      throw Exception(
        serverErrorMessage(response) ??
            '알림을 불러오지 못했어요 (${response.statusCode})',
      );
    }

    final body = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
    return body
        .map((item) => AppNotification.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
