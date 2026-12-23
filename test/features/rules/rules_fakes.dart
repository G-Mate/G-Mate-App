import 'dart:io';

import 'package:g_mate/features/rules/data/rules_sources.dart';
import 'package:g_mate/features/rules/domain/rules_files.dart';

import '../../flutter_test_config.dart';

/// 규칙 저장소 흉내. [texts]에 없는 파일은 못 받는다(네트워크 실패).
class FakeRulesRemote implements RulesRemote {
  FakeRulesRemote([Map<RulesFileKind, String>? texts]) : texts = {...?texts};

  /// 세 파일을 모두 받을 수 있는 저장소.
  factory FakeRulesRemote.all(RulesFiles files) => FakeRulesRemote({
    for (final kind in RulesFileKind.values) kind: files.textOf(kind),
  });

  final Map<RulesFileKind, String> texts;

  /// 이 파일을 받을 때 던질 예외.
  final Map<RulesFileKind, Object> errors = {};

  /// 받기를 부른 파일 이름들.
  final List<String> fetched = [];

  @override
  String get baseUrl => 'https://example.test/rules';

  @override
  Future<String> fetchFile(String fileName) async {
    fetched.add(fileName);
    final kind = RulesFileKind.values.firstWhere((k) => k.fileName == fileName);
    final error = errors[kind];
    if (error != null) throw error;
    return texts[kind] ?? (throw const SocketException('offline'));
  }
}

class FakeRulesStore implements RulesStore {
  FakeRulesStore([Map<String, StoredRulesFile>? saved, this.failWrite = false])
    : saved = {...?saved};

  Map<String, StoredRulesFile> saved;
  bool failWrite;

  @override
  Future<Map<String, StoredRulesFile>> read() async => {...saved};

  @override
  Future<void> write(Map<String, StoredRulesFile> files) async {
    if (failWrite) throw const FileSystemException('disk full');
    saved = {...files};
  }
}

class FakeRulesAssets implements RulesAssets {
  @override
  Future<String> read(String fileName) async => readAssetRuleFiles().textOf(
    RulesFileKind.values.firstWhere((k) => k.fileName == fileName),
  );
}
