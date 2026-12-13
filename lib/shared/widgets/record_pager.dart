import 'package:flutter/material.dart';

import '../../core/utils/duration_format.dart';
import '../../core/utils/time_ago.dart';
import '../app_colors.dart';

// 넘겨보기 화면의 기록 한 장. 그룹 공유(FeedShare)와 내 기록(WorkoutRecord)을
// 같은 모양으로 보여주기 위해 필요한 값만 옮겨 담는다.
class RecordPage {
  const RecordPage({
    required this.startImageUrl,
    required this.endImageUrl,
    required this.recordDate,
    required this.durationSec,
    required this.exerciseType,
    this.postedAt,
    this.comment,
  });

  final String startImageUrl;
  final String endImageUrl;

  // "YYYY-MM-DD" (KST)
  final String recordDate;
  final int durationSec;

  // 기록마다 종목이 다를 수 있어서(한 그룹에서 러닝, 농구를 따로 올린 경우)
  // 배지는 페이지마다 자기 종목을 보여준다.
  final String exerciseType;

  // 올린 시각. "N분 전"을 계산한다. 없으면 날짜만 보여준다.
  final DateTime? postedAt;
  final String? comment;
}

// 작은 사진 자리의 크기와 가장자리 여백.
const _thumbnailWidth = 110.0;
const _thumbnailHeight = 146.0;
const _thumbnailMargin = 12.0;

// 기록 여러 장을 옆으로 넘겨 보는 사진 카드.
// [pages]는 오래된 것부터 최신 순이고, 처음에는 가장 최근 것(맨 오른쪽)이 보인다.
// 왼쪽 기록을 보려면 손가락을 오른쪽으로 민다. 사진 아래쪽 가운데의 점이 지금
// 몇 번째인지 알려주고, 한 장뿐이어도 점 하나를 보여준다.
class RecordPager extends StatefulWidget {
  const RecordPager({
    super.key,
    required this.pages,
    required this.badgeColor,
    required this.badgeTextColor,
    this.horizontalPadding = 20,
    this.onPageChanged,
  });

  final List<RecordPage> pages;
  final Color badgeColor;
  final Color badgeTextColor;

  // 카드 좌우 여백. 넘길 때 카드 사이에 이 두 배만큼 틈이 보인다.
  final double horizontalPadding;

  final ValueChanged<int>? onPageChanged;

  @override
  State<RecordPager> createState() => _RecordPagerState();
}

class _RecordPagerState extends State<RecordPager> {
  late final PageController _controller = PageController(
    initialPage: _lastIndex,
  );
  late int _current = _lastIndex;

