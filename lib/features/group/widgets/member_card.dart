import 'package:flutter/material.dart';

import '../../../core/models/group.dart';
import '../../../core/models/group_feed.dart';
import '../../../core/utils/duration_format.dart';
import '../../../shared/app_colors.dart';

// 뒤에 겹친 카드가 기울어진 각도(라디안). 음수면 오른쪽 위가 들린다.
const _backCardAngle = -0.084;

// 기울인 뒷장의 귀퉁이가 잘리지 않도록 사방으로 띄워둔다.
const _cardMargin = EdgeInsets.all(10);

// 모서리가 덜 둥글어야 겹친 뒷장의 경계가 또렷하게 보인다.
const _cardRadius = 12.0;

// 잠긴 카드에서 검은 바탕 위 로고를 덮는 그룹 색의 진하기.
// 로고가 은은하게 비쳐 보일 정도로 둔다.
const _lockedOverlayAlpha = 0.75;

const _whiteIcon = 'assets/img/icon/icon_wh.png';
const _blackIcon = 'assets/img/icon/icon_bk.png';
const _lockIcon = 'assets/img/icon/lock.png';

// 카드가 보여주는 상태.
enum _CardState {
  // 기록을 올렸고 볼 수 있음: 시작·끝 사진
  photo,
  // 내가 아직 안 올려서 남의 기록이 잠김: 그룹 색 덮개 + 자물쇠
  locked,
  // 내 카드인데 아직 안 올림: "눌러서 운동 시작"
  mineEmpty,
  // 남의 카드인데 아직 안 올림: 앱 로고
  empty,
}

// 그룹 상세의 멤버 한 명 카드.
// 내가 오늘 공유하기 전에는 다른 사람 기록이 잠긴 채로 보인다.
// 서버가 잠금 상태에서는 누가 올렸는지 알려주지 않으므로, 잠겨 있으면
// 다른 사람 카드는 모두 잠긴 카드로 보인다.
class MemberCard extends StatelessWidget {
  const MemberCard({
    super.key,
    required this.member,
    required this.share,
    required this.isLocked,
    required this.isMe,
    required this.isOwner,
    required this.themeColor,
    required this.onTap,
  });

  final GroupMember member;

  // 이 멤버가 오늘 올린 기록. 아직 안 올렸거나 잠겨 있으면 null.
  final FeedShare? share;

  final bool isLocked;
  final bool isMe;

  // 그룹장이면 이름 앞에 별을 붙인다.
  final bool isOwner;

  // 그룹 색. 뒷장, 잠금 덮개에 쓴다.
  final Color themeColor;

  final VoidCallback onTap;

  _CardState get _state {
    if (share != null) return _CardState.photo;
    if (isMe) return _CardState.mineEmpty;
    if (isLocked) return _CardState.locked;
    return _CardState.empty;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final state = _state;

    // 사진·잠금 카드는 모드와 상관없이 어두운 바탕 위 흰 글자다.
    // 빈 카드는 라이트에서 검은 앞장, 다크에서 흰 앞장으로 화면 바탕과 반대색이다.
    final isPlainCard =
        state == _CardState.mineEmpty || state == _CardState.empty;
    final isInverted = isPlainCard && isDark;
    final contentColor = isInverted ? AppColors.bg0 : AppColors.bg9;
    final iconAsset = isInverted ? _blackIcon : _whiteIcon;

    final backColor = switch (state) {
      _CardState.empty => isDark ? AppColors.bg3 : AppColors.bg5,
      _ => themeColor,
    };
    final frontColor = isInverted ? AppColors.bg9 : AppColors.bg0;

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          // 뒤에 끝 사진(또는 색)을 살짝 기울여 겹친다. 앞 카드와 같은 자리를 쓰고
          // 기울기만 다르게 해서 네 귀퉁이가 고르게 삐져나오도록 한다.
          Positioned.fill(
            child: Transform.rotate(
              angle: _backCardAngle,
              child: Container(
                margin: _cardMargin,
                decoration: BoxDecoration(
                  color: backColor,
                  borderRadius: BorderRadius.circular(_cardRadius),
                  image: share == null
                      ? null
                      : DecorationImage(
                          image: NetworkImage(share!.endImageUrl),
                          fit: BoxFit.cover,
                        ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Container(
              margin: _cardMargin,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: frontColor,
                borderRadius: BorderRadius.circular(_cardRadius),
                image: share == null
                    ? null
                    : DecorationImage(
                        image: NetworkImage(share!.startImageUrl),
                        fit: BoxFit.cover,
                        colorFilter: ColorFilter.mode(
                          AppColors.bg0.withValues(alpha: 0.35),
                          BlendMode.darken,
                        ),
                      ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (state == _CardState.locked) ..._lockedBackground(),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        Expanded(
                          child: Center(
                            child: _buildTop(state, contentColor, iconAsset),
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (isOwner) ...[
                              Icon(
                                Icons.star_rounded,
                                size: 18,
                                // 그룹장 표시는 노란 별. 노란 계열 그룹 색이나 밝은 사진
                                // 위에서도 묻히지 않게 옅은 그림자를 깐다.
                                color: AppColors.fire_yellow,
                                shadows: [
                                  Shadow(
                                    color: AppColors.bg0.withValues(alpha: 0.5),
                                    blurRadius: 3,
                                  ),
                                ],
                              ),
                              const SizedBox(width: 2),
                            ],
                            Flexible(
                              child: Text(
                                member.nickname,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: contentColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        _buildDuration(state, contentColor, iconAsset),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 잠긴 카드 바탕: 검은 바탕 가운데에 앱 로고(카드 폭의 절반), 그 위에 그룹 색 반투명 덮개.
  List<Widget> _lockedBackground() {
    return [
      Center(
        child: FractionallySizedBox(
          widthFactor: 0.5,
          child: Image.asset(_whiteIcon, fit: BoxFit.contain),
        ),
      ),
      ColoredBox(color: themeColor.withValues(alpha: _lockedOverlayAlpha)),
    ];
  }

  Widget _buildTop(_CardState state, Color contentColor, String iconAsset) {
    final labelStyle = TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w700,
      color: contentColor,
    );

    switch (state) {
      case _CardState.locked:
        return Image.asset(_lockIcon, width: 40);
      case _CardState.mineEmpty:
        return Text('눌러서 운동 시작', style: labelStyle);
      case _CardState.empty:
        return Image.asset(iconAsset, width: 28);
      case _CardState.photo:
        final comment = share!.comment;
        if (comment == null || comment.isEmpty) {
          return Image.asset(iconAsset, width: 24);
        }
        return Text(
          comment,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: labelStyle.copyWith(fontSize: 13, fontWeight: FontWeight.w600),
        );
    }
  }

  Widget _buildDuration(
    _CardState state,
    Color contentColor,
    String iconAsset,
  ) {
    // 잠겨 있으면 남이 기록했는지조차 알 수 없어서 '--:--'로 둔다.
    // 그 외에 기록이 없으면 오늘 운동 시간이 0인 것이므로 0:00:00으로 보여준다.
    final text = switch (state) {
      _CardState.locked => '--:--',
      _CardState.photo => formatSeconds(share!.durationSec),
      _ => formatSeconds(0),
    };

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Image.asset(iconAsset, width: 16),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: contentColor,
          ),
        ),
      ],
    );
  }
}
