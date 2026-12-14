import 'package:flutter/material.dart';

import '../app_colors.dart';

// 드롭다운 메뉴의 항목 하나. color를 주면 그 색으로 글자를 쓴다(예: 나가기는 빨강).
class AppMenuItem<T> {
  const AppMenuItem(this.value, this.label, {this.color});

  final T value;
  final String label;
  final Color? color;
}

// 버튼 바로 아래에 오른쪽 끝을 버튼에 맞춰 펼쳐지는 메뉴. 홈의 + 버튼,
// 그룹 화면의 ⋮ 버튼이 같이 쓴다. [anchorContext]는 버튼 자신의 context여야 한다.
// 고른 항목의 value를 돌려주고, 바깥을 눌러 닫으면 null.
Future<T?> showAppDropdownMenu<T>({
  required BuildContext anchorContext,
  required List<AppMenuItem<T>> items,
  double width = 140,
}) async {
  final button = anchorContext.findRenderObject() as RenderBox?;
  final overlay =
      Navigator.of(anchorContext).overlay?.context.findRenderObject()
          as RenderBox?;
  if (button == null || overlay == null) return null;

  const gap = Offset(0, 4);
  final position = RelativeRect.fromRect(
    Rect.fromPoints(
      button.localToGlobal(
        button.size.bottomLeft(Offset.zero) + gap,
        ancestor: overlay,
      ),
      button.localToGlobal(
        button.size.bottomRight(Offset.zero) + gap,
        ancestor: overlay,
      ),
    ),
    Offset.zero & overlay.size,
  );

  final isDark = Theme.of(anchorContext).brightness == Brightness.dark;
  final textColor = isDark ? AppColors.bg9 : AppColors.bg0;

  return showMenu<T>(
    context: anchorContext,
    position: position,
    color: isDark ? AppColors.bg0 : AppColors.bg9,
    elevation: 0,
    constraints: BoxConstraints(minWidth: width, maxWidth: width),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: const BorderSide(color: AppColors.bg4),
    ),
    items: [
      for (final (index, item) in items.indexed) ...[
        if (index > 0) const PopupMenuDivider(height: 1, color: AppColors.bg3),
        PopupMenuItem<T>(
          value: item.value,
          height: 42,
          child: Center(
            child: Text(
              item.label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: item.color ?? textColor,
              ),
            ),
          ),
        ),
      ],
    ],
  );
}
