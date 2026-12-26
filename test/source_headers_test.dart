import 'package:flutter_test/flutter_test.dart';
import 'package:zangetsu_source_bridge/zangetsu_source_bridge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final source = MSource(id: 1, name: 'Proof', baseUrl: 'https://example.com');

  Future<Map<String, String>> headersOf(
    String code,
    MangayomiCodeLanguage language,
  ) async {
    final worker = MangayomiRuntimeWorker(source, code, language);
    addTearDown(worker.dispose);
    return worker.getHeaders('https://example.com');
  }

  test('JavaScript source headers reach the worker', () async {
    expect(
      await headersOf('''
class DefaultExtension extends MProvider {
  getHeaders(url) { return {Referer: this.source.baseUrl + '/'}; }
}
''', MangayomiCodeLanguage.javascript),
      {'Referer': 'https://example.com/'},
    );
  });

  test('JavaScript source without headers gives none', () async {
    expect(
      await headersOf(
        'class DefaultExtension extends MProvider {}',
        MangayomiCodeLanguage.javascript,
      ),
      isEmpty,
    );
  });

  test('Dart source headers reach the worker', () async {
    expect(
      await headersOf('''
import 'package:mangayomi/bridge_lib.dart';
class Proof extends MProvider {
  Proof(this.source);
  MSource source;
  @override
  Map<String, String> get headers => {'Referer': '\${source.baseUrl}/'};
}
Proof main(MSource source) => Proof(source);
''', MangayomiCodeLanguage.dart),
      {'Referer': 'https://example.com/'},
    );
  });

  test('Dart source without headers gives none', () async {
    expect(
      await headersOf('''
import 'package:mangayomi/bridge_lib.dart';
class Proof extends MProvider {
  Proof(this.source);
  MSource source;
}
Proof main(MSource source) => Proof(source);
''', MangayomiCodeLanguage.dart),
      isEmpty,
    );
  });

  test('repository headers survive install, and bad ones are ignored', () {
    MangayomiSource read(Object? headers) => MangayomiSource.fromManifest({
      'id': 1,
      'name': 'Proof',
      'baseUrl': 'https://example.com',
      'sourceCodeUrl': 'https://example.com/source.js',
      'version': '1',
      'itemType': 0,
      'sourceCodeLanguage': 1,
      'lang': 'en',
      'headers': headers,
    }, Uri.parse('https://example.com/index.json'));

    final parsed = read('{"Referer":"https://example.com/"}');
    expect(parsed.headers, {'Referer': 'https://example.com/'});
    expect(
      MangayomiSource.fromManifest(
        parsed.toManifest(),
        parsed.repository,
      ).headers,
      parsed.headers,
    );
    expect(read('not json').headers, isEmpty);
    expect(read('').headers, isEmpty);
    expect(read(null).headers, isEmpty);
  });
}
