import 'package:flutter/material.dart';

import 'category.dart';

// 카카오톡 공유 메시지의 "스포릿 열기"로 받은 그룹 초대.
// 이름·색·인원은 보낸 사람이 공유한 시점의 값을 링크에 담아 보낸 것이라
// 지금과 다를 수 있다. 실제 참여 가능 여부는 참여 요청 때 서버가 판단한다.
class GroupInvite {
  const GroupInvite({
    required this.code,
    required this.groupName,
    this.colorHex,
    this.memberCount,
    this.maxMembers,
  });

  final String code;
  final String groupName;
  final String? colorHex;
  final int? memberCount;
  final int? maxMembers;

  Color get color => parseHexColor(colorHex);

  // 공유할 때 링크에 담는 값. 카카오가 키와 값을 주소 뒤에 붙여서 넘겨준다.
  static Map<String, String> toLinkParams({
    required String code,
    required String groupName,
    String? colorHex,
    required int memberCount,
    required int maxMembers,
  }) {
    return {
      'inviteCode': code,
      'groupName': groupName,
      // '#'은 주소에서 특별한 뜻이 있어서 빼고 보낸다.
      if (colorHex != null) 'color': colorHex.replaceFirst('#', ''),
      'memberCount': '$memberCount',
      'maxMembers': '$maxMembers',
    };
  }

  // kakao{앱키}://kakaolink?inviteCode=...&groupName=... 에서 읽는다.
  // 초대 코드가 없으면 초대 링크가 아니므로 null.
  static GroupInvite? fromKakaoLink(Uri uri) {
    final params = uri.queryParameters;
    final code = params['inviteCode']?.trim();
    if (code == null || code.isEmpty) return null;

    final color = params['color'];
    return GroupInvite(
      code: code,
      groupName: params['groupName'] ?? '',
      colorHex: color == null ? null : '#$color',
      memberCount: int.tryParse(params['memberCount'] ?? ''),
      maxMembers: int.tryParse(params['maxMembers'] ?? ''),
    );
  }
}
