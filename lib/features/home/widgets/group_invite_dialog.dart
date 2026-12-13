import 'package:sporit_app/shared/app_palette.dart';
import 'package:flutter/material.dart';

import '../../../core/models/group_invite.dart';
import '../../../shared/app_colors.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/app_pill_button.dart';

// 초대 링크로 들어왔을 때의 참여 안내.
// 1) 그룹 정보를 보여주고 [참여하기]
// 2) 한 번 더 "참여할까요?"를 묻고 [참여]
// 두 번 다 눌러야 true를 돌려준다. 중간에 취소하면 false.
abstract final class GroupInviteDialog {
  static Future<bool> confirm(BuildContext context, GroupInvite invite) async {
    final wantsToJoin = await _showInfo(context, invite);
    if (wantsToJoin != true || !context.mounted) return false;

    final isSure = await _showFinalCheck(context, invite);
    return isSure == true;
  }

  static Future<bool?> _showInfo(BuildContext context, GroupInvite invite) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final isDark = Theme.of(dialogContext).brightness == Brightness.dark;
        final textColor = isDark ? AppColors.bg9 : AppColors.bg1;

        return AppDialog(
          title: '그룹에 초대받았어요',
          actions: [
            AppPillButton(
              label: '취소',
              textColor: textColor,
              borderColor: AppColors.bg4,
              height: 48,
              onPressed: () => Navigator.pop(dialogContext, false),
            ),
            AppPillButton(
              label: '참여하기',
              textColor: AppColors.bg9,
              fillColor: visibleColor(context, invite.color),
              height: 48,
              onPressed: () => Navigator.pop(dialogContext, true),
            ),
          ],
          content: _InviteInfo(invite: invite, textColor: textColor),
        );
      },
    );
  }

  static Future<bool?> _showFinalCheck(
    BuildContext context,
    GroupInvite invite,
  ) {
    final name = invite.groupName.isEmpty ? '이 그룹' : "'${invite.groupName}'";

    return showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final isDark = Theme.of(dialogContext).brightness == Brightness.dark;
        final textColor = isDark ? AppColors.bg9 : AppColors.bg1;

        return AppDialog(
          title: '$name 그룹에 참여할까요?',
          actions: [
            AppPillButton(
              label: '취소',
              textColor: textColor,
              borderColor: AppColors.bg4,
              height: 48,
              onPressed: () => Navigator.pop(dialogContext, false),
            ),
            AppPillButton(
              label: '참여',
              textColor: AppColors.bg9,
              fillColor: visibleColor(context, invite.color),
              height: 48,
              onPressed: () => Navigator.pop(dialogContext, true),
            ),
          ],
          content: const Text(
            '참여하면 그룹 멤버들과 오늘의 운동 기록을 서로 볼 수 있어요.',
            style: TextStyle(fontSize: 14, color: AppColors.bg4, height: 1.4),
          ),
        );
      },
    );
  }
}

class _InviteInfo extends StatelessWidget {
  const _InviteInfo({required this.invite, required this.textColor});

  final GroupInvite invite;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    final memberCount = invite.memberCount;
    final maxMembers = invite.maxMembers;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.bg4, width: 0.5),
      ),
      child: Row(
        children: [
          // 그룹 색
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: visibleColor(context, invite.color),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Image.asset('assets/img/icon/icon_wh.png', width: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  invite.groupName.isEmpty ? '그룹' : invite.groupName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    if (memberCount != null && maxMembers != null)
                      '멤버 $memberCount/$maxMembers',
                    '그룹코드 ${invite.code}',
                  ].join(' · '),
                  style: const TextStyle(fontSize: 13, color: AppColors.bg4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
