import 'dart:async';
import 'dart:io';

import 'package:g_mate/features/rules/domain/app_rules.dart';
import 'package:g_mate/features/rules/domain/rules_files.dart';
import 'package:g_mate/features/rules/domain/rules_parser.dart';

/// 앱에 넣은 기본 규칙(assets/rules)을 모든 테스트에서 먼저 쓰도록 정한다.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AppRules.use(loadAssetRules());
  await testMain();
}

/// assets/rules의 YAML 세 파일로 만든 규칙.
AppRules loadAssetRules() => RulesParser.parse(readAssetRuleFiles());

/// assets/rules의 YAML 세 파일.
RulesFiles readAssetRuleFiles() {
  String read(String name) =>
      File('assets/rules/$name').readAsStringSync().replaceAll('\r\n', '\n');
  return RulesFiles(
    voiceCommands: read(RulesFileKind.voice.fileName),
    tagRules: read(RulesFileKind.tags.fileName),
    appDefaults: read(RulesFileKind.defaults.fileName),
  );
}
