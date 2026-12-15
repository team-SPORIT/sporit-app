import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart' show MediaType;

import '../constants/api.dart';
import '../models/recent_records.dart';
import 'auth_service.dart';

// 캘린더 하루 칸에 칠할 운동 한 건. 종목 이름과 운동 시간(초).
typedef DayExercise = ({String exerciseType, int durationSec});

class RecordService {
  RecordService._();

  static final RecordService instance = RecordService._();

  // 최근 7일 기록. 종목 이름을 주면 그 종목만 받아온다.
  // 월별 조회(/records/me)와 달리 camelCase이고 시작/종료 사진이 모두 들어 있다.
  Future<RecentRecords> fetchRecent({String? exerciseType}) async {
    final uri = Uri.parse(Api.recordsRecent).replace(
      queryParameters: exerciseType == null
          ? null
          : {'exerciseType': exerciseType},
    );

    final response = await http.get(
      uri,
      headers: AuthService.instance.authHeaders(),
    );

    if (response.statusCode >= 400) {
      throw Exception('최근 기록을 불러오지 못했어요 (${response.statusCode})');
    }

    final body = jsonDecode(utf8.decode(response.bodyBytes));
    return RecentRecords.fromJson(body as Map<String, dynamic>);
  }

  // 한 달치 기록을 날짜별로 묶어서 돌려준다 (캘린더용).
  // 키는 일(day), 값은 그날 한 운동들을 올린 순서대로(같은 종목이 여러 번이면 중복).
  Future<Map<int, List<DayExercise>>> fetchMonthlyDays(
    int year,
    int month,
  ) async {
    final uri = Uri.parse(
      Api.recordsMe,
    ).replace(queryParameters: {'year': '$year', 'month': '$month'});

    final response = await http.get(
      uri,
      headers: AuthService.instance.authHeaders(),
    );

    if (response.statusCode >= 400) {
      throw Exception('기록을 불러오지 못했어요 (${response.statusCode})');
    }

    final body = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
    final records = body.cast<Map<String, dynamic>>().toList()
      // 서버는 날짜로만 정렬해서 같은 날 안의 순서가 매번 같다는 보장이 없다.
      // 운동 시간이 같은 종목끼리 칸 자리가 바뀌지 않도록 올린 순서로 맞춘다.
      // created_at은 서버가 같은 형식(ISO, UTC)으로 주므로 문자열 비교로 충분하다.
      ..sort(
        (a, b) => (a['created_at'] as String? ?? '').compareTo(
          b['created_at'] as String? ?? '',
        ),
      );

    final days = <int, List<DayExercise>>{};
    for (final record in records) {
      // record_date는 "2026-08-14T00:00:00.000Z" 형태의 KST 날짜라, 시간대 변환
      // 없이 문자열에서 일자만 읽어야 하루 밀리지 않는다.
      final date = record['record_date'] as String? ?? '';
      if (date.length < 10) continue;
      final day = int.parse(date.substring(8, 10));
      days.putIfAbsent(day, () => []).add((
        exerciseType: record['exercise_type'] as String? ?? '',
        durationSec: (record['duration_sec'] as num?)?.toInt() ?? 0,
      ));
    }
    return days;
  }

  // 운동 기록 작성. 서버가 시작/종료 사진 두 장을 모두 요구한다.
  // 만들어진 기록의 id를 돌려준다(그룹에 공유할 때 쓴다).
  Future<String> create({
    required String startPhotoPath,
    required String endPhotoPath,
    required String exerciseId,
    required Duration duration,
    String? comment,
  }) async {
    final request = http.MultipartRequest('POST', Uri.parse(Api.records))
      ..headers.addAll(AuthService.instance.authHeaders())
      ..fields['exerciseId'] = exerciseId
      ..fields['durationSec'] = '${duration.inSeconds}'
      ..files.add(await _imageFile('startFile', startPhotoPath))
      ..files.add(await _imageFile('endFile', endPhotoPath));

    final trimmedComment = comment?.trim();
    if (trimmedComment != null && trimmedComment.isNotEmpty) {
      request.fields['comment'] = trimmedComment;
    }

    final response = await http.Response.fromStream(await request.send());

    if (response.statusCode >= 400) {
      throw Exception('기록 저장에 실패했어요 (${response.statusCode})');
    }

    final body = jsonDecode(utf8.decode(response.bodyBytes));
    return (body as Map<String, dynamic>)['id'].toString();
  }

  Future<http.MultipartFile> _imageFile(String field, String path) async {
    final extension = path.split('.').last.toLowerCase();
    final subtype = extension == 'png'
        ? 'png'
        : (extension == 'webp' ? 'webp' : 'jpeg');

    return http.MultipartFile.fromPath(
      field,
      path,
      // 형식을 명시하지 않으면 octet-stream으로 올라가 서버 검증에 걸린다.
      contentType: MediaType('image', subtype),
    );
  }
}
