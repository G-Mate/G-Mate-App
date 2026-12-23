import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/rules_files.dart';

/// 규칙 저장소에서 YAML 파일을 받아 온다.
abstract interface class RulesRemote {
  /// 규칙 파일을 받는 주소(마지막 `/` 없이).
  String get baseUrl;

  /// [fileName] 파일의 글. 못 받으면 예외를 던진다.
  Future<String> fetchFile(String fileName);
}

/// 저장해 둔 규칙 파일 하나.
class StoredRulesFile {
  const StoredRulesFile(this.text, this.savedAt);

  final String text;
  final DateTime savedAt;
}

/// 받은 규칙을 기기에 파일별로 저장해 둔다.
abstract interface class RulesStore {
  /// 파일 이름 → 저장한 것. 저장한 것이 없거나 읽지 못하면 비어 있다.
  Future<Map<String, StoredRulesFile>> read();

  /// 저장할 파일 전체로 바꾼다. 비우면 저장본이 모두 지워진다.
  Future<void> write(Map<String, StoredRulesFile> files);
}

/// 앱에 넣어 둔 기본 사본.
abstract interface class RulesAssets {
  Future<String> read(String fileName);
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

/// 규칙 저장소의 raw 주소에서 파일을 받는다.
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
  Future<String> fetchFile(String fileName) =>
      _fetch(Uri.parse('$_baseUrl/$fileName'));
}

/// 앱 파일 폴더에 `rules.json` 한 파일로 저장한다. 임시 파일에 쓴 뒤 바꿔서,
/// 쓰는 도중 꺼져도 이전에 저장한 규칙이 남는다. 파일 모양이 다르면(이전 형식) 읽지 않는다.
class FileRulesStore implements RulesStore {
  FileRulesStore({Future<Directory> Function()? directory})
    : _directory = directory ?? getApplicationSupportDirectory;

  static const fileName = 'rules.json';

  final Future<Directory> Function() _directory;

  Future<File> _file() async => File('${(await _directory()).path}/$fileName');

  @override
  Future<Map<String, StoredRulesFile>> read() async {
    try {
      final file = await _file();
      if (!await file.exists()) return const {};
      final json = jsonDecode(await file.readAsString());
      final files = json is Map ? json['files'] : null;
      if (files is! Map) return const {};
      final result = <String, StoredRulesFile>{};
      for (final e in files.entries) {
        final v = e.value;
        if (v is! Map) continue;
        final text = v['text'];
        final at = v['savedAt'] is String
            ? DateTime.tryParse(v['savedAt'] as String)
            : null;
        if (text is String && at != null) {
          result['${e.key}'] = StoredRulesFile(text, at);
        }
      }
      return result;
    } on Object {
      return const {};
    }
  }

  @override
  Future<void> write(Map<String, StoredRulesFile> files) async {
    final file = await _file();
    await file.parent.create(recursive: true);
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(
      jsonEncode({
        'files': {
          for (final e in files.entries)
            e.key: {
              'text': e.value.text,
              'savedAt': e.value.savedAt.toUtc().toIso8601String(),
            },
        },
      }),
      flush: true,
    );
    await temp.rename(file.path);
  }
}

/// 앱에 넣은 `assets/rules/` 파일.
class BundleRulesAssets implements RulesAssets {
  BundleRulesAssets({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const folder = 'assets/rules';

  final AssetBundle _bundle;

  @override
  Future<String> read(String fileName) =>
      _bundle.loadString('$folder/$fileName');
}

/// [RulesFileKind] 목록 도우미: 파일 이름 목록.
extension RulesFileKindNames on Iterable<RulesFileKind> {
  List<String> get fileNames => [for (final k in this) k.fileName];
}
