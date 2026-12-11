import 'dart:convert';

import 'package:http/http.dart' as http;

import '../constants/api.dart';
import '../models/share_comment.dart';
import 'auth_service.dart';

class CommentService {
  CommentService._();

  static final CommentService instance = CommentService._();

  // 서버가 정한 댓글 최대 글자 수
  static const maxLength = 300;

  // 공유된 기록의 댓글 목록. 오래된 것부터 온다.
  Future<List<ShareComment>> fetchAll(String shareId) async {
    final response = await http.get(
      Uri.parse(Api.shareComments(shareId)),
      headers: AuthService.instance.authHeaders(),
    );

    if (response.statusCode >= 400) {
      throw Exception('댓글을 불러오지 못했어요 (${response.statusCode})');
    }

    final body = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
    return body
        .map((item) => ShareComment.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  // 댓글 작성. 작성된 댓글(작성자 정보 포함)을 돌려준다.
  Future<ShareComment> create(String shareId, String content) async {
    final response = await http.post(
      Uri.parse(Api.shareComments(shareId)),
      headers: AuthService.instance.authHeaders(json: true),
      body: jsonEncode({'content': content}),
    );

    if (response.statusCode == 403) {
      throw Exception('오늘 기록을 공유해야 댓글을 쓸 수 있어요');
    }
    if (response.statusCode >= 400) {
      throw Exception('댓글을 남기지 못했어요 (${response.statusCode})');
    }

    final body = jsonDecode(utf8.decode(response.bodyBytes));
    return ShareComment.fromJson(body as Map<String, dynamic>);
  }
}
