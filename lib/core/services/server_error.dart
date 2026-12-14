import 'dart:convert';

import 'package:http/http.dart' as http;

// NestJS 에러 응답({ statusCode, message, error })에서 사용자에게 보여줄 문장을 꺼낸다.
// message가 없거나 형식이 다르면 null.
String? serverErrorMessage(http.Response response) {
  try {
    final body = jsonDecode(utf8.decode(response.bodyBytes));
    if (body is! Map<String, dynamic>) return null;
    final message = body['message'];
    if (message is String && message.isNotEmpty) return message;
    if (message is List && message.isNotEmpty) return message.first.toString();
  } catch (_) {
    // 본문이 JSON이 아니면 그냥 넘어간다.
  }
  return null;
}
