import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/core/robot/robot_map.dart';

RobotMap _map({List<RobotMapLocation> locations = const []}) => RobotMap(
  png: Uint8List(0),
  width: 100,
  height: 80,
  resolution: 0.05,
  originX: -2,
  originY: -1,
  cropLeft: 10,
  topRow: 90,
  locations: locations,
);

void main() {
  test('실제 좌표를 이미지 픽셀로 바꾼다 (왼쪽은 자른 만큼 빼고, 위아래는 뒤집는다)', () {
    final map = _map();

    // 원점(-2, -1)은 격자 0열 0행 → 이미지 x = 0 - 10, y = 90 - 0.
    expect(map.toImage(-2, -1), const Offset(-10, 90));
    // x가 1m 늘면 20칸, y가 1m 늘면 이미지에서는 20칸 위로.
    expect(map.toImage(-1, 0), const Offset(10, 70));
  });

  test('돌리고 줄이는 변환을 격자 좌표에 적용한다', () {
    // 90도 돌려(x' = -y, y' = x) 절반으로 줄인 뒤 (10, 20)만큼 옮기는 변환.
    final map = RobotMap(
      png: Uint8List(0),
      width: 100,
      height: 80,
      resolution: 0.05,
      originX: 0,
      originY: 0,
      cropLeft: 0,
      topRow: 100,
      a: 0,
      b: -0.5,
      tx: 10,
      c: 0.5,
      d: 0,
      ty: 20,
    );

    // 격자 (x=20칸, y=위에서 100-60=40행) = 실제 (1m, 3m)... 원점(0,0), 해상도 0.05.
    // gx = 1/0.05 = 20, gy = 100 - 3/0.05 = 40 → x' = -0.5*40 + 10 = -10, y' = 0.5*20 + 20 = 30.
    expect(map.toImage(1, 3), const Offset(-10, 30));
  });

  test('이름이 같거나 한쪽이 포함하면 그 저장 위치를 찾는다 (띄어쓰기 무시)', () {
    const principal = RobotMapLocation(name: '교장실', x: 1, y: 2);
    const lab = RobotMapLocation(name: '모바일로보틱스 동아리실', x: 3, y: 4);
    final map = _map(locations: const [principal, lab]);

    expect(map.locationNamed('교장실'), principal);
    expect(map.locationNamed('1층 교장실'), principal);
    expect(map.locationNamed('모바일로보틱스동아리실'), lab);
    expect(map.locationNamed('서버실'), isNull);
    // 영문 대소문자는 구분하지 않는다.
    expect(
      _map(
        locations: const [RobotMapLocation(name: 'ai서비스구현실습실', x: 5, y: 6)],
      ).locationNamed('AI서비스구현 실습실')?.name,
      'ai서비스구현실습실',
    );
    expect(map.locationNamed(''), isNull);
  });

  test('채널 Map에서 지도를 만든다', () {
    final map = RobotMap.fromMap({
      'png': Uint8List.fromList([1, 2, 3]),
      'width': 100,
      'height': 80,
      'resolution': 0.05,
      'originX': -2.0,
      'originY': -1.0,
      'cropLeft': 10,
      'topRow': 90,
      'a': 0.5,
      'b': 0.0,
      'tx': 4.0,
      'c': 0.0,
      'd': 0.5,
      'ty': 6.0,
      'locations': [
        {'name': '교장실', 'x': 1.5, 'y': 2.0},
      ],
    });

    expect(map.width, 100);
    expect(map.a, 0.5);
    expect(map.ty, 6);
    expect(map.png, Uint8List.fromList([1, 2, 3]));
    expect(
      map.locations.single,
      const RobotMapLocation(name: '교장실', x: 1.5, y: 2),
    );
  });
}
