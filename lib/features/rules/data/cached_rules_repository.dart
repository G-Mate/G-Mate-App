import 'dart:async';
import 'dart:io';

import '../domain/app_rules.dart';
import '../domain/rules_parser.dart';
import '../domain/rules_repository.dart';
import '../domain/rules_status.dart';
import 'rules_sources.dart';

/// 원격 → 저장본 → 앱 기본 사본 순으로 규칙을 가져오는 저장소.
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

  RulesSource _source = RulesSource.assets;
  DateTime? _fetchedAt;

  @override
  Future<AppRules> loadLocal() async {
    final saved = await _readSaved();
    if (saved != null) {
      _source = RulesSource.saved;
      _fetchedAt = await _savedAt();
      return saved;
    }
    _source = RulesSource.assets;
    _fetchedAt = null;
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

  Future<DateTime?> _savedAt() async {
    try {
      return await _store.savedAt();
    } on Object {
      return null;
    }
  }

  @override
  Future<AppRules?> refresh() async => (await refreshNow()).rules;

  @override
  Future<RulesRefreshResult> refreshNow() async {
    try {
      final files = await _remote.fetch();
      // 구조를 먼저 검사한다. 깨진 규칙은 저장하지 않는다.
      final rules = RulesParser.parse(files);
      final at = _now();
      try {
        await _store.write(files, at);
      } on Object {
        // 저장이 안 돼도 받은 규칙은 이번 실행에서 쓴다.
      }
      _source = RulesSource.remote;
      _fetchedAt = at;
      return RulesRefreshResult.success(rules);
    } on RulesFormatException {
      return const RulesRefreshResult.failed(RulesFailure.format);
    } on TimeoutException {
      return const RulesRefreshResult.failed(RulesFailure.timeout);
    } on SocketException catch (e) {
      final timedOut = e.message.toLowerCase().contains('timed out');
      return RulesRefreshResult.failed(
        timedOut ? RulesFailure.timeout : RulesFailure.network,
      );
    } on Object {
      return const RulesRefreshResult.failed(RulesFailure.network);
    }
  }

  @override
  Future<RulesStatus> status() async => RulesStatus(
    source: _source,
    fetchedAt: _fetchedAt,
    baseUrl: _remote.baseUrl,
  );

  @override
  Future<AppRules> resetToAssets() async {
    try {
      await _store.clear();
    } on Object {
      // 지우지 못해도 이번 실행에는 기본 사본을 쓴다.
    }
    _source = RulesSource.assets;
    _fetchedAt = null;
    return RulesParser.parse(await _assets.read());
  }
}
