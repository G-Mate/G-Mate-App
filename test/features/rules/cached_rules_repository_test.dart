import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/features/rules/data/cached_rules_repository.dart';
import 'package:g_mate/features/rules/data/rules_sources.dart';
import 'package:g_mate/features/rules/domain/rules_files.dart';
import 'package:g_mate/features/rules/domain/rules_status.dart';

import '../../flutter_test_config.dart';
import 'rules_fakes.dart';

final _at = DateTime.utc(2026, 12, 23, 1, 30);

/// 태그 규칙의 장소 이동 태그만 바꾼 글.
String _tagsChanged() =>
    readAssetRuleFiles().tagRules.replaceFirst('place: 이동', 'place: 길안내');

/// 처음 지역을 `1층 내부`로 바꾼 설정 기본값.
String _defaultsRegion() => readAssetRuleFiles().appDefaults.replaceFirst(
  'region: all',
  'region: 1층 내부',
);

String _voiceChanged() =>
    readAssetRuleFiles().voiceCommands.replaceFirst('- 안내 시작\n', '- 가자\n');

const _broken = 'version: 1\nsequences: [';

CachedRulesRepository _repo(
  FakeRulesRemote remote,
  FakeRulesStore store, {
  DateTime Function()? now,
}) => CachedRulesRepository(
  remote: remote,
  store: store,
  assets: FakeRulesAssets(),
  now: now ?? () => _at,
);

StoredRulesFile _stored(String text) => StoredRulesFile(text, _at);

