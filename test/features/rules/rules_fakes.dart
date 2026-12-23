import 'dart:io';

import 'package:g_mate/features/rules/data/rules_sources.dart';
import 'package:g_mate/features/rules/domain/rules_files.dart';

import '../../flutter_test_config.dart';

class FakeRulesRemote implements RulesRemote {
  FakeRulesRemote(this.result);

  /// 받을 파일. null이면 못 받는다.
  RulesFiles? result;
  int calls = 0;

  /// null이 아니면 받을 때 이 예외를 던진다.
  Object? error;

  @override
  String get baseUrl => 'https://example.test/rules';

  @override
  Future<RulesFiles> fetch() async {
    calls++;
    if (error != null) throw error!;
    final r = result;
    if (r == null) throw const SocketException('offline');
    return r;
  }
}

class FakeRulesStore implements RulesStore {
  FakeRulesStore([this.saved, this.failWrite = false]);

  RulesFiles? saved;
  DateTime? at;
  bool failWrite;

  @override
  Future<RulesFiles?> read() async => saved;

  @override
  Future<DateTime?> savedAt() async => at;

  @override
  Future<void> write(RulesFiles files, DateTime savedAt) async {
    if (failWrite) throw const FileSystemException('disk full');
    saved = files;
    at = savedAt;
  }

  @override
  Future<void> clear() async {
    saved = null;
    at = null;
  }
}

class FakeRulesAssets implements RulesAssets {
  @override
  Future<RulesFiles> read() async => readAssetRuleFiles();
}
