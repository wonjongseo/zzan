import '../core/l10n.dart';

const challengeGames = {1, 12, 13, 14, 15, 17, 18, 19, 20, 27, 30};

String challengeDescription(int id) => switch (id) {
  1 => tx('차례당 3초', '1人3秒', 'Three seconds per turn'),
  12 => tx('3초 스프린트', '3秒スプリント', 'Three-second sprint'),
  13 => tx('1.5배 빠른 작은 과녁', '1.5倍速の小さい的', 'Smaller, 1.5× faster targets'),
  14 => tx('8초 색상 도전', '8秒カラー', 'Eight-second color challenge'),
  15 => tx('불빛 7개, 입력 12초', '7回の光、入力12秒', 'Seven flashes, twelve seconds to enter'),
  17 => tx('4초 스와이프 도전', '4秒フリック', 'Four-second flick challenge'),
  18 => tx('제한 시간 20초', '制限20秒', 'Twenty-second limit'),
  19 => tx('과녁이 0.32초마다 이동', '0.32秒ごとに移動', 'Target moves every 0.32s'),
  20 => tx('더 강한 공의 흔들림', 'ボールの揺れが強い', 'Stronger ball drift'),
  27 => tx('중앙 장애물을 피해 튕기기', '中央の障害物を避ける', 'Flick around a central bumper'),
  30 => tx('더 낮은 숨겨진 침몰 한계', '隠れた沈没ラインが低い', 'Lower hidden sinking threshold'),
  _ => '',
};
