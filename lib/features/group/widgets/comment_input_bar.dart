import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/services/comment_service.dart';
import '../../../shared/app_colors.dart';

const commentFieldHeight = 48.0;

// 댓글 입력줄. 기록 상세 화면 하단과 댓글 시트 하단에서 같이 쓴다.
// [onOpenComments]를 주면 왼쪽에 "댓글 모두 보기" 아이콘이 붙는다.
class CommentInputBar extends StatelessWidget {
  const CommentInputBar({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hintText,
    required this.isSending,
    required this.onSubmit,
    this.onOpenComments,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hintText;
  final bool isSending;
  final VoidCallback onSubmit;
  final VoidCallback? onOpenComments;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.bg9 : AppColors.bg1;
    final openComments = onOpenComments;

    return Row(
      children: [
        if (openComments != null) ...[
          GestureDetector(
            onTap: openComments,
            behavior: HitTestBehavior.opaque,
            child: SizedBox(
              width: 40,
              height: commentFieldHeight,
              child: Icon(
                Icons.chat_bubble_outline,
                size: 32,
                color: textColor,
              ),
            ),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            minLines: 1,
            maxLines: 3,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => onSubmit(),
            inputFormatters: [
              LengthLimitingTextInputFormatter(CommentService.maxLength),
            ],
            style: TextStyle(fontSize: 14, color: textColor),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: const TextStyle(fontSize: 14, color: AppColors.bg4),
              filled: true,
              fillColor: isDark ? AppColors.bg1 : AppColors.bg9,
              isDense: true,
              contentPadding: const EdgeInsets.fromLTRB(20, 14, 8, 14),
              enabledBorder: _border(isDark ? AppColors.bg3 : AppColors.bg2),
              focusedBorder: _border(textColor),
              suffixIcon: _SendButton(
                controller: controller,
                isSending: isSending,
                onSubmit: onSubmit,
              ),
            ),
          ),
        ),
      ],
    );
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(commentFieldHeight / 2),
    borderSide: BorderSide(color: color, width: 1),
  );
}

// 글자를 입력했을 때만 보이는 보내기 버튼
class _SendButton extends StatelessWidget {
  const _SendButton({
    required this.controller,
    required this.isSending,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final bool isSending;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    if (isSending) {
      return const Padding(
        padding: EdgeInsets.all(14),
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        if (value.text.trim().isEmpty) return const SizedBox.shrink();
        final colorScheme = Theme.of(context).colorScheme;
        return Padding(
          padding: const EdgeInsets.all(6),
          child: Material(
            color: colorScheme.primary,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onSubmit,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(
                  Icons.arrow_upward_rounded,
                  size: 20,
                  color: colorScheme.onPrimary,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
