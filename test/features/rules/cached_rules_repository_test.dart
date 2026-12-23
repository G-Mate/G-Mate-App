import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/features/rules/data/cached_rules_repository.dart';
import 'package:g_mate/features/rules/data/rules_sources.dart';
import 'package:g_mate/features/rules/domain/rules_files.dart';

import '../../flutter_test_config.dart';

class _Remote implements RulesRemote {
  _Remote(this.result);

  /// 받을 파일. null이면 못 받는다.
  RulesFiles? result;
  int calls = 0;

  @override
  Future<RulesFiles> fetch() async {
    calls++;
    final r = result;
    if (r == null) throw const SocketException('offline');
    return r;
  }
}

class _Store implements RulesStore {
  _Store([this.saved, this.failWrite = false]);

  RulesFiles? saved;
  bool failWrite;

  @override
  Future<RulesFiles?> read() async => saved;

  @override
  Future<void> write(RulesFiles files) async {
    if (failWrite) throw const FileSystemException('disk full');
    saved = files;
  }
}

class _Assets implements RulesAssets {
  @override
  Future<RulesFiles> read() async => readAssetRuleFiles();
}

RulesFiles _changed() {
  final base = readAssetRuleFiles();
  return RulesFiles(
    voiceCommands: base.voiceCommands,
    tagRules: base.tagRules.replaceFirst('place: 이동', 'place: 길안내'),
    appDefaults: base.appDefaults,
  );
}

RulesFiles _broken() => RulesFiles(
  voiceCommands: readAssetRuleFiles().voiceCommands,
  tagRules: 'version: 1\nsequences: [',
  appDefaults: readAssetRuleFiles().appDefaults,
);

CachedRulesRepository _repo(_Remote remote, _Store store) =>
    CachedRulesRepository(remote: remote, store: store, assets: _Assets());

void main() {
  test('저장본이 없으면 앱 기본 사본을 쓴다', () async {
    final rules = await _repo(_Remote(null), _Store()).loadLocal();
    expect(rules.tags.placeKind, '이동');
  });

  test('저장본이 있으면 저장본이 기본 사본보다 먼저다', () async {
    final rules = await _repo(_Remote(null), _Store(_changed())).loadLocal();
    expect(rules.tags.placeKind, '길안내');
  });

  test('저장본이 깨졌으면 앱 기본 사본을 쓴다', () async {
    final rules = await _repo(_Remote(null), _Store(_broken())).loadLocal();
    expect(rules.tags.placeKind, '이동');
  });

  test('원격에서 받으면 검사한 뒤 저장하고 그 규칙을 돌려준다', () async {
    final store = _Store();
    final rules = await _repo(_Remote(_changed()), store).refresh();
    expect(rules?.tags.placeKind, '길안내');
    expect(store.saved, _changed());
  });

  test('받은 뒤에는 다음 실행에서 저장본을 쓴다', () async {
    final store = _Store();
    await _repo(_Remote(_changed()), store).refresh();
    final next = await _repo(_Remote(null), store).loadLocal();
    expect(next.tags.placeKind, '길안내');
  });

  test('못 받으면 null이고 저장본은 그대로다', () async {
    final store = _Store(_changed());
    final rules = await _repo(_Remote(null), store).refresh();
    expect(rules, isNull);
    expect(store.saved, _changed());
  });

  test('받은 규칙이 깨졌으면 저장하지 않고 null이다', () async {
    final store = _Store(_changed());
    final rules = await _repo(_Remote(_broken()), store).refresh();
    expect(rules, isNull);
    expect(store.saved, _changed());
  });

  test('저장에 실패해도 받은 규칙은 돌려준다', () async {
    final rules = await _repo(
      _Remote(_changed()),
      _Store(null, true),
    ).refresh();
    expect(rules?.tags.placeKind, '길안내');
  });

  group('HttpRulesRemote', () {
    test('세 파일을 규칙 저장소 주소에서 받는다', () async {
      final urls = <String>[];
      final remote = HttpRulesRemote(
        baseUrl: 'https://example.test/rules/',
        fetch: (uri) async {
          urls.add(uri.toString());
          return 'version: 1';
        },
      );
      final files = await remote.fetch();
      expect(urls, [
        'https://example.test/rules/voice-commands.yaml',
        'https://example.test/rules/tag-rules.yaml',
        'https://example.test/rules/app-defaults.yaml',
      ]);
      expect(files.tagRules, 'version: 1');
    });

    test('하나라도 못 받으면 예외다', () async {
      final remote = HttpRulesRemote(
        fetch: (uri) async {
          if (uri.path.endsWith('tag-rules.yaml')) {
            throw const HttpException('HTTP 404');
          }
          return 'version: 1';
        },
      );
      expect(remote.fetch(), throwsA(isA<HttpException>()));
    });

    test('기본 주소는 규칙 저장소 main이다', () {
      expect(
        defaultRulesBaseUrl,
        'https://raw.githubusercontent.com/G-Mate/G-Mate-Documents/main',
      );
    });
  });

  group('FileRulesStore', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('rules_store'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('저장한 규칙을 다시 읽는다', () async {
      final store = FileRulesStore(directory: () async => dir);
      expect(await store.read(), isNull);
      await store.write(_changed());
      expect(await store.read(), _changed());
    });

    test('파일이 깨졌으면 없는 것으로 본다', () async {
      File('${dir.path}/rules.json').writeAsStringSync('{not json');
      final store = FileRulesStore(directory: () async => dir);
      expect(await store.read(), isNull);
    });
  });
}
