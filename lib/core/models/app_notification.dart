import 'package:flutter/material.dart';

import 'category.dart' show parseHexColor;

// GET /notifications 응답의 한 줄. 지금은 그룹 친구가 깨운 알림만 있다.
// 누가 깨웠는지는 알려주지 않고, 어느 그룹에서 왔는지만 보여준다.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.message,
    required this.groupId,
    required this.groupName,
    required this.groupColorHex,
    required this.createdAt,
  });

  final String id;

  // 서버가 여러 문구 중에서 골라 보낸 메시지. 푸시 알림 제목과 같다.
  final String message;

  final String groupId;
  final String groupName;
  final String? groupColorHex;
  final DateTime createdAt;

  Color get groupColor => parseHexColor(groupColorHex);

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final group = json['group'] as Map<String, dynamic>? ?? const {};
    return AppNotification(
      id: json['id'].toString(),
      message: json['message'] as String? ?? '',
      groupId: group['id']?.toString() ?? '',
      groupName: group['name'] as String? ?? '',
      groupColorHex: group['colorHex'] as String?,
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }
}
