// SPDX-FileCopyrightText: 2026 Neurama
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:convert';

import 'package:http/http.dart' as http;

class HubConnectTarget {
  final String? code;
  final String? server;

  const HubConnectTarget({this.code, this.server});

  bool get isValid =>
      (code != null && code!.isNotEmpty) ||
      (server != null && server!.isNotEmpty);
}

final Uri defaultHubConnectEndpoint = Uri.https(
  'vdomgoriytwiyogggihn.supabase.co',
  '/functions/v1/hub-email-auth',
);

final RegExp _validCodePattern = RegExp(r'^[A-Za-z0-9][A-Za-z0-9-]{3,63}$');
final RegExp _validHostPattern = RegExp(
  r'^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)+$',
);

String? normalizeHubCode(String? raw) {
  if (raw == null) return null;
  final trimmed = raw.trim().toUpperCase();
  return _validCodePattern.hasMatch(trimmed) ? trimmed : null;
}

String? normalizeAllowedHomeserver(String? raw) {
  if (raw == null) return null;
  var value = raw.trim().toLowerCase();
  if (value.isEmpty || value.length > 253) return null;
  if (value.startsWith('https://')) {
    value = value.substring('https://'.length);
  } else if (value.startsWith('http://')) {
    return null;
  }
  if (value.contains('/') ||
      value.contains('@') ||
      value.contains('?') ||
      value.contains('#')) {
    value = value.split('/').first;
  }
  if (!_validHostPattern.hasMatch(value)) return null;
  if (!value.endsWith('.neuramatech.com') &&
      !value.endsWith('.imfxtech.com')) {
    return null;
  }
  return value;
}

HubConnectTarget? parseHubConnectDeepLink(Uri uri) {
  final scheme = uri.scheme.toLowerCase();
  final host = uri.host.toLowerCase();
  final path = uri.path.toLowerCase();

  final isCustomConnect =
      scheme == 'com.imfxtech.chat' &&
      (host == 'connect' || path == '/connect' || path.endsWith('/connect'));
  if (isCustomConnect) {
    final code = normalizeHubCode(uri.queryParameters['code']);
    final server = normalizeAllowedHomeserver(uri.queryParameters['server']);
    if (code != null || server != null) {
      return HubConnectTarget(code: code, server: server);
    }
    return null;
  }

  final isUniversalHubLink =
      scheme == 'https' &&
      (host == 'www.neuramahub.com' || host == 'neuramahub.com') &&
      uri.pathSegments.length == 2 &&
      uri.pathSegments.first.toLowerCase() == 'app';
  if (isUniversalHubLink) {
    final code = normalizeHubCode(uri.pathSegments[1]);
    if (code != null) {
      return HubConnectTarget(code: code);
    }
  }

  return null;
}

String buildSignInConnectRoute(HubConnectTarget target) {
  final params = <String, String>{};
  if (target.code != null) params['code'] = target.code!;
  if (target.server != null) params['server'] = target.server!;
  return Uri(path: '/home/sign_in', queryParameters: params).toString();
}

Future<String> resolveHubAppCode(
  String code, {
  http.Client? httpClient,
  Uri? endpoint,
}) async {
  final normalized = normalizeHubCode(code);
  if (normalized == null) {
    throw const FormatException('Código de acesso inválido.');
  }

  final client = httpClient ?? http.Client();
  try {
    final response = await client
        .post(
          endpoint ?? defaultHubConnectEndpoint,
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'action': 'resolve_app_code',
            'code': normalized,
          }),
        )
        .timeout(const Duration(seconds: 12));

    if (response.statusCode != 200) {
      throw Exception('Código de acesso não encontrado ou expirado.');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Resposta inválida do HUB.');
    }

    final server = normalizeAllowedHomeserver(
      decoded['homeserver']?.toString(),
    );
    if (server == null) {
      throw const FormatException('Servidor da empresa indisponível.');
    }
    return server;
  } finally {
    if (httpClient == null) {
      client.close();
    }
  }
}
