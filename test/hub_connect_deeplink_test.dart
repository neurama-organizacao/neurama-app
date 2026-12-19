// SPDX-FileCopyrightText: 2026 Neurama
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:convert';

import 'package:fluffychat/utils/hub_connect_deeplink.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('HubConnectDeepLink', () {
    test(
      'reconhece deep link customizado com.imfxtech.chat://chat/connect?code=...',
      () {
        final target = parseHubConnectDeepLink(
          Uri.parse('com.imfxtech.chat://chat/connect?code=neu-demo-4827'),
        );
        expect(target, isNotNull);
        expect(target!.code, 'NEU-DEMO-4827');
        expect(target.server, isNull);
        expect(
          buildSignInConnectRoute(target),
          '/home/sign_in?code=NEU-DEMO-4827',
        );
      },
    );

    test(
      'reconhece universal link https://www.neuramahub.com/app/NEU-DEMO-4827',
      () {
        final target = parseHubConnectDeepLink(
          Uri.parse('https://www.neuramahub.com/app/NEU-DEMO-4827'),
        );
        expect(target, isNotNull);
        expect(target!.code, 'NEU-DEMO-4827');
      },
    );

    test('aceita somente servidores neuramatech.com ou imfxtech.com', () {
      expect(
        normalizeAllowedHomeserver('https://chat.aurora.neuramatech.com/'),
        'chat.aurora.neuramatech.com',
      );
      expect(
        normalizeAllowedHomeserver('chat.adm.vps.imfxtech.com'),
        'chat.adm.vps.imfxtech.com',
      );
      expect(
        normalizeAllowedHomeserver('http://chat.aurora.neuramatech.com'),
        isNull,
      );
      expect(normalizeAllowedHomeserver('evil.example.com'), isNull);
    });

    test('ignora deep links de chat comum', () {
      final target = parseHubConnectDeepLink(
        Uri.parse('com.imfxtech.chat://chat/@bot:chat.neuramatech.com'),
      );
      expect(target, isNull);
    });

    test(
      'resolveHubAppCode consulta o HUB e devolve o homeserver validado',
      () async {
        final client = MockClient((request) async {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['action'], 'resolve_app_code');
          expect(body['code'], 'NEU-DEMO-4827');
          return http.Response(
            jsonEncode({
              'ok': true,
              'homeserver': 'https://chat.aurora.neuramatech.com',
            }),
            200,
          );
        });

        final server = await resolveHubAppCode(
          'neu-demo-4827',
          httpClient: client,
        );
        expect(server, 'chat.aurora.neuramatech.com');
      },
    );
  });
}
