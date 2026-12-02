import '../../../core/widgets/gm_icon.dart';
import '../domain/place.dart';

/// 장소 카드와 목록에 쓰는 G-Mate 아이콘.
///
/// 평면도의 방과 이어진 장소는 전용 아이콘, 나머지는 장소 아이콘을 쓴다.
GmIcons placeIcon(Place place) => _byMapKey[place.mapKey] ?? GmIcons.place;

const _byMapKey = {
  'science_lab': GmIcons.science,
  'computer_lab': GmIcons.computer,
  'teachers_office': GmIcons.teacher,
  'admin_office': GmIcons.office,
  'library': GmIcons.library,
  'auditorium': GmIcons.auditorium,
};
