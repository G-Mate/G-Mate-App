import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/rules_files.dart';

/// 규칙 저장소에서 YAML 세 파일을 받아 온다.
abstract interface class RulesRemote {
  /// 규칙 파일을 받는 주소(마지막 `/` 없이).
  String get baseUrl;

  /// 못 받으면 예외를 던진다.
  Future<RulesFiles> fetch();
}

/// 받은 규칙을 기기에 저장해 둔다.
abstract interface class RulesStore {
  /// 저장한 것이 없거나 읽지 못하면 null.
  Future<RulesFiles?> read();

  /// 저장한 시각. 저장한 것이 없으면 null.
  Future<DateTime?> savedAt();
  Future<void> write(RulesFiles files, DateTime savedAt);

  /// 저장한 규칙을 지운다.
  Future<void> clear();
}

/// 앱에 넣어 둔 기본 사본.
abstract interface class RulesAssets {
  Future<RulesFiles> read();
}

/// 규칙 저장소의 raw 주소. `--dart-define=RULES_BASE_URL=...`로 바꾼다
/// (브랜치나 태그를 고정하려면 `.../G-Mate-Documents/<태그>`).
const defaultRulesBaseUrl = String.fromEnvironment(
  'RULES_BASE_URL',
  defaultValue:
      'https://raw.githubusercontent.com/G-Mate/G-Mate-Documents/main',
);

/// 글을 받아 오는 함수. 못 받으면 예외를 던진다.
typedef TextFetcher = Future<String> Function(Uri uri);

/// [HttpClient]로 글을 받는다. 연결과 전체 모두 짧은 제한 시간이 있다.
Future<String> fetchTextWithHttpClient(Uri uri, {Duration? timeout}) async {
  final limit = timeout ?? const Duration(seconds: 8);
  final client = HttpClient()..connectionTimeout = limit;
  try {
    return await (() async {
      final request = await client.getUrl(uri);
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw HttpException('HTTP ${response.statusCode}', uri: uri);
      }
      return utf8.decode(
        await response.expand((chunk) => chunk).toList(),
        allowMalformed: false,
      );
    })().timeout(limit);
  } finally {
    client.close(force: true);
  }
}

/// 규칙 저장소의 raw 주소에서 세 파일을 함께 받는다. 하나라도 못 받으면 예외.
class HttpRulesRemote implements RulesRemote {
  HttpRulesRemote({String baseUrl = defaultRulesBaseUrl, TextFetcher? fetch})
    : _baseUrl = baseUrl.endsWith('/')
          ? baseUrl.substring(0, baseUrl.length - 1)
          : baseUrl,
      _fetch = fetch ?? fetchTextWithHttpClient;

  final String _baseUrl;
  final TextFetcher _fetch;

  @override
  String get baseUrl => _baseUrl;

  @override
  Future<RulesFiles> fetch() async {
    final names = RulesFileNames.all;
    final texts = await Future.wait([
      for (final name in names) _fetch(Uri.parse('$_baseUrl/$name')),
    ]);
    return RulesFiles.fromMap({
      for (var i = 0; i < names.length; i++) names[i]: texts[i],
    })!;
  }
}

/// 앱 파일 폴더에 `rules.json` 한 파일로 저장한다. 임시 파일에 쓴 뒤 바꿔서,
/// 쓰는 도중 꺼져도 이전에 저장한 규칙이 남는다.
class FileRulesStore implements RulesStore {
  FileRulesStore({Future<Directory> Function()? directory})
    : _directory = directory ?? getApplicationSupportDirectory;

  static const fileName = 'rules.json';

  final Future<Directory> Function() _directory;

  Future<File> _file() async => File('${(await _directory()).path}/$fileName');

  Future<Map<Object?, Object?>?> _readJson() async {
    try {
      final file = await _file();
      if (!await file.exists()) return null;
      final json = jsonDecode(await file.readAsString());
      return json is Map ? json : null;
    } on Object {
      return null;
    }
  }

  @override
  Future<RulesFiles?> read() async {
    final files = (await _readJson())?['files'];
    if (files is! Map) return null;
    return RulesFiles.fromMap({
      for (final e in files.entries)
        if (e.value is String) '${e.key}': e.value as String,
    });
  }

  @override
  Future<DateTime?> savedAt() async {
    final at = (await _readJson())?['savedAt'];
    return at is String ? DateTime.tryParse(at) : null;
  }

  @override
  Future<void> write(RulesFiles files, DateTime savedAt) async {
    final file = await _file();
    await file.parent.create(recursive: true);
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(
      jsonEncode({
        'savedAt': savedAt.toUtc().toIso8601String(),
        'files': files.toMap(),
      }),
      flush: true,
    );
    await temp.rename(file.path);
  }

  @override
  Future<void> clear() async {
    final file = await _file();
    if (await file.exists()) await file.delete();
  }
}

/// 앱에 넣은 `assets/rules/` 파일.
class BundleRulesAssets implements RulesAssets {
  BundleRulesAssets({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const folder = 'assets/rules';

  final AssetBundle _bundle;

  @override
  Future<RulesFiles> read() async {
    final names = RulesFileNames.all;
    final texts = await Future.wait([
      for (final name in names) _bundle.loadString('$folder/$name'),
    ]);
    return RulesFiles.fromMap({
      for (var i = 0; i < names.length; i++) names[i]: texts[i],
    })!;
  }
}
