import 'package:flutter/material.dart';

// 앱 공통 색상 팔레트.
//
// 서버(common/constants/palette.constants.ts)와 키·색이 같아야 한다. 서버에서
// GET /categories/colors 로도 받을 수 있지만, 그 요청이 실패해도 색을 고를 수
// 있어야 해서 같은 목록을 앱에도 둔다.
class PaletteEntry {
  const PaletteEntry(this.key, this.color);

  final String key;
  final Color color;
}

const appPalette = [
  PaletteEntry('rose', Color(0xFFFF0060)),
  PaletteEntry('coral', Color(0xFFDE5959)),
  PaletteEntry('red', Color(0xFFD21417)),
  PaletteEntry('crimson', Color(0xFFE63946)),
  PaletteEntry('orange', Color(0xFFF6850C)),
  PaletteEntry('amber', Color(0xFFE57300)),
  PaletteEntry('yellow', Color(0xFFFFC300)),
  PaletteEntry('lime', Color(0xFF97BF16)),
  PaletteEntry('sky', Color(0xFF39B1D1)),
  PaletteEntry('blue', Color(0xFF0079FF)),
  PaletteEntry('purple', Color(0xFF7B2CBF)),
  PaletteEntry('black', Color(0xFF202020)),
];

// 다크 모드 바탕(#1F1F1F)에서 거의 안 보이는 팔레트 색을, 화면에 그릴 때만
// 밝은 색으로 바꿔 보여준다. 저장된 그룹·운동 색은 그대로다.
// 바꾼 색도 바탕과 그 위 흰 글자 양쪽에 대비가 4:1 안팎이 되도록 골랐다.
const _darkModeReplacements = {
  0xFF202020: Color(0xFF808080), // black
  0xFF7B2CBF: Color(0xFFA066DD), // purple
  0xFFD21417: Color(0xFFEE3B3E), // red
};

Color visibleColor(BuildContext context, Color color) {
  if (Theme.of(context).brightness != Brightness.dark) return color;
  return _darkModeReplacements[color.toARGB32()] ?? color;
}
