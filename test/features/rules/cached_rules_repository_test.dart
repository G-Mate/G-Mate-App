import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/features/rules/data/cached_rules_repository.dart';
import 'package:g_mate/features/rules/data/rules_sources.dart';
import 'package:g_mate/features/rules/domain/rules_status.dart';
import 'package:g_mate/features/rules/domain/rules_files.dart';

import '../../flutter_test_config.dart';
import 'rules_fakes.dart';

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

CachedRulesRepository _repo(FakeRulesRemote remote, FakeRulesStore store) =>
    CachedRulesRepository(
      remote: remote,
      store: store,
      assets: FakeRulesAssets(),
    );

void main() {
  test('저장본이 없으면 앱 기본 사본을 쓴다', () async {
    final rules = await _repo(
      FakeRulesRemote(null),
      FakeRulesStore(),
    ).loadLocal();
    expect(rules.tags.placeKind, '이동');
  });

  test('저장본이 있으면 저장본이 기본 사본보다 먼저다', () async {
    final rules = await _repo(
      FakeRulesRemote(null),
      FakeRulesStore(_changed()),
    ).loadLocal();
    expect(rules.tags.placeKind, '길안내');
  });

  test('저장본이 깨졌으면 앱 기본 사본을 쓴다', () async {
    final rules = await _repo(
      FakeRulesRemote(null),
      FakeRulesStore(_broken()),
    ).loadLocal();
    expect(rules.tags.placeKind, '이동');
  });

  test('원격에서 받으면 검사한 뒤 저장하고 그 규칙을 돌려준다', () async {
    final store = FakeRulesStore();
    final rules = await _repo(FakeRulesRemote(_changed()), store).refresh();
    expect(rules?.tags.placeKind, '길안내');
    expect(store.saved, _changed());
  });

  test('받은 뒤에는 다음 실행에서 저장본을 쓴다', () async {
    final store = FakeRulesStore();
    await _repo(FakeRulesRemote(_changed()), store).refresh();
    final next = await _repo(FakeRulesRemote(null), store).loadLocal();
    expect(next.tags.placeKind, '길안내');
  });

  test('못 받으면 null이고 저장본은 그대로다', () async {
    final store = FakeRulesStore(_changed());
    final rules = await _repo(FakeRulesRemote(null), store).refresh();
    expect(rules, isNull);
    expect(store.saved, _changed());
  });

  test('받은 규칙이 깨졌으면 저장하지 않고 null이다', () async {
    final store = FakeRulesStore(_changed());
    final rules = await _repo(FakeRulesRemote(_broken()), store).refresh();
    expect(rules, isNull);
    expect(store.saved, _changed());
  });

  test('저장에 실패해도 받은 규칙은 돌려준다', () async {
    final rules = await _repo(
      FakeRulesRemote(_changed()),
      FakeRulesStore(null, true),
    ).refresh();
    expect(rules?.tags.placeKind, '길안내');
  });

  group('출처와 직접 받기', () {
    final at = DateTime.utc(2026, 12, 23, 1, 30);

    test('저장본이 없으면 앱 기본 사본, 있으면 저장본과 받은 시각', () async {
      final none = _repo(FakeRulesRemote(null), FakeRulesStore());
      await none.loadLocal();
      final s1 = await none.status();
      expect(s1.source, RulesSource.assets);
      expect(s1.fetchedAt, isNull);
      expect(s1.baseUrl, 'https://example.test/rules');

      final store = FakeRulesStore(_changed())..at = at;
      final saved = _repo(FakeRulesRemote(null), store);
      await saved.loadLocal();
      final s2 = await saved.status();
      expect(s2.source, RulesSource.saved);
      expect(s2.fetchedAt, at);
    });

    test('받기에 성공하면 출처가 원격이고 받은 시각을 저장한다', () async {
      final store = FakeRulesStore();
      final repo = CachedRulesRepository(
        remote: FakeRulesRemote(_changed()),
        store: store,
        assets: FakeRulesAssets(),
        now: () => at,
      );
      final result = await repo.refreshNow();
      expect(result.isSuccess, isTrue);
      expect((await repo.status()).source, RulesSource.remote);
      expect((await repo.status()).fetchedAt, at);
      expect(store.at, at);
    });

    test('실패 이유를 네트워크·시간 초과·구조 오류로 나눈다', () async {
      final remote = FakeRulesRemote(null);
      final repo = _repo(remote, FakeRulesStore());
      expect((await repo.refreshNow()).failure, RulesFailure.network);
      remote.error = TimeoutException('slow');
      expect((await repo.refreshNow()).failure, RulesFailure.timeout);
      remote.error = const SocketException('Connection timed out');
      expect((await repo.refreshNow()).failure, RulesFailure.timeout);
      remote.error = null;
      remote.result = _broken();
      expect((await repo.refreshNow()).failure, RulesFailure.format);
    });

    test('기본 사본으로 되돌리면 저장본을 지우고 출처가 앱 기본 사본이다', () async {
      final store = FakeRulesStore(_changed())..at = at;
      final repo = _repo(FakeRulesRemote(null), store);
      await repo.loadLocal();
      final rules = await repo.resetToAssets();
      expect(rules.tags.placeKind, '이동');
      expect(store.saved, isNull);
      expect((await repo.status()).source, RulesSource.assets);
      expect((await repo.status()).fetchedAt, isNull);
    });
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
      final at = DateTime.utc(2026, 12, 23, 1, 30);
      await store.write(_changed(), at);
      expect(await store.read(), _changed());
      expect(await store.savedAt(), at);
      await store.clear();
      expect(await store.read(), isNull);
      expect(await store.savedAt(), isNull);
    });

    test('파일이 깨졌으면 없는 것으로 본다', () async {
      File('${dir.path}/rules.json').writeAsStringSync('{not json');
      final store = FileRulesStore(directory: () async => dir);
      expect(await store.read(), isNull);
    });
  });
}