void main() {
  group('저장본과 기본 사본', () {
    test('저장본이 없으면 모두 앱 기본 규칙이다', () async {
      final repo = _repo(FakeRulesRemote(), FakeRulesStore());
      final rules = await repo.loadLocal();
      expect(rules.tags.placeKind, '이동');
      final snapshot = await repo.snapshot();
      expect(snapshot.baseUrl, 'https://example.test/rules');
      for (final kind in RulesFileKind.values) {
        expect(snapshot.info(kind).source, RulesSource.assets);
        expect(snapshot.info(kind).fetchedAt, isNull);
      }
    });

    test('저장본은 파일마다 따로 쓰고, 받은 시각이 있다', () async {
      final store = FakeRulesStore({
        RulesFileKind.tags.fileName: _stored(_tagsChanged()),
      });
      final repo = _repo(FakeRulesRemote(), store);
      final rules = await repo.loadLocal();
      expect(rules.tags.placeKind, '길안내');
      final snapshot = await repo.snapshot();
      expect(snapshot.info(RulesFileKind.tags).source, RulesSource.saved);
      expect(snapshot.info(RulesFileKind.tags).fetchedAt, _at);
      expect(snapshot.info(RulesFileKind.voice).source, RulesSource.assets);
    });

    test('깨진 저장본 파일만 기본 사본을 쓰고 나머지 저장본은 쓴다', () async {
      final store = FakeRulesStore({
        RulesFileKind.tags.fileName: _stored(_broken),
        RulesFileKind.voice.fileName: _stored(_voiceChanged()),
      });
      final repo = _repo(FakeRulesRemote(), store);
      final rules = await repo.loadLocal();
      expect(rules.tags.placeKind, '이동');
      final snapshot = await repo.snapshot();
      expect(snapshot.info(RulesFileKind.tags).source, RulesSource.assets);
      expect(snapshot.info(RulesFileKind.voice).source, RulesSource.saved);
    });

    test('나머지 파일과 맞지 않는 저장본은 쓰지 않는다', () async {
      // 처음 지역 `1층 내부`는 태그 규칙에 맞지만, 규칙을 바꿔 맞지 않게 만든 경우.
      final store = FakeRulesStore({
        RulesFileKind.defaults.fileName: _stored(
          readAssetRuleFiles().appDefaults.replaceFirst(
            'region: all',
            'region: 아무 말',
          ),
        ),
      });
      final repo = _repo(FakeRulesRemote(), store);
      await repo.loadLocal();
      final snapshot = await repo.snapshot();
      expect(snapshot.info(RulesFileKind.defaults).source, RulesSource.assets);
    });
  });

  group('파일 하나만 받기', () {
    test('받은 파일만 저장하고 출처와 받은 시각을 남긴다', () async {
      final store = FakeRulesStore();
      final remote = FakeRulesRemote({RulesFileKind.tags: _tagsChanged()});
      final repo = _repo(remote, store);
      await repo.loadLocal();
      final op = await repo.refreshFile(RulesFileKind.tags);
      expect(op.results.single.isSuccess, isTrue);
      expect(op.rules.tags.placeKind, '길안내');
      expect(remote.fetched, ['tag-rules.yaml']);
      expect(store.saved.keys, ['tag-rules.yaml']);
      final info = (await repo.snapshot()).info(RulesFileKind.tags);
      expect(info.source, RulesSource.remote);
      expect(info.fetchedAt, _at);
      expect(info.notice, RulesNotice.saved);
      expect(
        (await repo.snapshot()).info(RulesFileKind.voice).source,
        RulesSource.assets,
      );
    });

    test('받은 뒤 다음 실행에서는 저장본을 쓴다', () async {
      final store = FakeRulesStore();
      final first = _repo(
        FakeRulesRemote({RulesFileKind.tags: _tagsChanged()}),
        store,
      );
      await first.refreshFile(RulesFileKind.tags);
      final next = _repo(FakeRulesRemote(), store);
      expect((await next.loadLocal()).tags.placeKind, '길안내');
    });

    test('실패 이유를 네트워크·시간 초과·구조 오류로 나누고 쓰던 규칙은 그대로다', () async {
      final remote = FakeRulesRemote();
      final store = FakeRulesStore();
      final repo = _repo(remote, store);
      await repo.loadLocal();

      Future<RulesFailure?> failure() async =>
          (await repo.refreshFile(RulesFileKind.tags)).results.single.failure;

      expect(await failure(), RulesFailure.network);
      remote.errors[RulesFileKind.tags] = TimeoutException('slow');
      expect(await failure(), RulesFailure.timeout);
      remote.errors[RulesFileKind.tags] = const SocketException(
        'Connection timed out',
      );
      expect(await failure(), RulesFailure.timeout);
      remote.errors.clear();
      remote.texts[RulesFileKind.tags] = _broken;
      expect(await failure(), RulesFailure.format);

      final info = (await repo.snapshot()).info(RulesFileKind.tags);
      expect(info.notice, RulesNotice.failed);
      expect(info.failure, RulesFailure.format);
      expect(info.source, RulesSource.assets);
      expect(store.saved, isEmpty);
    });

    test('나머지 파일과 맞지 않는 새 파일은 저장하지 않는다', () async {
      // 태그 규칙에 맞는 지역(`1층 내부`)이 아닌 처음 지역을 가진 설정은 거절한다.
      final remote = FakeRulesRemote({
        RulesFileKind.defaults: readAssetRuleFiles().appDefaults.replaceFirst(
          'region: all',
          'region: 아무 말',
        ),
      });
      final store = FakeRulesStore();
      final repo = _repo(remote, store);
      await repo.loadLocal();
      final op = await repo.refreshFile(RulesFileKind.defaults);
      expect(op.results.single.failure, RulesFailure.format);
      expect(store.saved, isEmpty);
    });

    test('지금 쓰는 나머지 파일과 합쳐서 통과하면 저장한다', () async {
      final remote = FakeRulesRemote({
        RulesFileKind.defaults: _defaultsRegion(),
      });
      final repo = _repo(remote, FakeRulesStore());
      await repo.loadLocal();
      final op = await repo.refreshFile(RulesFileKind.defaults);
      expect(op.results.single.isSuccess, isTrue);
      expect(op.rules.defaults.region, '1층 내부');
    });

    test('저장에 실패해도 받은 규칙은 이번 실행에 쓴다', () async {
      final repo = _repo(
        FakeRulesRemote({RulesFileKind.tags: _tagsChanged()}),
        FakeRulesStore(null, true),
      );
      await repo.loadLocal();
      final op = await repo.refreshFile(RulesFileKind.tags);
      expect(op.rules.tags.placeKind, '길안내');
    });
  });

  group('모두 받기', () {
    test('파일마다 결과가 따로 나오고 일부만 실패해도 받은 것은 저장한다', () async {
      final remote = FakeRulesRemote({
        RulesFileKind.voice: _voiceChanged(),
        RulesFileKind.tags: _tagsChanged(),
      })..errors[RulesFileKind.tags] = TimeoutException('slow');
      final store = FakeRulesStore();
      final repo = _repo(remote, store);
      await repo.loadLocal();
      final op = await repo.refreshAll();
      final byKind = {for (final r in op.results) r.kind: r.failure};
      expect(byKind[RulesFileKind.voice], isNull);
      expect(byKind[RulesFileKind.tags], RulesFailure.timeout);
      expect(byKind[RulesFileKind.defaults], RulesFailure.network);
      expect(store.saved.keys, ['voice-commands.yaml']);
      final snapshot = await repo.snapshot();
      expect(snapshot.info(RulesFileKind.voice).source, RulesSource.remote);
      expect(snapshot.info(RulesFileKind.tags).failure, RulesFailure.timeout);
    });

    test('함께 바뀌어야 맞는 파일은 합쳐서 검사해 모두 받는다', () async {
      // 처음 지역 `1층 내부`는 새 태그 규칙의 지역 이름과 함께일 때만 맞는 경우.
      final tags = readAssetRuleFiles().tagRules.replaceFirst(
        'regionSuffix: 내부',
        'regionSuffix: 안쪽',
      );
      final defaults = readAssetRuleFiles().appDefaults.replaceFirst(
        'region: all',
        'region: 안쪽',
      );
      final remote = FakeRulesRemote({
        RulesFileKind.tags: tags,
        RulesFileKind.defaults: defaults,
        RulesFileKind.voice: readAssetRuleFiles().voiceCommands,
      });
      final repo = _repo(remote, FakeRulesStore());
      await repo.loadLocal();
      final op = await repo.refreshAll();
      expect(op.results.every((r) => r.isSuccess), isTrue);
      expect(op.rules.defaults.region, '안쪽');
    });

    test('앱을 켤 때 받기는 하나라도 받으면 규칙을, 모두 못 받으면 null을 돌려준다', () async {
      final none = _repo(FakeRulesRemote(), FakeRulesStore());
      await none.loadLocal();
      expect(await none.refresh(), isNull);

      final some = _repo(
        FakeRulesRemote({RulesFileKind.tags: _tagsChanged()}),
        FakeRulesStore(),
      );
      await some.loadLocal();
      expect((await some.refresh())?.tags.placeKind, '길안내');
    });

    test('원문을 읽을 수 있다', () async {
      final repo = _repo(
        FakeRulesRemote({RulesFileKind.tags: _tagsChanged()}),
        FakeRulesStore(),
      );
      await repo.loadLocal();
      expect(
        await repo.textOf(RulesFileKind.tags),
        readAssetRuleFiles().tagRules,
      );
      await repo.refreshFile(RulesFileKind.tags);
      expect(await repo.textOf(RulesFileKind.tags), _tagsChanged());
    });
  });

  group('HttpRulesRemote', () {
    test('파일을 규칙 저장소 주소에서 받는다', () async {
      final urls = <String>[];
      final remote = HttpRulesRemote(
        baseUrl: 'https://example.test/rules/',
        fetch: (uri) async {
          urls.add(uri.toString());
          return 'version: 1';
        },
      );
      expect(remote.baseUrl, 'https://example.test/rules');
      expect(await remote.fetchFile('tag-rules.yaml'), 'version: 1');
      expect(urls, ['https://example.test/rules/tag-rules.yaml']);
    });

    test('못 받으면 예외다', () async {
      final remote = HttpRulesRemote(
        fetch: (uri) async => throw const HttpException('HTTP 404'),
      );
      expect(remote.fetchFile('tag-rules.yaml'), throwsA(isA<HttpException>()));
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

    test('저장한 파일을 다시 읽는다', () async {
      final store = FileRulesStore(directory: () async => dir);
      expect(await store.read(), isEmpty);
      await store.write({'tag-rules.yaml': _stored(_tagsChanged())});
      final read = await store.read();
      expect(read['tag-rules.yaml']?.text, _tagsChanged());
      expect(read['tag-rules.yaml']?.savedAt, _at);
      await store.write({});
      expect(await store.read(), isEmpty);
    });

    test('파일이 깨졌거나 이전 형식이면 없는 것으로 본다', () async {
      final store = FileRulesStore(directory: () async => dir);
      File('${dir.path}/rules.json').writeAsStringSync('{not json');
      expect(await store.read(), isEmpty);
      File('${dir.path}/rules.json').writeAsStringSync(
        '{"savedAt":"2026-12-23T01:30:00Z","files":{"tag-rules.yaml":"version: 1"}}',
      );
      expect(await store.read(), isEmpty);
    });
  });
}
