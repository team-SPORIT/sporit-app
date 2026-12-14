import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/models/share_comment.dart';
import '../../../core/services/comment_service.dart';
import '../../../shared/app_colors.dart';
import 'comment_input_bar.dart';

// 아래에서 올라오는 댓글 목록 시트. 맨 아래에 댓글 입력칸이 있고,
// 입력칸을 누르면 키보드 바로 위로 따라 올라간다.
Future<void> showCommentsSheet(
  BuildContext context, {
  required String shareId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => CommentsSheet(shareId: shareId),
  );
}

class CommentsSheet extends StatefulWidget {
  const CommentsSheet({super.key, required this.shareId});

  final String shareId;

  @override
  State<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<CommentsSheet> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final _scrollController = ScrollController();

  List<ShareComment>? _comments;
  String? _loadError;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _comments = null;
      _loadError = null;
    });
    try {
      final comments = await CommentService.instance.fetchAll(widget.shareId);
      if (!mounted) return;
      setState(() => _comments = comments);
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadError = '$e'.replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _submit() async {
    final content = _controller.text.trim();
    if (content.isEmpty || _isSending) return;

    setState(() => _isSending = true);
    try {
      final created = await CommentService.instance.create(
        widget.shareId,
        content,
      );
      if (!mounted) return;
      _controller.clear();
      setState(() => _comments = [...?_comments, created]);
      // 방금 단 댓글이 보이도록 맨 아래로 내린다.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scrollController.hasClients) return;
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e'.replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.bg9 : AppColors.bg1;
    final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;
    final safeBottom = MediaQuery.viewPaddingOf(context).bottom;
    final sheetColor = isDark ? AppColors.bg1 : AppColors.bg9;

    return Container(
      // 시트 높이는 고정하고, 키보드가 올라오면 목록이 줄어들며
      // 입력칸이 키보드 바로 위에 붙는다.
      height: MediaQuery.sizeOf(context).height * 0.7,
      decoration: BoxDecoration(
        color: sheetColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.bg4,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '댓글',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(child: _buildList(textColor)),
          Container(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: isDark ? AppColors.bg2 : AppColors.bg6,
                  width: 0.5,
                ),
              ),
            ),
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              // 시트 배경이 키보드 뒤까지 덮도록 시트는 그대로 두고, 입력줄
              // 아래 여백만 키보드 높이만큼 늘린다. "키보드 높이"와 "평소 여백"
              // 중 큰 값이라 키보드가 움직이는 동안 끊기지 않고 이어진다.
              math.max(keyboardHeight + 12, 12 + safeBottom),
            ),
            child: CommentInputBar(
              controller: _controller,
              focusNode: _focusNode,
              hintText: '하고싶은 말을 적어주세요',
              isSending: _isSending,
              onSubmit: _submit,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(Color textColor) {
    final error = _loadError;
    if (error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(error, style: TextStyle(fontSize: 14, color: textColor)),
            TextButton(onPressed: _load, child: const Text('다시 시도')),
          ],
        ),
      );
    }

    final comments = _comments;
    if (comments == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (comments.isEmpty) {
      return const Center(
        child: Text(
          '아직 댓글이 없어요\n첫 댓글을 남겨보세요',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: AppColors.bg4),
        ),
      );
    }

    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      itemCount: comments.length,
      separatorBuilder: (_, _) => const SizedBox(height: 24),
      itemBuilder: (context, index) =>
          _CommentTile(comment: comments[index], textColor: textColor),
    );
  }
}

// 댓글 한 개. 왼쪽에 프로필 사진, 오른쪽에 이름과 내용을 바짝 붙여 쌓는다.
const _avatarSize = 32.0;
const _avatarGap = 12.0;

class _CommentTile extends StatelessWidget {
  const _CommentTile({required this.comment, required this.textColor});

  final ShareComment comment;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    final imageUrl = comment.authorProfileImage;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: _avatarSize,
          height: _avatarSize,
          decoration: const BoxDecoration(
            color: AppColors.bg6,
            shape: BoxShape.circle,
          ),
          clipBehavior: Clip.antiAlias,
          child: imageUrl == null
              ? null
              : Image.network(
                  imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      const SizedBox.shrink(),
                ),
        ),
        const SizedBox(width: _avatarGap),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                comment.authorNickname,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                comment.content,
                style: TextStyle(fontSize: 14, color: textColor, height: 1.3),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
