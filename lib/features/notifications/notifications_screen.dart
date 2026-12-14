import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/app_notification.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/push_service.dart';
import '../../shared/app_colors.dart';
import '../../shared/app_palette.dart';

// 나에게 온 알림 목록. 지금은 그룹 친구가 깨운 알림만 있다.
// 한 줄에 그룹 색 불꽃 / 메시지 / 그룹 이름 / 받은 시각을 보여준다.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<AppNotification> _items = [];
  bool _isLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    // 이 화면을 보고 있는 중에 새 알림이 오면 목록을 다시 받는다.
    PushService.instance.receivedCount.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    PushService.instance.receivedCount.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final items = await NotificationService.instance.fetchMine();
      if (!mounted) return;
      setState(() {
        _items = items;
        _isLoading = false;
        _loadError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = '$e'.replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.bg9 : AppColors.bg1;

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
        // 그룹 화면과 같이 뒤로가기 버튼 폭을 줄여 제목을 왼쪽으로 붙인다.
        leadingWidth: 44,
        titleSpacing: 0,
        title: const Text(
          '알림',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => context.pop(),
        ),
      ),
      body: _buildBody(textColor),
    );
  }

  Widget _buildBody(Color textColor) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    final error = _loadError;
    if (error != null && _items.isEmpty) {
      return _CenterMessage(
        text: error,
        textColor: textColor,
        action: TextButton(
          onPressed: () {
            setState(() => _isLoading = true);
            _load();
          },
          child: const Text('다시 시도'),
        ),
      );
    }

    // 목록이 비어 있어도 당겨서 새로고침할 수 있도록 스크롤 가능한 영역으로 둔다.
    return RefreshIndicator(
      onRefresh: _load,
      child: _items.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: 320,
                  child: _CenterMessage(
                    text: '아직 받은 알림이 없어요',
                    textColor: AppColors.bg4,
                  ),
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
              itemCount: _items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) =>
                  _NotificationTile(item: _items[index], textColor: textColor),
            ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, required this.textColor});

  final AppNotification item;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    final groupColor = visibleColor(context, item.groupColor);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.bg4, width: 0.5),
      ),
      child: Row(
        children: [
          // 흰 로고에 그룹 색을 입힌다.
          Image.asset(
            'assets/img/icon/icon_wh.png',
            width: 36,
            color: groupColor,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 받은 시각은 메시지 줄 오른쪽 끝에 둔다.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: Text(
                        item.message,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: textColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _formatReceivedAt(item.createdAt, DateTime.now()),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.bg4,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                // 그룹 이름은 그룹 색, 깨운 사람은 회색으로 뒤에 붙인다.
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: item.groupName,
                        style: TextStyle(color: groupColor),
                      ),
                      if (item.senderNickname != null)
                        TextSpan(
                          text: ' · ${item.senderNickname}님이 깨웠어요',
                          style: const TextStyle(color: AppColors.bg4),
                        ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// 오늘 받은 알림은 시각("오전 9:41"), 그 전은 날짜("12/13")로 보여준다.
String _formatReceivedAt(DateTime at, DateTime now) {
  final isToday =
      at.year == now.year && at.month == now.month && at.day == now.day;
  if (!isToday) return '${at.month}/${at.day}';

  final period = at.hour < 12 ? '오전' : '오후';
  final hour = at.hour % 12 == 0 ? 12 : at.hour % 12;
  final minute = at.minute.toString().padLeft(2, '0');
  return '$period $hour:$minute';
}

class _CenterMessage extends StatelessWidget {
  const _CenterMessage({
    required this.text,
    required this.textColor,
    this.action,
  });

  final String text;
  final Color textColor;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: textColor),
            ),
            if (action != null) ...[const SizedBox(height: 12), action!],
          ],
        ),
      ),
    );
  }
}
