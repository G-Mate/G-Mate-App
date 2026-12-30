/// 앱 경로. 화면은 이 이름으로만 이동한다.
abstract final class AppRoutes {
  static const home = '/';

  // 길 찾기
  static const placeSelect = '/places';
  static String placeConfirm(String key) =>
      '/places/${Uri.encodeComponent(key)}';
  static String guiding(String key) => '/guide/${Uri.encodeComponent(key)}';
  static String arrival(String key) => '/arrival/${Uri.encodeComponent(key)}';

  // 학교 투어
  static const tourSelect = '/tours';
  static String tourConfirm(String key) => '/tours/${Uri.encodeComponent(key)}';
  static String tourRun(String key) => '/tour-run/${Uri.encodeComponent(key)}';
  static String tourDone(String key) =>
      '/tour-done/${Uri.encodeComponent(key)}';

  // 학교 개요
  static const schoolOverview = '/school';

  /// 학교 개요 링크를 앱 안에서 연다.
  static String schoolWeb({required String url, required String title}) => Uri(
    path: '/school/web',
    queryParameters: {'url': url, 'title': title},
  ).toString();

  // 관리 모드
  static const adminPin = '/admin';
  static const adminHome = '/admin/home';
  static const adminRegion = '/admin/region';
  static const adminTts = '/admin/tts';
  static const adminPinChange = '/admin/pin-change';
  static const adminRules = '/admin/rules';
  static const adminRuleFile = '/admin/rules/:file';

  /// 규칙 파일 내용 보기 주소. [file]은 `RulesFileKind`의 이름.
  static String adminRuleFilePath(String file) => '/admin/rules/$file';
}
