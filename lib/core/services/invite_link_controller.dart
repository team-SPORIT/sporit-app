import 'package:flutter/foundation.dart';

import '../models/group_invite.dart';

// 카카오톡 초대 링크로 들어온, 아직 처리하지 않은 초대.
//
// 링크는 카카오 SDK가 받지만(앱이 꺼져 있었다면 스플래시·로그인을 거쳐야 하므로)
// 그 자리에서 바로 처리하지 않고 여기 맡겨둔다. 로그인된 홈 화면이 이 값을
// 보고 참여 안내를 띄운 뒤 take()로 비운다.
class InviteLinkController extends ValueNotifier<GroupInvite?> {
  InviteLinkController._() : super(null);

  static final InviteLinkController instance = InviteLinkController._();

  void receive(GroupInvite invite) => value = invite;

  // 대기 중인 초대를 꺼내고 비운다. 같은 초대를 두 번 띄우지 않기 위해서다.
  GroupInvite? take() {
    final invite = value;
    value = null;
    return invite;
  }
}
