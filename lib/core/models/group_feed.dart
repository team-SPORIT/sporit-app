// GET /groups/:id/feed 응답
class GroupFeed {
  const GroupFeed({required this.isLocked, required this.shares});

  // 내가 오늘 아직 공유하지 않으면 잠겨서 다른 사람 기록이 내려오지 않는다.
  final bool isLocked;
  final List<FeedShare> shares;

  factory GroupFeed.fromJson(Map<String, dynamic> json) {
    return GroupFeed(
      isLocked: json['locked'] as bool? ?? false,
      shares: (json['records'] as List<dynamic>? ?? [])
          .map((item) => FeedShare.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  // 이 멤버가 오늘 올린 기록들. 오래된 것부터 최신 순이다(넘겨보기에서 최신이 맨 오른쪽).
  List<FeedShare> sharesOf(String userId) {
    final mine = shares.where((share) => share.authorId == userId).toList();
    mine.sort((a, b) {
      final aAt = a.sharedAt, bAt = b.sharedAt;
      if (aAt == null || bAt == null) return 0;
      return aAt.compareTo(bAt);
    });
    return mine;
  }

  // 멤버 카드에 보여줄 이 멤버의 가장 최근 기록. 아직 없으면 null.
  FeedShare? shareOf(String userId) {
    final mine = sharesOf(userId);
    return mine.isEmpty ? null : mine.last;
  }
}

// 피드에 올라온 기록 한 건
class FeedShare {
  const FeedShare({
    required this.shareId,
    required this.recordId,
    required this.exerciseType,
    required this.startImageUrl,
    required this.endImageUrl,
    required this.authorId,
    required this.authorNickname,
    required this.commentCount,
    required this.durationSec,
    required this.recordDate,
    this.sharedAt,
    this.comment,
    this.authorProfileImage,
  });

  final String shareId;
  final String recordId;
  final String exerciseType;
  final String startImageUrl;
  final String endImageUrl;
  final String authorId;
  final String authorNickname;
  final int commentCount;
  final int durationSec;
  final String recordDate;

  // 그룹에 올린 시각. "N분 전"과 넘겨보기 순서에 쓴다.
  final DateTime? sharedAt;
  final String? comment;
  final String? authorProfileImage;

  factory FeedShare.fromJson(Map<String, dynamic> json) {
    final author = json['author'] as Map<String, dynamic>? ?? const {};
    return FeedShare(
      shareId: json['shareId'].toString(),
      recordId: json['recordId'].toString(),
      exerciseType: json['exerciseType'] as String? ?? '',
      startImageUrl: json['startImageUrl'] as String? ?? '',
      endImageUrl: json['endImageUrl'] as String? ?? '',
      authorId: author['id'] as String? ?? '',
      authorNickname: author['nickname'] as String? ?? '',
      authorProfileImage: author['profileImage'] as String?,
      commentCount: json['commentCount'] as int? ?? 0,
      durationSec: json['durationSec'] as int? ?? 0,
      // "2026-10-23T00:00:00.000Z" 형태의 KST 날짜. 시간대 변환 없이 앞부분만 쓴다.
      recordDate: (json['recordDate'] as String? ?? '')
          .padRight(10)
          .substring(0, 10),
      sharedAt: DateTime.tryParse(json['sharedAt'] as String? ?? '')?.toLocal(),
      comment: json['comment'] as String?,
    );
  }
}
