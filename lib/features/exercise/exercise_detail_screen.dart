import 'package:sporit_app/shared/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/workout_record.dart';
import '../../core/services/record_service.dart';
import '../../core/utils/kst_date.dart';
import '../../shared/app_colors.dart';
import '../../shared/widgets/record_pager.dart';

// 선호 운동 하나의 오늘 기록을 넘겨 보는 화면. 그룹 기록 상세와 같은 모양이고
// 댓글만 없다. 처음에는 가장 최근 기록이 보인다.
class ExerciseDetailScreen extends StatefulWidget {
  const ExerciseDetailScreen({
    super.key,
    required this.exerciseType,
    required this.color,
  });

  final String exerciseType;
  final Color color;

  @override
  State<ExerciseDetailScreen> createState() => _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends State<ExerciseDetailScreen> {
  // 이 종목의 오늘 기록. 오래된 것부터 최신 순이다.
  List<WorkoutRecord> _todayRecords = const [];
  bool _isLoading = true;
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
      final recent = await RecordService.instance.fetchRecent(
        exerciseType: widget.exerciseType,
      );
      if (!mounted) return;

      // 서버는 최근 7일치를 주므로 오늘(KST) 것만 고른다.
      final today = kstToday();
      final todayKey =
          '${today.year.toString().padLeft(4, '0')}-'
          '${today.month.toString().padLeft(2, '0')}-'
          '${today.day.toString().padLeft(2, '0')}';
      final todayRecords =
          recent.records
              .where((record) => record.recordDate == todayKey)
              .toList()
            ..sort((a, b) {
              final aAt = a.createdAt, bAt = b.createdAt;
              if (aAt == null || bAt == null) return 0;
              return aAt.compareTo(bAt);
            });

      setState(() {
        _todayRecords = todayRecords;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = '$e';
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
        foregroundColor: textColor,
        titleSpacing: 0,
        title: Text(
          widget.exerciseType,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => context.pop(),
        ),
        actions: [
          // TODO: 종목 메뉴(이름/색 수정, 삭제) 구현
          IconButton(icon: const Icon(Icons.more_vert), onPressed: null),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _loadError!,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: textColor),
                    ),
                    const SizedBox(height: 16),
                    TextButton(onPressed: _load, child: const Text('다시 시도')),
                  ],
                ),
              ),
            )
          // 그룹 게시물 상세와 같은 비율로 보이도록 여백을 맞춘다.
          // 좌우 여백은 넘겨보기가 카드마다 따로 준다(넘길 때 카드 사이 틈).
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 20, 0, 68),
                child: _todayRecords.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: const _EmptyTodayCard(),
                      )
                    : RecordPager(
                        pages: [
                          for (final record in _todayRecords)
                            RecordPage(
                              startImageUrl: record.startImageUrl,
                              endImageUrl: record.endImageUrl,
                              recordDate: record.recordDate,
                              durationSec: record.durationSec,
                              exerciseType: record.exerciseType,
                              postedAt: record.createdAt,
                              comment: record.comment,
                            ),
                        ],
                        badgeColor: visibleColor(context, widget.color),
                        badgeTextColor: AppColors.bg9,
                      ),
              ),
            ),
    );
  }
}

// 오늘 이 종목 기록이 아직 없을 때의 빈 카드.
class _EmptyTodayCard extends StatelessWidget {
  const _EmptyTodayCard();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? AppColors.bg1 : AppColors.bg7,
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: const Text(
        '오늘은 아직 기록이 없어요',
        style: TextStyle(fontSize: 14, color: AppColors.bg4),
      ),
    );
  }
}
