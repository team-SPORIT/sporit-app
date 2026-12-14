import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/group_feed.dart';
import '../../core/services/comment_service.dart';
import '../../shared/app_colors.dart';
import '../../shared/widgets/record_pager.dart';
import 'widgets/comment_input_bar.dart';
import 'widgets/comments_sheet.dart';

// 하단 댓글줄의 위아래 여백
const _barVerticalPadding = 16.0;

// 그룹 멤버 한 명이 오늘 올린 기록들의 상세.
// 기록을 옆으로 넘겨 볼 수 있고 처음에는 가장 최근 기록이 보인다(RecordPager).
// 사진 아래에는 댓글줄(댓글 모두 보기 아이콘 + 입력칸)이 있다. 입력칸을 누르면
// 아이콘이 사라지고 입력칸이 가로를 꽉 채운 채 키보드 바로 위에 붙는다.
class ShareDetailScreen extends StatefulWidget {
  const ShareDetailScreen({super.key, required this.shares});

  // 오래된 것부터 최신 순. 모두 같은 멤버의 기록이다.
  final List<FeedShare> shares;

  @override
  State<ShareDetailScreen> createState() => _ShareDetailScreenState();
}

class _ShareDetailScreenState extends State<ShareDetailScreen> {
  // 지금 보고 있는 기록. 댓글은 이 기록에 달린다.
  late int _currentIndex = widget.shares.length - 1;

  final _commentController = TextEditingController();
  final _commentFocusNode = FocusNode();
  bool _isSendingComment = false;

  // 댓글 시트가 열려 있는 동안에는 시트의 키보드에 이 화면 댓글줄이 딸려
  // 올라가지 않게 한다.
  bool _isCommentsSheetOpen = false;

  // 직전 build 때 키보드가 떠 있었는지. 안드로이드 뒤로가기처럼 포커스는 둔 채
  // 키보드만 내려가는 경우를 잡아서 댓글 아이콘을 다시 보여주기 위해 쓴다.
  bool _wasKeyboardVisible = false;

  @override
  void initState() {
    super.initState();
    _commentFocusNode.addListener(_handleFocusChanged);
  }

  @override
  void dispose() {
    _commentFocusNode.removeListener(_handleFocusChanged);
    _commentFocusNode.dispose();
    _commentController.dispose();
    super.dispose();
  }

  void _handleFocusChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _openComments() async {
    _commentFocusNode.unfocus();
    setState(() => _isCommentsSheetOpen = true);
    await showCommentsSheet(context, shareId: share.shareId);
    if (mounted) setState(() => _isCommentsSheetOpen = false);
  }

  Future<void> _submitComment() async {
    final content = _commentController.text.trim();
    if (content.isEmpty || _isSendingComment) return;

    setState(() => _isSendingComment = true);
    try {
      await CommentService.instance.create(share.shareId, content);
      if (!mounted) return;
      _commentController.clear();
      _commentFocusNode.unfocus();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('댓글을 남겼어요'),
          action: SnackBarAction(label: '보기', onPressed: _openComments),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e'.replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _isSendingComment = false);
    }
  }

  FeedShare get share => widget.shares[_currentIndex];

  List<RecordPage> get _pages => [
    for (final share in widget.shares)
      RecordPage(
        startImageUrl: share.startImageUrl,
        endImageUrl: share.endImageUrl,
        recordDate: share.recordDate,
        durationSec: share.durationSec,
        exerciseType: share.exerciseType,
        postedAt: share.sharedAt,
        comment: share.comment,
      ),
  ];

  void _showNotReady(BuildContext context) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('아직 준비 중인 기능이에요')));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.bg9 : AppColors.bg1;
    final bodyColor = isDark ? AppColors.bg0 : AppColors.bg8;

    final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;
    final isKeyboardVisible = keyboardHeight > 0;
    if (_wasKeyboardVisible &&
        !isKeyboardVisible &&
        _commentFocusNode.hasFocus) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _commentFocusNode.unfocus(),
      );
    }
    _wasKeyboardVisible = isKeyboardVisible;

    final isComposing = _commentFocusNode.hasFocus;
    // 사진은 키보드가 올라와도 그대로 두고, 댓글줄만 키보드 위로 띄운다.
    // 그래서 사진 아래에는 키보드와 상관없는 여백(viewPadding)을 쓴다.
    final safeBottom = MediaQuery.viewPaddingOf(context).bottom;
    const barHeight = commentFieldHeight + _barVerticalPadding * 2;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: bodyColor,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.bg0 : AppColors.bg9,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        foregroundColor: textColor,
        shape: Border(
          bottom: BorderSide(
            color: isDark ? AppColors.bg2 : AppColors.bg6,
            width: 0.5,
          ),
        ),
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Row(
          children: [
            _AuthorAvatar(imageUrl: share.authorProfileImage),
            const SizedBox(width: 8),
            Text(
              share.authorNickname,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: () => _showNotReady(context),
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Padding(
              // 아래쪽은 댓글줄과 홈 인디케이터(갤럭시 제스처 바) 자리를 비워둔다.
              // 좌우 여백은 넘겨보기가 카드마다 따로 준다(넘길 때 카드 사이 틈).
              padding: EdgeInsets.fromLTRB(0, 20, 0, barHeight + safeBottom),
              child: RecordPager(
                pages: _pages,
                badgeColor: Theme.of(context).colorScheme.primary,
                badgeTextColor: Theme.of(context).colorScheme.onPrimary,
                onPageChanged: (index) => setState(() => _currentIndex = index),
              ),
            ),
          ),
          // 댓글줄은 항상 화면 맨 아래에 붙여두고, 아래 여백을 키보드 높이만큼
          // 늘려서 입력칸을 키보드 위로 올린다. 그러면 배경이 키보드 뒤까지
          // 화면 끝까지 덮여 사진이 비쳐 보이지 않는다.
          // 여백은 "키보드 높이"와 "평소 여백" 중 큰 값이라, 키보드가 움직이는
          // 동안에도 값이 끊기지 않고 이어져 요소들이 튀지 않는다.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              decoration: BoxDecoration(
                color: bodyColor,
                border: Border(
                  top: BorderSide(
                    // 키보드가 떠서 사진 위에 겹칠 때만 경계선을 보여준다.
                    color: isKeyboardVisible
                        ? (isDark ? AppColors.bg2 : AppColors.bg6)
                        : Colors.transparent,
                    width: 0.5,
                  ),
                ),
              ),
              padding: EdgeInsets.fromLTRB(
                20,
                _barVerticalPadding,
                20,
                math.max(
                  (_isCommentsSheetOpen ? 0 : keyboardHeight) + 8,
                  _barVerticalPadding + safeBottom,
                ),
              ),
              child: CommentInputBar(
                controller: _commentController,
                focusNode: _commentFocusNode,
                hintText: '댓글을 입력 해주세요',
                isSending: _isSendingComment,
                onSubmit: _submitComment,
                // 입력하는 동안에는 아이콘을 숨겨 입력칸이 가로를 꽉 채운다.
                onOpenComments: isComposing ? null : _openComments,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthorAvatar extends StatelessWidget {
  const _AuthorAvatar({required this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    return Container(
      width: 28,
      height: 28,
      decoration: const BoxDecoration(
        color: AppColors.bg4,
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: url == null
          ? null
          : Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  const SizedBox.shrink(),
            ),
    );
  }
}
