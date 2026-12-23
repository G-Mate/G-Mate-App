import 'dart:async';
import 'dart:io';

import '../domain/app_rules.dart';
import '../domain/rules_files.dart';
import '../domain/rules_parser.dart';
import '../domain/rules_repository.dart';
import '../domain/rules_status.dart';
import 'rules_sources.dart';

/// 원격 → 저장본 → 앱 기본 사본 순으로, 파일마다 규칙을 가져오는 저장소.
class CachedRulesRepository implements RulesRepository {
  CachedRulesRepository({
    required RulesRemote remote,
    required RulesStore store,
    required RulesAssets assets,
    DateTime Function()? now,
  }) : _remote = remote,
       _store = store,
       _assets = assets,
       _now = now ?? DateTime.now;

  final RulesRemote _remote;
  final RulesStore _store;
  final RulesAssets _assets;
  final DateTime Function() _now;

  /// 앱 기본 사본의 글. [loadLocal]에서 한 번 읽는다.
  Map<RulesFileKind, String>? _assetTexts;

  /// 지금 쓰는 파일마다의 글·출처·받은 시각·마지막으로 한 일.
  final _texts = <RulesFileKind, String>{};
  final _sources = <RulesFileKind, RulesSource>{};
  final _fetchedAt = <RulesFileKind, DateTime>{};
  final _notices = <RulesFileKind, RulesNotice>{};
  final _failures = <RulesFileKind, RulesFailure>{};

  Future<Map<RulesFileKind, String>> _readAssets() async => _assetTexts ??= {
    for (final kind in RulesFileKind.values)
      kind: await _assets.read(kind.fileName),
  };

  Future<void> _ensureLoaded() async {
    if (_texts.isEmpty) await loadLocal();
  }

  AppRules _parse(Map<RulesFileKind, String> texts) =>
      RulesParser.parse(RulesFiles.fromTexts(texts));

  @override
  Future<AppRules> loadLocal() async {
    final assets = await _readAssets();
    final current = {...assets};
    _texts
      ..clear()
      ..addAll(assets);
    for (final kind in RulesFileKind.values) {
      _sources[kind] = RulesSource.assets;
    }
    _fetchedAt.clear();
    _notices.clear();
    _failures.clear();

    Map<String, StoredRulesFile> stored;
    try {
      stored = await _store.read();
    } on Object {
      stored = const {};
    }
    for (final kind in RulesFileKind.values) {
      final saved = stored[kind.fileName];
      if (saved == null) continue;
      try {
        _parse({...current, kind: saved.text});
      } on Object {
        // 저장본이 깨졌거나 다른 파일과 맞지 않으면 그 파일은 기본 사본을 쓴다.
        continue;
      }
      current[kind] = saved.text;
      _sources[kind] = RulesSource.saved;
      _fetchedAt[kind] = saved.savedAt;
    }
    _texts
      ..clear()
      ..addAll(current);
    return _parse(current);
  }

  @override
  Future<AppRules?> refresh() async {
    final op = await refreshAll();
    return op.anySuccess ? op.rules : null;
  }

  @override
  Future<RulesSnapshot> snapshot() async {
    await _ensureLoaded();
    return RulesSnapshot(
      baseUrl: _remote.baseUrl,
      files: [
        for (final kind in RulesFileKind.values)
          RuleFileInfo(
            kind: kind,
            source: _sources[kind] ?? RulesSource.assets,
            fetchedAt: _fetchedAt[kind],
            notice: _notices[kind],
            failure: _failures[kind],
          ),
      ],
    );
  }

  @override
  Future<String> textOf(RulesFileKind kind) async {
    await _ensureLoaded();
    return _texts[kind]!;
  }

  /// 받기에 실패한 이유를 나눈다.
  RulesFailure _failureOf(Object error) {
    if (error is RulesFormatException) return RulesFailure.format;
    if (error is TimeoutException) return RulesFailure.timeout;
    if (error is SocketException &&
        error.message.toLowerCase().contains('timed out')) {
      return RulesFailure.timeout;
    }
    return RulesFailure.network;
  }

  /// [fetched]를 지금 쓰는 나머지와 합쳐서 검사하고, 통과하면 모두 받아들인다.
  /// 합쳐서 통과하지 못하면 파일마다 차례로 시험해 통과하는 것만 받아들인다.
  /// 파일마다의 결과를 돌려준다.
  Map<RulesFileKind, RulesFailure?> _accept(
    Map<RulesFileKind, String> fetched,
  ) {
    final results = <RulesFileKind, RulesFailure?>{};
    void take(RulesFileKind kind, String text, DateTime at) {
      _texts[kind] = text;
      _sources[kind] = RulesSource.remote;
      _fetchedAt[kind] = at;
      _notices[kind] = RulesNotice.saved;
      _failures.remove(kind);
      results[kind] = null;
    }

    final at = _now();
    try {
      _parse({..._texts, ...fetched});
      fetched.forEach((kind, text) => take(kind, text, at));
    } on Object {
      for (final entry in fetched.entries) {
        try {
          _parse({..._texts, entry.key: entry.value});
          take(entry.key, entry.value, at);
        } on Object {
          results[entry.key] = RulesFailure.format;
        }
      }
    }
    return results;
  }

  void _markFailed(RulesFileKind kind, RulesFailure failure) {
    _notices[kind] = RulesNotice.failed;
    _failures[kind] = failure;
  }

  Future<void> _persist() async {
    final files = {
      for (final kind in RulesFileKind.values)
        if (_sources[kind] != RulesSource.assets && _fetchedAt[kind] != null)
          kind.fileName: StoredRulesFile(_texts[kind]!, _fetchedAt[kind]!),
    };
    try {
      await _store.write(files);
    } on Object {
      // 저장이 안 돼도 받은 규칙은 이번 실행에서 쓴다.
    }
  }

  Future<RulesOperation> _fetchAndAccept(List<RulesFileKind> kinds) async {
    await _ensureLoaded();
    final fetched = <RulesFileKind, String>{};
    final failed = <RulesFileKind, RulesFailure>{};
    await Future.wait([
      for (final kind in kinds)
        _remote
            .fetchFile(kind.fileName)
            .then<void>(
              (text) => fetched[kind] = text,
              onError: (Object e) => failed[kind] = _failureOf(e),
            ),
    ]);
    final accepted = _accept(fetched);
    failed.addAll({
      for (final e in accepted.entries)
        if (e.value != null) e.key: e.value!,
    });
    failed.forEach(_markFailed);
    if (accepted.values.any((f) => f == null)) await _persist();
    return RulesOperation(
      results: [for (final kind in kinds) RuleFileResult(kind, failed[kind])],
      rules: _parse(_texts),
    );
  }

  @override
  Future<RulesOperation> refreshFile(RulesFileKind kind) =>
      _fetchAndAccept([kind]);

  @override
  Future<RulesOperation> refreshAll() => _fetchAndAccept(RulesFileKind.values);
}
