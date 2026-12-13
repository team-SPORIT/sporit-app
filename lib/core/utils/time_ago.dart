// 게시한 지 얼마나 됐는지. 1시간 안이면 분, 그 이상이면 시간으로 보여준다.
// 피드는 오늘 올린 기록만 보여주므로 24시간을 넘는 경우는 없다.
String formatPostedAgo(DateTime postedAt, {DateTime? now}) {
  final diff = (now ?? DateTime.now()).difference(postedAt);
  if (diff.inMinutes < 1) return '방금 전';
  if (diff.inHours < 1) return '${diff.inMinutes}분 전';
  return '${diff.inHours}시간 전';
}
