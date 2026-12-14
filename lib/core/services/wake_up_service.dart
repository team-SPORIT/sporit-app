import 'dart:convert';

import 'package:http/http.dart' as http;

import '../constants/api.dart';
import 'auth_service.dart';
import 'server_error.dart';

// 오늘 이 그룹에서 이미 깨운 친구를 또 깨우려고 할 때(서버 409).
// 같은 그룹에서 같은 친구는 하루에 한 번만 깨울 수 있다.
class AlreadyWokenException implements Exception {
  const AlreadyWokenException();
}

// 그룹에서 아직 운동을 안 올린 친구에게 "운동하라"고 푸시 알림을 보낸다.
class WakeUpService {
  WakeUpService._();

  static final WakeUpService instance = WakeUpService._();

  // 보낼 문구는 서버가 여러 개 중에서 골라서 푸시와 알림 목록에 함께 넣는다.
  Future<void> wakeUp({
    required String groupId,
    required String targetId,
  }) async {
    final response = await http.post(
      Uri.parse(Api.groupWakeUps(groupId)),
      headers: AuthService.instance.authHeaders(json: true),
      body: jsonEncode({'targetId': targetId}),
    );

    if (response.statusCode == 409) throw const AlreadyWokenException();
    if (response.statusCode >= 400) {
      throw Exception(
        serverErrorMessage(response) ?? '알림을 보내지 못했어요 (${response.statusCode})',
      );
    }
  }

  // 오늘 내가 이 그룹에서 이미 깨운 친구들의 id.
  // 못 받아와도 깨우기 아이콘이 흐려지지 않을 뿐이라 빈 목록으로 넘어간다.
  Future<Set<String>> fetchWokenToday(String groupId) async {
    try {
      final response = await http.get(
        Uri.parse(Api.groupWakeUpsToday(groupId)),
        headers: AuthService.instance.authHeaders(),
      );
      if (response.statusCode >= 400) return {};

      final body =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final ids = body['targetIds'] as List<dynamic>? ?? const [];
      return {for (final id in ids) id.toString()};
    } catch (_) {
      return {};
    }
  }
}
