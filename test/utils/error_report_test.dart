// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';
import 'dart:convert';

import 'package:fluffychat/config/app_config.dart';
import 'package:fluffychat/utils/error_report.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _fingerprint = 'abcdef012345';
const _issues = 'https://github.com/${AppConfig.githubRepository}/issues';

const _vmStack = '''
#0      Foo.bar (package:fluffychat/x.dart:12:3)
<asynchronous suspension>
#1      Foo.baz.<anonymous closure> (package:fluffychat/y.dart:40)
#2      _rootRun (dart:async/zone.dart:1399:13)
''';

const _chromeStack = '''
TypeError: x
    at https://chat.example.com/main.dart.js:1:2
    at Object.l (https://chat.example.com/main.dart.js:6089:10)
    at cS.byp (https://chat.example.com/main.dart.js:261149:10)''';

Uri _build({
  String title = 'Flutter error',
  String description = 'x',
  String stackTrace = _vmStack,
}) => buildIssueUri(
  fingerprint: _fingerprint,
  title: title,
  description: description,
  stackTrace: stackTrace,
  appVersion: '1.3.2',
  platformInfo: 'Android',
);

Future<Uri?> _search(Future<http.Response> Function(http.Request) handler) =>
    http.runWithClient(
      () => searchIssue(_fingerprint),
      () => MockClient(handler),
    );

http.Response _found({
  String title = '[Error $_fingerprint] Flutter error',
  String url = '$_issues/7',
}) => http.Response(
  jsonEncode({
    'items': [
      {'title': title, 'html_url': url},
    ],
  }),
  200,
);

