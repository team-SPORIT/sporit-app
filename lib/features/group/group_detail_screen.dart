import 'package:sporit_app/shared/app_palette.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/group.dart';
import '../../core/models/group_feed.dart';
import '../../core/services/group_service.dart';
import '../../core/services/kakao_share_service.dart';
import '../../core/services/profile_controller.dart';
import '../../core/services/wake_up_service.dart';
import '../../shared/app_colors.dart';
import '../../shared/widgets/app_dialog.dart';
import '../../shared/widgets/app_dropdown_menu.dart';
import '../../shared/widgets/app_pill_button.dart';
import '../home/widgets/create_group_dialog.dart';
import 'widgets/member_card.dart';

// ⋮ 메뉴 항목
enum _GroupMenuAction { share, editInfo, leave }

// 그룹 상세. 멤버마다 오늘의 기록을 카드로 보여준다.
class GroupDetailScreen extends StatefulWidget {
  const GroupDetailScreen({super.key, required this.groupId});

  final String groupId;

  @override
  State<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends State<GroupDetailScreen> {
  Group? _group;
  GroupFeed? _feed;
  bool _isLoading = true;

  // 오늘 내가 깨운 친구들, 그리고 지금 알림을 보내는 중인 친구들.
  final Set<String> _wokenIds = {};
  final Set<String> _wakingIds = {};
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final results = await Future.wait([
        GroupService.instance.fetchOne(widget.groupId),
        GroupService.instance.fetchFeed(widget.groupId),
        // 실패해도 빈 목록이 와서 그룹 화면은 그대로 뜬다.
        WakeUpService.instance.fetchWokenToday(widget.groupId),
      ]);
      if (!mounted) return;
      setState(() {
        _group = results[0] as Group;
        _feed = results[1] as GroupFeed;
        _wokenIds
          ..clear()
          ..addAll(results[2] as Set<String>);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = '$e';
        _isLoading = false;
      });
    }
  }

  // 아직 운동을 안 올린 친구에게 푸시 알림을 보낸다. 같은 친구는 하루 한 번.
  Future<void> _wakeUp(GroupMember member) async {
    if (_wokenIds.contains(member.id)) {
      _showSnack('오늘은 이미 ${member.nickname}님을 깨웠어요');
      return;
    }
    if (!_wakingIds.add(member.id)) return;

    try {
      await WakeUpService.instance.wakeUp(
        groupId: widget.groupId,
        targetId: member.id,
      );
      if (!mounted) return;
      setState(() => _wokenIds.add(member.id));
      _showSnack('${member.nickname}님을 깨웠어요');
    } on AlreadyWokenException {
      if (!mounted) return;
      setState(() => _wokenIds.add(member.id));
      _showSnack('오늘은 이미 ${member.nickname}님을 깨웠어요');
    } catch (e) {
      _showSnack('$e'.replaceFirst('Exception: ', ''));
    } finally {
      _wakingIds.remove(member.id);
    }
  }

  // ⋮ 메뉴. 그룹장에게만 "그룹 정보 변경"(이름·색·선호 운동)이 보인다.
  Future<void> _openGroupMenu(BuildContext buttonContext, Group group) async {
    final isOwner = ProfileController.instance.value?.id == group.ownerId;

    final action = await showAppDropdownMenu<_GroupMenuAction>(
      anchorContext: buttonContext,
      items: [
        const AppMenuItem(_GroupMenuAction.share, '공유'),
        if (isOwner) const AppMenuItem(_GroupMenuAction.editInfo, '그룹 정보 변경'),
        const AppMenuItem(
          _GroupMenuAction.leave,
          '나가기',
          color: AppColors.redWaring,
        ),
      ],
    );

    switch (action) {
      case _GroupMenuAction.share:
        await _showInviteCode();
      case _GroupMenuAction.editInfo:
        await _editGroupInfo(group);
      // TODO: 나가기는 메뉴만 있고, 눌렀을 때의 동작은 아직 없다.
      case _GroupMenuAction.leave:
      case null:
        break;
    }
  }

  // 그룹 정보 변경: 그룹 만들기 창을 수정 모드로 띄워서 바뀐 것만 서버에 보낸다.
  Future<void> _editGroupInfo(Group group) async {
    final List<String> currentExercises;
    try {
      final exercises = await GroupService.instance.fetchExercises(group.id);
      // 만들기 창과 같은 규칙: 종목을 비워두면 전체 허용이다.
      currentExercises = exercises.allowAll ? const [] : exercises.names;
    } catch (e) {
      _showSnack('$e'.replaceFirst('Exception: ', ''));
      return;
    }
    if (!mounted) return;

    final result = await CreateGroupDialog.showEdit(
      context,
      initial: (
        name: group.name,
        maxMembers: group.maxMembers,
        colorKey: group.colorKey,
        exerciseNames: currentExercises,
      ),
    );
    if (result == null) return;

    final colorChanged = result.colorKey != group.colorKey;
    final exercisesChanged = !listEquals(
      result.exerciseNames,
      currentExercises,
    );
    if (!colorChanged && !exercisesChanged) return;

    try {
      if (colorChanged) {
        await GroupService.instance.updateColor(
          groupId: group.id,
          colorKey: result.colorKey,
        );
      }
      if (exercisesChanged) {
        await GroupService.instance.setExercises(
          groupId: group.id,
          allowAll: result.exerciseNames.isEmpty,
          names: result.exerciseNames,
        );
      }
      _showSnack('그룹 정보를 바꿨어요');
    } catch (e) {
      _showSnack('$e'.replaceFirst('Exception: ', ''));
    }
    // 일부만 성공했어도 화면은 서버의 실제 상태로 맞춘다.
    if (mounted) await _load();
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  // 그룹 초대 다이얼로그. 그룹 코드를 보여주고 복사하거나 카카오톡으로 공유한다.
  Future<void> _showInviteCode() async {
    final group = _group;
    if (group == null) return;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.bg9 : AppColors.bg1;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AppDialog(
        title: '그룹초대하기',
        stackActions: true,
        actions: [
          _KakaoShareButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              await _shareToKakao(group);
            },
          ),
          AppPillButton(
            label: '취소',
            textColor: textColor,
            borderColor: AppColors.bg4,
            height: 48,
            onPressed: () => Navigator.pop(dialogContext),
          ),
        ],
        content: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              '그룹코드',
              style: TextStyle(fontSize: 14, color: AppColors.bg4),
            ),
            const SizedBox(width: 14),
            Flexible(
              child: Text(
                group.inviteCode,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                  color: textColor,
                ),
              ),
            ),
            const SizedBox(width: 10),
            _SmallCopyButton(
              textColor: textColor,
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: group.inviteCode));
                if (!mounted) return;
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('그룹 코드를 복사했어요')));
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _shareToKakao(Group group) async {
    try {
      await KakaoShareService.instance.shareGroupInvite(
        groupName: group.name,
        inviteCode: group.inviteCode,
        colorHex: group.colorHex,
        memberCount: group.memberCount,
        maxMembers: group.maxMembers,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e'.replaceFirst('Exception: ', ''))),
      );
    }
  }

  // 운동 시작 화면은 하단 네비게이션 없이 전체 화면으로 띄운다.
  Future<void> _startWorkout() async {
    await context.push('/record/start');
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.bg9 : AppColors.bg1;
    final group = _group;
    // 그룹을 만들 때 고른 색이 이 화면의 테마색이다.
    final themeColor = group == null
        ? Theme.of(context).colorScheme.primary
        : visibleColor(context, group.color);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        foregroundColor: textColor,
        shape: Border(
          bottom: BorderSide(
            color: isDark ? AppColors.bg2 : AppColors.bg6,
            width: 0.5,
          ),
        ),
        // 뒤로가기 버튼 폭을 줄여 그룹 이름을 왼쪽으로 붙인다.
        leadingWidth: 44,
        titleSpacing: 0,
        title: group == null
            ? null
            : Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: Text(
                      group.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // 현재 인원 / 최대 인원
                  Text(
                    '${group.memberCount}/${group.maxMembers}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.bg4,
                    ),
                  ),
                ],
              ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => context.pop(),
        ),
        actions: [
          // TODO: 그룹 탈퇴 등 나머지 메뉴 추가
          // 메뉴가 이 버튼 바로 아래에 펼쳐지도록 버튼 자신의 context를 쓴다.
          Builder(
            builder: (buttonContext) => IconButton(
              icon: const Icon(Icons.more_vert),
              onPressed: group == null
                  ? null
                  : () => _openGroupMenu(buttonContext, group),
            ),
          ),
        ],
      ),
      // 기본 위치는 오른쪽 벽에서 16이라 너무 붙어 보인다. 14를 더 띄워
      // 카드 앞장의 오른쪽 끝(화면 끝에서 30)과 줄을 맞춘다.
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(right: 14),
        child: FloatingActionButton(
          onPressed: _startWorkout,
          backgroundColor: themeColor,
          foregroundColor: AppColors.bg9,
          shape: const CircleBorder(),
          child: const Icon(Icons.play_arrow_rounded, size: 32),
        ),
      ),
      body: _buildBody(textColor),
    );
  }

  Widget _buildBody(Color textColor) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    final error = _loadError;
    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                error,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: textColor),
              ),
              const SizedBox(height: 16),
              TextButton(onPressed: _load, child: const Text('다시 시도')),
            ],
          ),
        ),
      );
    }

    final group = _group!;
    final feed = _feed!;
    final myId = ProfileController.instance.value?.id;

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
      itemCount: group.members.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        mainAxisExtent: 170,
      ),
      itemBuilder: (context, index) {
        final member = group.members[index];
        final share = feed.shareOf(member.id);
        final isMe = member.id == myId;

        return MemberCard(
          member: member,
          share: share,
          isLocked: feed.isLocked,
          isMe: isMe,
          isOwner: member.id == group.ownerId,
          themeColor: visibleColor(context, group.color),
          // 내가 오늘 올려서 피드가 열려 있고, 이 친구는 아직 안 올렸을 때만 깨울 수 있다.
          onWakeUp: !isMe && share == null && !feed.isLocked
              ? () => _wakeUp(member)
              : null,
          isWokenByMe: _wokenIds.contains(member.id),
          onTap: () {
            if (share != null) {
              // 이 멤버가 오늘 올린 기록 전체를 넘겨 볼 수 있게 넘긴다.
              context.push(
                '/group/${group.id}/share',
                extra: feed.sharesOf(member.id),
              );
            } else if (isMe) {
              // 내 카드는 "눌러서 운동 시작"이라 재생 버튼과 같은 동작을 한다.
              _startWorkout();
            }
          },
        );
      },
    );
  }
}

// 카카오 노란색 버튼. 카카오 디자인 가이드의 배경색(#FEE500)과 글자색(85% 검정)을 쓴다.
class _KakaoShareButton extends StatelessWidget {
  const _KakaoShareButton({required this.onPressed});

  static const _kakaoYellow = Color(0xFFFEE500);
  static const _kakaoLabel = Color(0xD9000000);

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(50);
    return Material(
      color: _kakaoYellow,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onPressed,
        child: const SizedBox(
          width: double.infinity,
          height: 48,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image(image: AssetImage('assets/img/icon/kakao.png'), width: 18),
              SizedBox(width: 8),
              Text(
                '카카오톡으로 공유하기',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _kakaoLabel,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// 그룹 코드 옆의 작은 복사 버튼
class _SmallCopyButton extends StatelessWidget {
  const _SmallCopyButton({required this.textColor, required this.onPressed});

  final Color textColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(50);
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onPressed,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: AppColors.bg4, width: 0.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.copy_rounded, size: 12, color: textColor),
              const SizedBox(width: 4),
              Text('복사', style: TextStyle(fontSize: 12, color: textColor)),
            ],
          ),
        ),
      ),
    );
  }
}
