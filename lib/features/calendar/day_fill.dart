// 달력 하루 칸을 2×2 네 칸으로 나눠 그날 한 종목 색을 최대 4개까지 보여준다.
//
// [colors]는 그날 오래 한 순서로 정렬돼 있어야 한다(첫 번째가 가장 오래 한 종목).
// 다섯 번째부터는 버린다. 나머지 종목이 왼쪽 위부터 세로 순서로 한 칸씩 차지하고,
// 가장 오래 한 종목이 남는 칸을 모두 가져간다.
//   1개: 칸 전체
//   2개: 왼쪽 위 1칸 + 가장 오래 한 종목 3칸
//   3개: 왼쪽 위·왼쪽 아래 1칸씩 + 가장 오래 한 종목 오른쪽 절반
//   4개: 한 칸씩 (가장 오래 한 종목은 오른쪽 아래)
//
// 돌려주는 순서는 왼쪽 위, 오른쪽 위, 왼쪽 아래, 오른쪽 아래. 비어 있으면 빈 목록.
// 오른쪽 아래 칸은 항상 가장 오래 한 종목 몫이다.
List<T> dayQuadrants<T>(List<T> colors) {
  if (colors.isEmpty) return const [];

  final quadrants = List<T>.filled(4, colors.first);
  // 왼쪽 위 → 왼쪽 아래 → 오른쪽 위
  const order = [0, 2, 1];
  final others = colors.skip(1).take(order.length).toList();
  for (var i = 0; i < others.length; i++) {
    quadrants[order[i]] = others[i];
  }
  return quadrants;
}