void main() {
  group('errorFingerprint', () {
    String fingerprint(
      String stack, [
      Object error = const FormatException(),
    ]) => errorFingerprint(error, StackTrace.fromString(stack));

    test('tem 12 hexadecimais e valor fixo', () {
      expect(fingerprint(_vmStack), '18f62aa90011');
    });

    test('ignora linha, coluna, mensagem e frames de fora do app', () {
      const other = '''
#0      StandardMethodCodec.decodeEnvelope (package:flutter/src/services/message_codecs.dart:653)
#1      Foo.bar (package:fluffychat/x.dart:99)
<asynchronous suspension>
#2      Foo.baz.<anonymous closure> (package:fluffychat/y.dart:41:7)
''';
      expect(
        fingerprint(other, const FormatException('@ana:example.com')),
        fingerprint(_vmStack),
      );
    });

    test('muda com o tipo, a função e o arquivo', () {
      expect({
        fingerprint(_vmStack),
        fingerprint(_vmStack, StateError('x')),
        fingerprint(_vmStack.replaceAll('Foo.bar', 'Foo.qux')),
        fingerprint(_vmStack.replaceAll('x.dart', 'z.dart')),
        fingerprint(_vmStack.replaceAll('.<anonymous closure>', '')),
      }, hasLength(5));
    });

    test('na web não depende do servidor', () {
      expect(
        fingerprint(_chromeStack),
        fingerprint(
          _chromeStack.replaceAll('chat.example.com', 'example.org/web'),
        ),
      );
      expect(
        fingerprint('a1@https://example.com/main.dart.js:1:2'),
        isNot(fingerprint('b2@https://example.com/main.dart.js:1:2')),
      );
    });

    test('sem stack usa a mensagem mascarada', () {
      final ana = errorFingerprint(Exception('falha de @ana:example.com'));
      expect(ana, errorFingerprint(Exception('falha de @bia:example.org')));
      expect(ana, isNot(errorFingerprint(Exception('outra falha'))));
      expect(
        errorFingerprint(Exception('x')),
        errorFingerprint(Exception('x'), StackTrace.empty),
      );
    });
  });

  group('maskPrivateData', () {
    const masked = {
      'Falha de @ana.b=c/d+e:example.com:8448 agora': 'Falha de <user> agora',
      '@ana:[2001:db8::1]:8448': '<user>',
      'ana@example.com:8448': '<user>',
      '@o\'brien:example.com': '<user>',
      '@José:example.com': '<user>',
      '!abcDEF:example.com': '<room>',
      '!Rq_-Rq_-Rq_-Rq_-Rq_-Rq_-Rq_-Rq_-Rq_-Rq_-ab1 z': '<room> z',
      '\$Rq_-Rq_-Rq_-Rq_-Rq_-Rq_-Rq_-Rq_-Rq_-Rq_-ab1 z': '<event> z',
      '\$143273582443PhrSn:example.com': '<event>',
      '#sala:example.com': '<room>',
      '#sala geral:example.com': '<room>',
      '/rooms/%21abc%3Aexample.com/send': '/rooms/<room>/send',
      '/profile/%40ana%3Aexample.com%3A8448/x': '/profile/<user>/x',
      'ClientException: timeout, uri=https://matrix.example.com/_matrix/client/v3/sync?access_token=abc&x=1':
          'ClientException: timeout, uri=<url>',
      'mxc://example.com/AbC123 e com.imfxtech.chat://chat/x e matrix:u/ana:example.com?action=chat':
          '<url> e <url> e <url>',
      'next=https%3A%2F%2Fexample.com%2Fx': 'next=<url>',
      'Authorization: Bearer abcdefgh12345678':
          'Authorization: <token> <token>',
      '{"access_token":"abc123","device_id":"X"}':
          '{"access_token":<token>,"device_id":"X"}',
      '{access_token: abc123, expires: 1}':
          '{access_token: <token>, expires: 1}',
      '{"password":"minha \\"senha\\" longa","x":1}':
          '{"password":<token>,"x":1}',
      'token=abc&x=1': 'token=<token>&x=1',
      'Invalid macaroon syt_YW5h_KfJetOcLWEKCvYdKnQLV_0i3W80.':
          'Invalid macaroon <token>',
      'mat_abcdefghijklmnopqrstuvwxyz1234_abcdef': '<token>',
      'eyJhbGciOiJub25lIn0.eyJzdWIiOiJhbmEifQ.abc': '<token>',
      'FormatException: Invalid character\nAb3dAb3dAb3dAb3dAb3dAb3dAb3dAb3dAb3d':
          'FormatException: Invalid character\n<token>',
      'contato ana@example.com falhou': 'contato <email> falhou',
      'Failed host lookup: \'matrix.example.com\' (OS Error: No address associated with hostname, errno = 7)':
          'Failed host lookup: \'<host>\' (OS Error: No address associated with hostname, errno = 7)',
      'Unable to resolve host "matrix.example.com": No address':
          'Unable to resolve host "<host>": No address',
      'Connection refused, address = matrix.example.com, port = 3':
          'Connection refused, address = <host>, port = 3',
      'Failed to connect to matrix.example.com/192.0.2.1:443':
          'Failed to connect to <host>/<ip>:443',
      'address = 192.0.2.1, port = 443': 'address = <host>, port = 443',
      'peer 192.0.2.1:443 e 2001:db8::1': 'peer <ip>:443 e <ip>',
      'Cannot open file, path = \'/data/user/0/com.example/cache/exame da maria.pdf\' (OS Error: x, errno = 2)':
          'Cannot open file, path = \'<path>\' (OS Error: x, errno = 2)',
      'C:\\Users\\Ana Maria\\x.txt: negado': '<path>: negado',
      '    at Object.l (https://chat.example.com/web/main.dart.js:6089:10)':
          '    at Object.l (main.dart.js:6089:10)',
      '    at https://chat.example.com/main.dart.js:261104:3':
          '    at main.dart.js:261104:3',
      '    at async a.b (https://chat.example.com/main.dart.js_1.part.js:2:3)':
          '    at async a.b (main.dart.js_1.part.js:2:3)',
      '\$2@https://chat.example.com/main.dart.js:124739:5':
          '\$2@main.dart.js:124739:5',
      'dBr/<@https://chat.example.com/main.dart.js:4625:65':
          'dBr/<@main.dart.js:4625:65',
      '@https://chat.example.com/main.dart.js:5:1': '@main.dart.js:5:1',
      '#0      main (file:///home/ana/app/lib/main.dart:3:4)':
          '#0      main (<url>',
      '#0 x @ana:example.com (package:a/b.dart:1:2)':
          '#0 x <user> (package:a/b.dart:1:2)',
    };
    for (final MapEntry(:key, :value) in masked.entries) {
      test('mascara $key', () => expect(maskPrivateData(key), value));
    }

    const untouched = [
      'M_UNKNOWN_TOKEN: Token is not active',
      'M_FORBIDDEN: You are not invited to this room.',
      'Null check operator used on a null value',
      'PlatformException(error, No active stream to cancel, null, null)',
      'TimeoutException after 0:00:30.000000: Future not completed',
      'type \'Null\' is not a subtype of type \'Map<String, Object?>\'',
      'RangeError (index): Invalid value: Not in inclusive range 0..2: 3',
      'HTTP 404 /_matrix/client/v3/sync às 12:30:45 2027-01-02T12:30:45.000Z',
      'MissingPluginException(No implementation found for method getAll on channel plugins.flutter.io/package_info)',
      '#0      StandardMethodCodec.decodeEnvelope (package:flutter/src/services/message_codecs.dart:653)',
      '#1      _rootRun (dart:async/zone.dart:1399:13)',
      '#12     Foo.bar.<anonymous closure> (package:fluffychat/x.dart:1:2)',
      '<asynchronous suspension>',
      '#3      new Foo.named (package:fluffychat/x.dart)',
      '#4      List.[] (dart:core-patch/growable_array.dart:264:36)',
      '#5      StringX|ext (package:fluffychat/umArquivoDeNomeMuitoCompridoComNumero123.dart:1:2)',
      '    #00 abs 00007b062374b2d6 virt 00000000016912d6 _kDartSnapshotText+0xc312d6',
      '    at Object.l [as \$1] (main.dart.js:1:2)',
      '\$2@main.dart.js:124739:5',
    ];
    for (final text in untouched) {
      test('mantém $text', () => expect(maskPrivateData(text), text));
    }

    test('texto longo não deixa um ID pela metade', () {
      final text = '${'x ' * 2995}@ana.maria.da.silva:example.com fim';
      expect(maskPrivateData(text), isNot(contains('ana')));
    });
  });

  group('buildIssueUri', () {
    test('mascara título, descrição e stacktrace', () {
      const id = 'em @ana:example.com !abc:example.com syt_YW5h_abcdefghijkl';
      final uri = _build(title: id, description: id, stackTrace: id);
      expect(uri.queryParameters, {
        'template': 'bug_report.yml',
        'title': '[Error $_fingerprint] em <user> <room> <token>',
        'bug-description': 'em <user> <room> <token>',
        'stacktrace': 'em <user> <room> <token>',
        'app-version': '1.3.2',
        'platform-info': 'Android',
      });
      expect('$uri', startsWith('$_issues/new?'));
    });

    test('corta o fim do stacktrace em linhas inteiras', () {
      final frames = [
        for (var i = 0; i < 90; i++)
          '#$i      Foo.bar (package:fluffychat/x.dart:$i:3)',
      ];
      final uri = _build(stackTrace: frames.join('\n'));
      final lines = uri.queryParameters['stacktrace']!.split('\n');
      expect('$uri'.length, inInclusiveRange(3800, 4000));
      expect(lines.last, '…');
      expect(lines.take(lines.length - 1), frames.take(lines.length - 1));
    });

    test('respeita o limite com texto que cresce ao ser codificado', () {
      final uri = _build(
        title: '字' * 500,
        description: '字' * 5000,
        stackTrace: '字' * 5000,
      );
      expect('$uri'.length, lessThanOrEqualTo(4000));
    });
  });

  group('searchIssue', () {
    test('procura o identificador do título neste repositório', () async {
      late Uri requested;
      final result = await _search((request) async {
        requested = request.url;
        return _found(title: _build().queryParameters['title']!);
      });
      expect(result, Uri.parse('$_issues/7'));
      expect(requested.host, 'api.github.com');
      expect(
        requested.queryParameters['q'],
        '$_fingerprint in:title is:issue repo:${AppConfig.githubRepository}',
      );
    });

    final failures = <String, Future<http.Response> Function(http.Request)>{
      'sem resultado': (_) async => http.Response('{"items":[]}', 200),
      'título com outro identificador': (_) async =>
          _found(title: '[Error 000000000000] $_fingerprint'),
      'issue de outro repositório': (_) async =>
          _found(url: 'https://github.com/example/app/issues/7'),
      'endereço com sobra': (_) async => _found(url: '$_issues/7?x=1'),
      'limite de consultas': (_) async => http.Response('{}', 403),
      'resposta que não é JSON': (_) async => http.Response('<html>', 200),
      'sem rede': (_) async => throw http.ClientException('sem rede'),
    };
    for (final MapEntry(:key, :value) in failures.entries) {
      test(
        '$key devolve null',
        () async => expect(await _search(value), isNull),
      );
    }

    testWidgets('desiste depois de 3 segundos', (tester) async {
      Uri? result = Uri();
      unawaited(
        _search(
          (_) => Completer<http.Response>().future,
        ).then((uri) => result = uri),
      );
      await tester.pump(const Duration(milliseconds: 2900));
      expect(result, isNotNull);
      await tester.pump(const Duration(milliseconds: 200));
      expect(result, isNull);
    });
  });
}
