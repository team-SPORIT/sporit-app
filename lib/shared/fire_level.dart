import 'package:flutter/material.dart';

import 'app_colors.dart';

// 이번 주 운동 시간에 따라 불꽃 색이 올라간다. 불이 뜨거워질수록 노랑 -> 빨강 ->
// 보라 -> 파랑으로 가는 실제 불꽃 색 순서를 따른다.
//
// 기준 시간은 주간 누적이다. 주 6시간을 최고 단계(파랑)로 두고,
// 아직 1분도 안 했으면 불이 꺼진 회색이고, 1분부터 노랑으로 켜진다.
// 처음 1시간은 30분마다, 그 뒤로는 1시간마다 한 단계씩 올라간다.
// 세계보건기구 권장 운동량(주 2시간 30분)을 채우면 빨강 단계에 있다.
class _FireLevel {
  const _FireLevel(this.minMinutes, this.color);

  final int minMinutes;
  final Color color;
}

const _fireLevels = [
  _FireLevel(0, AppColors.bg4), // 아직 안 함 (꺼진 불)
  _FireLevel(1, AppColors.fire_yellow), // 1분
  _FireLevel(30, AppColors.fire_orange), // 30분
  _FireLevel(60, AppColors.fire_coral), // 1시간
  _FireLevel(120, AppColors.fire_red), // 2시간
  _FireLevel(180, AppColors.fire_violet), // 3시간
  _FireLevel(240, AppColors.fire_purple), // 4시간
  _FireLevel(300, AppColors.fire_navy), // 5시간
  _FireLevel(360, AppColors.fire_blue), // 6시간 (최고 단계)
];

// 이번 주 운동 시간(초)에 해당하는 불꽃 색
Color fireColorForSeconds(int seconds) {
  final minutes = seconds ~/ 60;
  var color = _fireLevels.first.color;
  for (final level in _fireLevels) {
    if (minutes < level.minMinutes) break;
    color = level.color;
  }
  return color;
}
