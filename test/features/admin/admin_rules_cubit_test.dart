import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/features/admin/presentation/bloc/admin_rules_cubit.dart';
import 'package:g_mate/features/admin/presentation/bloc/admin_rules_state.dart';
import 'package:g_mate/features/rules/data/cached_rules_repository.dart';
import 'package:g_mate/features/rules/domain/app_rules.dart';
import 'package:g_mate/features/rules/domain/rules_files.dart';
import 'package:g_mate/features/rules/domain/rules_status.dart';

import '../../flutter_test_config.dart';
import '../rules/rules_fakes.dart';

String _tagsChanged() =>
    readAssetRuleFiles().tagRules.replaceFirst('place: 이동', 'place: 길안내');

void main() {
  final original = AppRules.current;
  tearDown(() => AppRules.use(original));

  AdminRulesCubit cubit(FakeRulesRemote remote) => AdminRulesCubit(
    CachedRulesRepository(
      remote: remote,
      store: FakeRulesStore(),
      assets: FakeRulesAssets(),
    ),
  );

  test('불러오면 파일마다 출처가 보인다', () async {
    final c = cubit(FakeRulesRemote());
    await c.load();
    final snapshot = c.state.snapshot!;
    for (final kind in RulesFileKind.values) {
      expect(snapshot.info(kind).source, RulesSource.assets);
    }
    expect(c.state.isBusy, isFalse);
    await c.close();
  });

  test('파일 하나를 받으면 그 파일만 받는 중이 되고 끝나면 새 규칙을 쓴다', () async {
    final c = cubit(FakeRulesRemote({RulesFileKind.tags: _tagsChanged()}));
    final states = <AdminRulesState>[];
    c.stream.listen(states.add);
    await c.refreshFile(RulesFileKind.tags);
    expect(states.first.busy, {RulesFileKind.tags});
    expect(c.state.isBusy, isFalse);
    final info = c.state.snapshot!.info(RulesFileKind.tags);
    expect(info.source, RulesSource.remote);
    expect(info.notice, RulesNotice.saved);
    expect(
      c.state.snapshot!.info(RulesFileKind.voice).source,
      RulesSource.assets,
    );
    expect(AppRules.current.tags.placeKind, '길안내');
    await c.close();
  });

  test('받기에 실패하면 이유를 남기고 쓰던 규칙은 그대로다', () async {
    final c = cubit(FakeRulesRemote());
    await c.refreshFile(RulesFileKind.voice);
    final info = c.state.snapshot!.info(RulesFileKind.voice);
    expect(info.notice, RulesNotice.failed);
    expect(info.failure, RulesFailure.network);
    expect(info.source, RulesSource.assets);
    expect(AppRules.current.tags.placeKind, '이동');
    await c.close();
  });

  test('모두 받기는 파일마다 결과가 다를 수 있다', () async {
    final remote = FakeRulesRemote({RulesFileKind.tags: _tagsChanged()})
      ..errors[RulesFileKind.voice] = TimeoutException('slow');
    final c = cubit(remote);
    final states = <AdminRulesState>[];
    c.stream.listen(states.add);
    await c.refreshAll();
    expect(states.first.busy, RulesFileKind.values.toSet());
    final snapshot = c.state.snapshot!;
    expect(snapshot.info(RulesFileKind.tags).notice, RulesNotice.saved);
    expect(snapshot.info(RulesFileKind.voice).failure, RulesFailure.timeout);
    expect(snapshot.info(RulesFileKind.defaults).failure, RulesFailure.network);
    await c.close();
  });

  test('받는 중에 다시 눌러도 한 번만 받는다', () async {
    final remote = FakeRulesRemote({RulesFileKind.tags: _tagsChanged()});
    final c = cubit(remote);
    await Future.wait([
      c.refreshFile(RulesFileKind.tags),
      c.refreshFile(RulesFileKind.tags),
    ]);
    expect(remote.fetched, ['tag-rules.yaml']);
    await c.close();
  });

  test('내용 보기는 지금 쓰는 파일 원문을 읽고, 받으면 새로 읽는다', () async {
    final c = cubit(FakeRulesRemote({RulesFileKind.tags: _tagsChanged()}));
    await c.load();
    await c.loadText(RulesFileKind.tags);
    expect(c.state.texts[RulesFileKind.tags], readAssetRuleFiles().tagRules);
    await c.refreshFile(RulesFileKind.tags);
    expect(c.state.texts[RulesFileKind.tags], _tagsChanged());
    await c.close();
  });
}
