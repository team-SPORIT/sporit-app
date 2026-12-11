// 공유된 기록에 달린 댓글 한 개.
class ShareComment {
  const ShareComment({
    required this.id,
    required this.authorId,
    required this.authorNickname,
    required this.content,
    this.authorProfileImage,
  });

  final String id;
  final String authorId;
  final String authorNickname;
  final String content;
  final String? authorProfileImage;

  factory ShareComment.fromJson(Map<String, dynamic> json) {
    final author = json['profiles'] as Map<String, dynamic>? ?? const {};
    return ShareComment(
      // BigInt라 서버가 문자열로 보내지만, 숫자로 와도 문제없게 한다.
      id: json['id'].toString(),
      authorId: json['user_id'] as String? ?? '',
      authorNickname: author['nickname'] as String? ?? '',
      authorProfileImage: author['profile_image'] as String?,
      content: json['content'] as String? ?? '',
    );
  }
}
