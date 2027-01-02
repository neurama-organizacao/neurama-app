// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:fluffychat/config/app_config.dart';
import 'package:http/http.dart' as http;
import 'package:matrix/matrix.dart';

const _maxTextLength = 6000;
const _maxTitleLength = 100;
const _maxDescriptionLength = 1000;

/// O GitHub descarta o formulário sem avisar por volta de 4.600 caracteres.
const _maxUrlLength = 4000;

/// Frame da VM, do Chrome e do Firefox/Safari, nesta ordem. Cada um tem um
/// grupo para a função e um para o arquivo.
final _frame = RegExp(
  r'^#\d+ +([^@:\n]+) \(((?:package|dart):[^\s():]+)(?::\d+){0,2}\)$'
  r'|^[ \t]*at (?:(?:async )?([^@:\n]+) \()?(?:\S*/)?([\w.-]{1,99}\.js)(?::\d+){2}\)?$'
  r'|^([^\s@:]*)@(?:\S*/)?([\w.-]{1,99}\.js)(?::\d+){2}$',
  multiLine: true,
);

final _urlDirectory = RegExp(r'[a-z][a-z-]*://\S*/');

const _colon = '(?::|%3A)';
const _server =
    '$_colon'
    r'(?:\[[0-9a-f:.]+\]|[a-z0-9][\w.-]*)'
    '(?:$_colon'
    r'\d{1,5})?';

RegExp _ignoreCase(String source) => RegExp(source, caseSensitive: false);

/// A ordem importa. O grupo 1, quando existe, é mantido antes do rótulo.
final _maskRules = [
  (
    _ignoreCase(
      r'\b[a-z][a-z0-9+.-]{1,30}(?:://|%3A%2F%2F)[^\s"<>]+|\bmatrix:[a-z]+/[^\s"<>]+',
    ),
    '<url>',
  ),
  (_ignoreCase(r'\b(Bearer\s{1,3})[\w.~+/=-]{8,}'), '<token>'),
  (
    _ignoreCase(
      r'''((?:(?:(?:access|refresh|login|id|session|push)[_-]?token|password|passwd|passphrase|secret|pushkey|recovery[_ -]?key|api[_-]?key|authorization)["']?\s{0,3}[:=]|token(?:=|["']\s{0,3}:))\s{0,3})(?:"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*'|[^\s&,;)}\]]+)''',
    ),
    '<token>',
  ),
  (
    RegExp(r'\b(?:(?:sy[trl]|mat|mar|mct|mcr|mpt)_|eyJ)[\w.+/=~-]{6,}'),
    '<token>',
  ),
  (
    _ignoreCase(
      r'[\w.+-]{0,64}(?:@|%40)[^\s:"<>]{1,255}?'
      '$_server',
    ),
    '<user>',
  ),
  (
    _ignoreCase(
      r'(?:!|%21)(?:[^\s:"<>]{1,255}?'
      '$_server'
      r'|[\w+/%=-]{43,})|(?:#|%23)[^\s:"<>][^:\n"<>]{0,254}?'
      '$_server',
    ),
    '<room>',
  ),
  (
    _ignoreCase(
      r'(?:\$|%24)(?:[^\s:"<>]{1,255}?'
      '$_server'
      r'|[\w+/%=-]{43,})',
    ),
    '<event>',
  ),
  (RegExp(r'[\w.%+-]{1,64}@[\w-]{1,63}(?:\.[\w-]{1,63})+'), '<email>'),
  (
    _ignoreCase(
      r'''((?:host lookup|resolve host|connect(?:ion)? to|address|host(?:_?name)?|server(?:_?name)?)["']?\s{0,3}[:=]?\s{0,3}["'/]?)[\w-]{1,63}(?:\.[\w-]{1,63})+''',
    ),
    '<host>',
  ),
  (
    _ignoreCase(
      r'\b\d{1,3}(?:\.\d{1,3}){3}\b|\b[0-9a-f]{1,4}(?::[0-9a-f]{0,4}){3,7}',
    ),
    '<ip>',
  ),
  (
    RegExp(
      r'''(?:\b[A-Za-z]:\\|/(?:home|Users|data|storage|var|tmp|private|run|root|mnt)/)(?:[^\n"',:]|'(?=\w))+''',
    ),
    '<path>',
  ),
  (RegExp(r'\b(?=[A-Za-z_+/=-]{0,200}\d)[\w+/=-]{32,}'), '<token>'),
];

