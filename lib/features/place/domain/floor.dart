import 'package:equatable/equatable.dart';

/// 장소가 있는 곳의 구분: 건물 안(실내)인지 바깥(실외)인지.
///
/// temi SDK는 센터 zone을 앱에 알려 주지 않아서, 센터 시퀀스 태그의 "실내", "실외"로 구분한다.
enum PlaceArea {
  indoor('실내'),
  outdoor('실외');

  const PlaceArea(this.label);

  /// 화면 글자이자 센터 시퀀스 태그.
  final String label;

  /// 시퀀스 태그 중 실내·실외 태그. 없으면 null.
  static PlaceArea? fromTags(Iterable<String> tags) {
    for (final tag in tags) {
      for (final area in values) {
        if (tag.trim() == area.label) return area;
      }
    }
    return null;
  }
}

/// 층 하나. 센터에서 층마다 지도 하나를 등록한다.
class Floor extends Equatable {
  const Floor({required this.label, this.mapId});

  /// 화면 글자(예: "1층", "지하1층").
  final String label;

  /// 이 층의 temi 지도 id. 지도가 없으면(장소 태그로만 알게 된 층) null.
  final String? mapId;

  /// 이름이 "1층", "1floor", "1F", "B1" 같은 층 표기이면 층 라벨("1층", "지하1층")로 바꾼다.
  /// 층 표기가 아니면 null.
  static String? labelOf(String text) {
    final t = text.trim();
    final up = RegExp(r'^(?:지하\s*(\d+)\s*층)$').firstMatch(t);
    if (up != null) return '지하${up.group(1)}층';
    final basement = RegExp(
      r'^b\s*(\d+)\s*(?:f|floor)?$',
      caseSensitive: false,
    ).firstMatch(t);
    if (basement != null) return '지하${basement.group(1)}층';
    final normal = RegExp(
      r'^(\d+)\s*(?:층|f|floor)$',
      caseSensitive: false,
    ).firstMatch(t);
    if (normal != null) return '${normal.group(1)}층';
    return null;
  }

  /// 시퀀스 태그 중 층 표기. 없으면 null.
  static String? fromTags(Iterable<String> tags) {
    for (final tag in tags) {
      final label = labelOf(tag);
      if (label != null) return label;
    }
    return null;
  }

  /// 층 순서: 지하, 1층, 2층… 순. 층 표기가 아닌 라벨은 뒤로.
  static int compareLabels(String a, String b) =>
      _order(a).compareTo(_order(b));

  static int _order(String label) {
    final basement = RegExp(r'^지하(\d+)층$').firstMatch(label);
    if (basement != null) return -int.parse(basement.group(1)!);
    final normal = RegExp(r'^(\d+)층$').firstMatch(label);
    if (normal != null) return int.parse(normal.group(1)!);
    return 1 << 30;
  }

  @override
  List<Object?> get props => [label, mapId];
}
