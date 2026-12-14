import 'package:flutter/material.dart';

import 'category.dart' show parseHexColor;

// GET /notifications 응답의 한 줄. 지금은 그룹 친구가 깨운 알림만 있다.
// 어느 그룹에서 누가 깨웠는지 보여준다.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.message,
    required this.groupId,
    required this.groupName,
    required this.groupColorHex,
    required this.senderNickname,
    required this.createdAt,
  });

  final String id;

  // 서버가 여러 문구 중에서 골라 보낸 메시지. 푸시 알림 제목과 같다.
  final String message;

  final String groupId;
  final String groupName;
  final String? groupColorHex;

  // 깨운 사람의 닉네임. 서버가 아직 보내 주지 않거나 탈퇴한 사람이면 null이다.
  final String? senderNickname;
  final DateTime createdAt;

  Color get groupColor => parseHexColor(groupColorHex);

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final group = json['group'] as Map<String, dynamic>? ?? const {};
    final sender = json['sender'] as Map<String, dynamic>?;
    return AppNotification(
      id: json['id'].toString(),
      message: json['message'] as String? ?? '',
      groupId: group['id']?.toString() ?? '',
      groupName: group['name'] as String? ?? '',
      groupColorHex: group['colorHex'] as String?,
      senderNickname: sender?['nickname'] as String?,
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }
}