/// Identificador do erro, igual entre execuções e aparelhos.
String errorFingerprint(Object error, [StackTrace? stackTrace]) {
  final frames = _frame
      .allMatches('${stackTrace ?? ''}')
      .map(
        (m) => (
          function: m[1] ?? m[3] ?? m[5] ?? '',
          file: m[2] ?? m[4] ?? m[6] ?? '',
        ),
      )
      .where((frame) => frame.function.isNotEmpty)
      .toList();
  final appFrames = frames.where(
    (frame) =>
        frame.file.startsWith('package:fluffychat/') ||
        frame.file.startsWith('package:matrix/'),
  );
  final parts = [
    error.runtimeType.toString(),
    if (frames.isEmpty)
      maskPrivateData('$error\n${stackTrace ?? ''}')
    else
      for (final frame in (appFrames.isEmpty ? frames : appFrames).take(5))
        '${frame.file} ${frame.function}',
  ];
  return sha256
      .convert(utf8.encode(parts.join('\n')))
      .toString()
      .substring(0, 12);
}

/// Troca IDs, endereços, tokens e caminhos por rótulos. Os frames do
/// stacktrace só perdem o endereço do servidor.
String maskPrivateData(String text) {
  if (text.length > _maxTextLength) {
    // Corta em um espaço: um ID pela metade escaparia das regras.
    final end = text.lastIndexOf(RegExp(r'\s'), _maxTextLength);
    text = text.substring(0, end < 0 ? 0 : end);
  }
  return text.splitMapJoin(
    _frame,
    onMatch: (m) => m[0]!.replaceFirst(_urlDirectory, ''),
    onNonMatch: (part) => _maskRules.fold(
      part,
      (masked, rule) => masked.replaceAllMapped(
        rule.$1,
        (m) => '${m.groupCount == 0 ? '' : m[1]}${rule.$2}',
      ),
    ),
  );
}

/// Link do formulário de issue nova, mascarado e curto o bastante para o
/// GitHub aceitar.
Uri buildIssueUri({
  required String fingerprint,
  required String title,
  required String description,
  required String stackTrace,
  required String appVersion,
  required String platformInfo,
}) {
  final maskedTitle = maskPrivateData(title).replaceAll(RegExp(r'\s+'), ' ');
  var body = _truncate(maskPrivateData(description), _maxDescriptionLength);
  final lines = maskPrivateData(stackTrace).trimRight().split('\n');
  final lineCount = lines.length;

  Uri build() => AppConfig.newIssueUrl.replace(
    queryParameters: {
      'template': 'bug_report.yml',
      'title':
          '[Error $fingerprint] ${_truncate(maskedTitle, _maxTitleLength)}',
      'bug-description': body,
      'stacktrace': [...lines, if (lines.length < lineCount) '…'].join('\n'),
      'app-version': appVersion,
      'platform-info': platformInfo,
    },
  );

  var uri = build();
  while (uri.toString().length > _maxUrlLength) {
    if (lines.isNotEmpty) {
      lines.removeLast();
    } else if (body.isNotEmpty) {
      body = body.substring(0, body.length ~/ 2);
    } else {
      break;
    }
    uri = build();
  }
  return uri;
}

String _truncate(String text, int maxLength) =>
    text.length <= maxLength ? text : '${text.substring(0, maxLength)}…';

/// Issue deste repositório com o mesmo identificador no título, ou null. Nunca
/// lança: sem resposta, quem chama segue para o formulário.
Future<Uri?> searchIssue(String fingerprint) async {
  try {
    final response = await http
        .get(
          Uri.https('api.github.com', '/search/issues', {
            'q':
                '$fingerprint in:title is:issue repo:${AppConfig.githubRepository}',
          }),
        )
        .timeout(const Duration(seconds: 3));
    if (response.statusCode != 200) return null;
    final issueUrl = RegExp(
      '^https://github\\.com/${AppConfig.githubRepository}/issues/\\d+\$',
    );
    if (jsonDecode(utf8.decode(response.bodyBytes)) case {
      'items': final List<Object?> items,
    }) {
      for (final item in items) {
        if (item
            case {'title': final String title, 'html_url': final String url}
            when title.contains('[Error $fingerprint]') &&
                issueUrl.hasMatch(url)) {
          return Uri.parse(url);
        }
      }
    }
  } catch (e, s) {
    Logs().w('Unable to search for existing issues on GitHub', e, s);
  }
  return null;
}
