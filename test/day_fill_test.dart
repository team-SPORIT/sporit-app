import 'package:flutter_test/flutter_test.dart';
import 'package:sporit_app/features/calendar/day_fill.dart';

// 결과 순서: 왼쪽 위, 오른쪽 위, 왼쪽 아래, 오른쪽 아래. 'a'가 가장 오래 한 종목.
void main() {
  test('기록이 없으면 칠하지 않는다', () {
    expect(dayQuadrants<String>([]), isEmpty);
  });

  test('1개면 칸 전체', () {
    expect(dayQuadrants(['a']), ['a', 'a', 'a', 'a']);
  });

  test('2개면 왼쪽 위 1칸, 나머지 3칸은 가장 오래 한 종목', () {
    expect(dayQuadrants(['a', 'b']), ['b', 'a', 'a', 'a']);
  });

  test('3개면 왼쪽 위·왼쪽 아래 1칸씩, 오른쪽 절반은 가장 오래 한 종목', () {
    expect(dayQuadrants(['a', 'b', 'c']), ['b', 'a', 'c', 'a']);
  });

  test('4개면 한 칸씩, 가장 오래 한 종목은 오른쪽 아래', () {
    expect(dayQuadrants(['a', 'b', 'c', 'd']), ['b', 'd', 'c', 'a']);
  });

  test('5개 이상이면 오래 한 4개만', () {
    expect(dayQuadrants(['a', 'b', 'c', 'd', 'e']), ['b', 'd', 'c', 'a']);
  });
}
