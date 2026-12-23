import '../domain/app_rules.dart';
import '../domain/rules_files.dart';
import '../domain/rules_parser.dart';
import '../domain/rules_repository.dart';
import 'rules_sources.dart';

/// 원격 → 저장본 → 앱 기본 사본 순으로 규칙을 가져오는 저장소.
class CachedRulesRepository implements RulesRepository {
  CachedRulesRepository({
    required RulesRemote remote,
    required RulesStore store,
    required RulesAssets assets,
  }) : _remote = remote,
       _store = store,
       _assets = assets;

  final RulesRemote _remote;
  final RulesStore _store;
  final RulesAssets _assets;

  @override
  Future<AppRules> loadLocal() async {
    final saved = await _readSaved();
    if (saved != null) return saved;
    return RulesParser.parse(await _assets.read());
  }

  Future<AppRules?> _readSaved() async {
    try {
      final files = await _store.read();
      return files == null ? null : RulesParser.parse(files);
    } on Object {
      // 저장본이 깨졌으면 없는 것으로 보고 기본 사본을 쓴다.
      return null;
    }
  }

  @override
  Future<AppRules?> refresh() async {
    try {
      final RulesFiles files = await _remote.fetch();
      // 구조를 먼저 검사한다. 깨진 규칙은 저장하지 않는다.
      final rules = RulesParser.parse(files);
      try {
        await _store.write(files);
      } on Object {
        // 저장이 안 돼도 받은 규칙은 이번 실행에서 쓴다.
      }
      return rules;
    } on Object {
      return null;
    }
  }
}
