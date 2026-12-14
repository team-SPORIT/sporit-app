import 'package:flutter/material.dart';

import 'app_colors.dart';

// 이번 주 운동 시간에 따라 불꽃 색이 올라간다. 불이 뜨거워질수록 노랑 -> 빨강 ->
// 보라 -> 파랑으로 가는 실제 불꽃 색 순서를 따른다.
//
// 기준 시간은 주간 누적이다. 주 6시간을 최고 단계(파랑)로 두고,
// 운동 시간이 0초일 때만 불이 꺼진 회색이고, 1초라도 하면 노랑으로 켜진다.
// 처음 1시간은 30분마다, 그 뒤로는 1시간마다 한 단계씩 올라간다.
// 세계보건기구 권장 운동량(주 2시간 30분)을 채우면 빨강 단계에 있다.
class _FireLevel {
  const _FireLevel(this.minSeconds, this.color);

  final int minSeconds;
  final Color color;
}

const _minute = 60;
const _hour = 60 * _minute;

const _fireLevels = [
  _FireLevel(0, AppColors.bg4), // 아직 안 함 (꺼진 불)
  _FireLevel(1, AppColors.fire_yellow), // 1초
  _FireLevel(30 * _minute, AppColors.fire_orange), // 30분
  _FireLevel(1 * _hour, AppColors.fire_coral), // 1시간
  _FireLevel(2 * _hour, AppColors.fire_red), // 2시간
  _FireLevel(3 * _hour, AppColors.fire_violet), // 3시간
  _FireLevel(4 * _hour, AppColors.fire_purple), // 4시간
  _FireLevel(5 * _hour, AppColors.fire_navy), // 5시간
  _FireLevel(6 * _hour, AppColors.fire_blue), // 6시간 (최고 단계)
];

// 이번 주 운동 시간(초)에 해당하는 불꽃 색
Color fireColorForSeconds(int seconds) =>
    _fireLevels[fireLevelForSeconds(seconds)].color;

// 이번 주 운동 시간(초)에 해당하는 불꽃 단계. 0은 꺼진 불(회색),
// 1~8은 노랑부터 파랑까지이고 assets/img/fire/lv1~lv8 애니메이션과 짝이 맞는다.
int fireLevelForSeconds(int seconds) {
  var level = 0;
  for (var i = 0; i < _fireLevels.length; i++) {
    if (seconds < _fireLevels[i].minSeconds) break;
    level = i;
  }
  return level;
}
