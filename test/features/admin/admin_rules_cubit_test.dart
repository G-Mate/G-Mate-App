import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/features/admin/presentation/bloc/admin_rules_cubit.dart';
import 'package:g_mate/features/admin/presentation/bloc/admin_rules_state.dart';
import 'package:g_mate/features/rules/data/cached_rules_repository.dart';
import 'package:g_mate/features/rules/domain/app_rules.dart';
import 'package:g_mate/features/rules/domain/rules_files.dart';
import 'package:g_mate/features/rules/domain/rules_status.dart';

import '../../flutter_test_config.dart';
import '../rules/rules_fakes.dart';

RulesFiles _changed() {
  final base = readAssetRuleFiles();
  return RulesFiles(
    voiceCommands: base.voiceCommands,
    tagRules: base.tagRules.replaceFirst('place: 이동', 'place: 길안내'),
    appDefaults: base.appDefaults,
  );
}

void main() {
  final original = AppRules.current;
  tearDown(() => AppRules.use(original));

  AdminRulesCubit cubit(FakeRulesRemote remote, [FakeRulesStore? store]) =>
      AdminRulesCubit(
        CachedRulesRepository(
          remote: remote,
          store: store ?? FakeRulesStore(),
          assets: FakeRulesAssets(),
        ),
      );

  test('불러오면 지금 규칙의 출처와 받는 주소가 보인다', () async {
    final c = cubit(FakeRulesRemote(null));
    await c.load();
    expect(c.state.status?.source, RulesSource.assets);
    expect(c.state.status?.baseUrl, 'https://example.test/rules');
    expect(c.state.notice, isNull);
    await c.close();
  });

  test('받기에 성공하면 받는 중을 거쳐 saved가 되고 새 규칙을 쓴다', () async {
    final c = cubit(FakeRulesRemote(_changed()));
    final states = <AdminRulesState>[];
    c.stream.listen(states.add);
    await c.refresh();
    expect(states.first.busy, isTrue);
    expect(c.state.busy, isFalse);
    expect(c.state.notice, RulesNotice.saved);
    expect(c.state.status?.source, RulesSource.remote);
    expect(c.state.status?.fetchedAt, isNotNull);
    expect(AppRules.current.tags.placeKind, '길안내');
    await c.close();
  });

  test('받기에 실패하면 이유를 알리고 지금 규칙은 그대로다', () async {
    final c = cubit(FakeRulesRemote(null));
    await c.refresh();
    expect(c.state.notice, RulesNotice.failed);
    expect(c.state.failure, RulesFailure.network);
    expect(c.state.busy, isFalse);
    expect(AppRules.current.tags.placeKind, '이동');
    await c.close();
  });

  test('받는 중에 다시 눌러도 한 번만 받는다', () async {
    final remote = FakeRulesRemote(_changed());
    final c = cubit(remote);
    await Future.wait([c.refresh(), c.refresh()]);
    expect(remote.calls, 1);
    await c.close();
  });

  test('되돌리면 저장본이 지워지고 기본 사본을 쓴다', () async {
    final store = FakeRulesStore(_changed());
    final c = cubit(FakeRulesRemote(null), store);
    AppRules.use(
      (await CachedRulesRepository(
        remote: FakeRulesRemote(null),
        store: store,
        assets: FakeRulesAssets(),
      ).loadLocal()),
    );
    expect(AppRules.current.tags.placeKind, '길안내');
    await c.resetToAssets();
    expect(c.state.notice, RulesNotice.reset);
    expect(c.state.status?.source, RulesSource.assets);
    expect(store.saved, isNull);
    expect(AppRules.current.tags.placeKind, '이동');
    await c.close();
  });
}