  int get _lastIndex => widget.pages.isEmpty ? 0 : widget.pages.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        PageView.builder(
          controller: _controller,
          itemCount: widget.pages.length,
          onPageChanged: (index) {
            setState(() => _current = index);
            widget.onPageChanged?.call(index);
          },
          itemBuilder: (context, index) => Padding(
            padding: EdgeInsets.symmetric(horizontal: widget.horizontalPadding),
            child: _RecordPhotoCard(
              page: widget.pages[index],
              badgeColor: widget.badgeColor,
              badgeTextColor: widget.badgeTextColor,
            ),
          ),
        ),
        // 점은 넘겨도 제자리에 있도록 카드 바깥(PageView 위)에 띄운다.
        Positioned(
          left: 0,
          right: 0,
          bottom: 16,
          child: IgnorePointer(
            child: _PageDots(count: widget.pages.length, current: _current),
          ),
        ),
      ],
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.current});

  final int count;
  final int current;

  static const _duration = Duration(milliseconds: 200);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: _duration,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            // 지금 보는 기록의 점은 더 크고 진하게
            width: i == current ? 8 : 6,
            height: i == current ? 8 : 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.bg9.withValues(alpha: i == current ? 1 : 0.45),
              // 밝은 사진 위에서도 점이 묻히지 않게
              boxShadow: [
                BoxShadow(
                  color: AppColors.bg0.withValues(alpha: 0.3),
                  blurRadius: 3,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// 기록 한 장. 시작 사진이 배경이고, 오른쪽 아래의 작은 사진을 누르면 둘이 자리를 바꾼다.
class _RecordPhotoCard extends StatefulWidget {
  const _RecordPhotoCard({
    required this.page,
    required this.badgeColor,
    required this.badgeTextColor,
  });

  final RecordPage page;
  final Color badgeColor;
  final Color badgeTextColor;

  @override
  State<_RecordPhotoCard> createState() => _RecordPhotoCardState();
}

class _RecordPhotoCardState extends State<_RecordPhotoCard> {
  bool _isEndPhotoBackground = false;

  RecordPage get page => widget.page;

  String get _backgroundUrl =>
      _isEndPhotoBackground ? page.endImageUrl : page.startImageUrl;

  String get _thumbnailUrl =>
      _isEndPhotoBackground ? page.startImageUrl : page.endImageUrl;

  void _swapPhotos() =>
      setState(() => _isEndPhotoBackground = !_isEndPhotoBackground);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // 두 사진이 각각 "큰 자리"와 "작은 자리"를 오가며 서로 바꾼다.
          final bigRect = Rect.fromLTWH(
            0,
            0,
            constraints.maxWidth,
            constraints.maxHeight,
          );
          final smallRect = Rect.fromLTWH(
            constraints.maxWidth - _thumbnailWidth - _thumbnailMargin,
            constraints.maxHeight - _thumbnailHeight - _thumbnailMargin,
            _thumbnailWidth,
            _thumbnailHeight,
          );

          return Stack(
            fit: StackFit.expand,
            children: [
              // 작은 사진이 큰 사진 위에 오도록 배경이 되는 쪽을 먼저 그린다.
              // 키가 있어서 순서가 바뀌어도 애니메이션은 이어진다.
              // 시작·끝 사진에 각각 고정 키를 줘서, 자리가 바뀌어도 같은 위젯이
              // 그대로 움직이며 애니메이션이 이어진다(두 주소가 같아도 안전).
              for (final (key, url, isBackground) in [
                (_isEndPhotoBackground ? 'end' : 'start', _backgroundUrl, true),
                (_isEndPhotoBackground ? 'start' : 'end', _thumbnailUrl, false),
              ])
                _SwappablePhoto(
                  key: ValueKey(key),
                  imageUrl: url,
                  rect: isBackground ? bigRect : smallRect,
                  isBackground: isBackground,
                  onTap: _swapPhotos,
                ),
              _buildContent(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildContent() {
    final postedAt = page.postedAt;
    final dateLabel = [
      _formatDate(page.recordDate),
      if (postedAt != null) formatPostedAgo(postedAt),
    ].where((part) => part.isNotEmpty).join(' · ');

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (page.comment case final comment? when comment.isNotEmpty) ...[
            Text(
              comment,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.bg9,
              ),
            ),
            const SizedBox(height: 16),
          ],
          Text(
            dateLabel,
            style: const TextStyle(fontSize: 14, color: AppColors.bg9),
          ),
          const SizedBox(height: 4),
          Text(
            formatSeconds(page.durationSec),
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.bg9,
            ),
          ),
          const SizedBox(height: 16),
          _ExerciseBadge(
            label: page.exerciseType,
            color: widget.badgeColor,
            textColor: widget.badgeTextColor,
          ),
        ],
      ),
    );
  }

  // "2026-12-14" -> "12/14"
  String _formatDate(String isoDate) {
    if (isoDate.length < 10) return '';
    final month = int.tryParse(isoDate.substring(5, 7)) ?? 0;
    final day = int.tryParse(isoDate.substring(8, 10)) ?? 0;
    return '$month/$day';
  }
}

class _ExerciseBadge extends StatelessWidget {
  const _ExerciseBadge({
    required this.label,
    required this.color,
    required this.textColor,
  });

  final String label;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(50),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}

// 큰 자리와 작은 자리를 오가는 사진. 자리를 옮기는 모습이 그대로 보인다.
class _SwappablePhoto extends StatelessWidget {
  const _SwappablePhoto({
    super.key,
    required this.imageUrl,
    required this.rect,
    required this.isBackground,
    required this.onTap,
  });

  final String imageUrl;
  final Rect rect;
  final bool isBackground;
  final VoidCallback onTap;

  static const _duration = Duration(milliseconds: 350);

  @override
  Widget build(BuildContext context) {
    return AnimatedPositioned(
      duration: _duration,
      curve: Curves.easeInOut,
      left: rect.left,
      top: rect.top,
      width: rect.width,
      height: rect.height,
      child: GestureDetector(
        // 작은 사진을 누르면 두 사진이 자리를 바꾼다.
        onTap: isBackground ? null : onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    Container(color: AppColors.bg2),
              ),
              // 배경일 때만 글씨가 묻히지 않게 어둡게 덮는다.
              AnimatedOpacity(
                duration: _duration,
                opacity: isBackground ? 1 : 0,
                child: Container(color: AppColors.bg0.withValues(alpha: 0.35)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
