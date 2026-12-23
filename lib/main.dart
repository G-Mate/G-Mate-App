import 'dart:async';

import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/di.dart';
import 'features/rules/domain/app_rules.dart';
import 'features/rules/domain/rules_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureDependencies();
  // 저장해 둔 규칙(없으면 앱 기본 사본)으로 바로 시작한다. 네트워크는 기다리지 않는다.
  final rules = getIt<RulesRepository>();
  AppRules.use(await rules.loadLocal());
  runApp(const GMateApp());
  // 원격에서 새로 받은 규칙은 저장해 두고, 그 뒤에 열리는 화면부터 쓴다.
  // 못 받아도(오프라인 등) 앱은 그대로 쓴다.
  unawaited(
    rules.refresh().then((fresh) {
      if (fresh != null) AppRules.use(fresh);
    }),
  );
}
