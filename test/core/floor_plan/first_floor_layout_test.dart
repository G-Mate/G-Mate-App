import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/core/floor_plan/first_floor_layout.dart';

void main() {
  test('시퀀스 이름은 평면도 방과 이어진다', () {
    expect(FirstFloorLayout.roomKeyForName('교장실'), 'principal_office');
    // 칸 안 글자가 줄바꿈으로 나뉜 방도 줄 하나나 전체로 찾는다.
    expect(FirstFloorLayout.roomKeyForName('보건실'), 'health_room');
    expect(FirstFloorLayout.roomKeyForName(' 교 장 실 '), 'principal_office');
    // 앞뒤에 단어가 붙어도 방 이름 단어로 찾는다.
    expect(FirstFloorLayout.roomKeyForName('1층 교장실'), 'principal_office');
    expect(FirstFloorLayout.roomKeyForName('없는 방'), isNull);
    expect(FirstFloorLayout.roomKeyForName(''), isNull);
  });

  test('충전 위치에서 본관 서쪽 방은 가운데 복도를 지나 서쪽 복도로 간다', () {
    final route = FirstFloorLayout.route(to: 'admin_office')!;
    expect(route.first, FirstFloorLayout.homeBase);
    expect(route, contains(const Offset(506, 346)));
    expect(route.last, FirstFloorLayout.room('admin_office')!.door);
  });

  test('같은 복도의 방끼리는 복도를 따라 바로 간다', () {
    final route = FirstFloorLayout.route(
      from: 'teachers_office',
      to: 'ai_service_lab',
    )!;
    expect(route, [
      const Offset(731, 375),
      const Offset(731, 402),
      const Offset(1087, 402),
      const Offset(1087, 375),
    ]);
  });

  test('평면도에 없는 장소는 경로가 없다', () {
    expect(FirstFloorLayout.route(to: 'rooftop'), isNull);
    expect(FirstFloorLayout.room(null), isNull);
  });
}
