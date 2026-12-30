// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/pages/chat/typing_indicators.dart';
import 'package:fluffychat/pages/chat/typing_spacer.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/neu_bot.dart';
import 'package:fluffychat/widgets/typing_animation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';

import '../../utils/test_client.dart';
import '../../utils/typing.dart';

void main() {
  late Client client;
  late Room room;

  setUpAll(() async {
    client = await prepareTestClient();
    room = Room(id: '!a:example.org', client: client);
  });

  User user(String localpart) => User(
    '@$localpart:example.org',
    displayName: 'Pessoa $localpart',
    membership: 'join',
    room: room,
  );

  // Ids com zeros à esquerda, para a ordem alfabética ser a numérica.
  List<User> people(int count) => [
    for (var i = 1; i <= count; i++) user('u${'$i'.padLeft(3, '0')}'),
  ];

  // Só pump(): a animação do balão nunca termina.
  Future<void> pumpBubble(WidgetTester tester, List<User> users) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                height: 30,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [TypingBubble(users: users, client: client)],
                ),
              ),
            ),
          ),
        ),
      );

  // Nomes na ordem em que aparecem na tela, da esquerda para a direita.
  List<String?> namesOnScreen(WidgetTester tester) {
    final avatars = find.byType(Avatar);
    final entries = [
      for (var i = 0; i < avatars.evaluate().length; i++)
        (
          tester.getTopLeft(avatars.at(i)).dx,
          tester.widget<Avatar>(avatars.at(i)).name,
        ),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final (_, name) in entries) name];
  }

  for (final count in [1, 2, 3]) {
    testWidgets('$count digitando: $count fotos, sem "+N"', (tester) async {
      await pumpBubble(tester, people(count));

      expect(find.byType(Avatar), findsNWidgets(count));
      expect(find.textContaining('+'), findsNothing);
    });
  }

  for (final (count, label) in [(4, '+2'), (150, '+99')]) {
    testWidgets('$count digitando: 2 fotos e "$label"', (tester) async {
      await pumpBubble(tester, people(count));

      expect(find.byType(Avatar), findsNWidgets(2));
      expect(find.text(label), findsOneWidget);
      expect(
        tester.getCenter(find.text(label)).dx,
        greaterThan(tester.getCenter(find.byType(Avatar).last).dx),
      );
    });
  }

  testWidgets('fotos seguem a ordem dos ids, não a da lista', (tester) async {
    final users = [user('c'), user('a'), user('b')];
    await pumpBubble(tester, users);

    expect(namesOnScreen(tester), ['Pessoa a', 'Pessoa b', 'Pessoa c']);
    expect(users.map((u) => u.id), [
      '@c:example.org',
      '@a:example.org',
      '@b:example.org',
    ], reason: 'a lista recebida não pode ser alterada');

    await pumpBubble(tester, users.reversed.toList());
    expect(namesOnScreen(tester), ['Pessoa a', 'Pessoa b', 'Pessoa c']);
  });

  testWidgets('ordem na tela: foto, Neu e pontinhos', (tester) async {
    await pumpBubble(tester, people(1));

    final avatar = tester.getRect(find.byType(Avatar));
    final neu = tester.getRect(find.byType(NeuBot));
    final dots = tester.getRect(find.byType(TypingAnimation));
    expect(avatar.right, lessThan(neu.left));
    expect(neu.right, lessThan(dots.left));
  });

  testWidgets('foto de 22x22 e balão com 30 de altura', (tester) async {
    await pumpBubble(tester, people(3));

    final avatars = find.byType(Avatar);
    for (var i = 0; i < 3; i++) {
      expect(tester.getSize(avatars.at(i)), const Size(22, 22));
    }
    expect(tester.getSize(find.byType(TypingBubble)).height, 30);
  });

  group('balão e espaçador da lista', () {
    late StateSetter rebuildScope;

    Future<void> pumpScope(WidgetTester tester, List<String> typing) async {
      setTyping(room, typing);
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (_, setState) {
              rebuildScope = setState;
              return TypingScope(
                room: room,
                ownUserId: '@eu:example.org',
                child: Column(
                  children: [
                    Expanded(
                      child: Builder(
                        builder: (context) => Padding(
                          padding: MediaQuery.viewInsetsOf(context),
                          child: CustomScrollView(
                            reverse: true,
                            slivers: [TypingSpacer(onSettled: () {})],
                          ),
                        ),
                      ),
                    ),
                    const TypingIndicators(),
                  ],
                ),
              );
            },
          ),
        ),
      );
    }

    // Altura do balão, depois de conferir que o espaçador tem a mesma.
    double height(WidgetTester tester) {
      final bubble = tester.getSize(find.byType(TypingIndicators)).height;
      final spacer = tester.renderObject<RenderSliver>(
        find.byType(TypingSpacer, skipOffstage: false),
      );
      expect(spacer.geometry!.scrollExtent, closeTo(bubble, 1e-6));
      return bubble;
    }

    Future<void> pumpFrames(WidgetTester tester, int count) async {
      for (var i = 0; i < count; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        height(tester);
      }
    }

    testWidgets('mesma altura em todos os quadros, mesmo reabrindo no meio', (
      tester,
    ) async {
      await pumpScope(tester, []);
      expect(height(tester), 0);

      setTyping(room, ['@a:example.org']);
      await pumpFrames(tester, 20);
      expect(height(tester), typingIndicatorHeight);

      setTyping(room);
      await pumpFrames(tester, 8);
      expect(height(tester), inExclusiveRange(0, typingIndicatorHeight));

      setTyping(room, ['@a:example.org', '@b:example.org']);
      await pumpFrames(tester, 20);
      expect(height(tester), typingIndicatorHeight);

      setTyping(room);
      await pumpFrames(tester, 20);
      expect(height(tester), 0);
    });

    testWidgets('só o próprio usuário digitando: fechados', (tester) async {
      await pumpScope(tester, []);
      setTyping(room, ['@eu:example.org']);
      await pumpFrames(tester, 20);
      expect(height(tester), 0);
    });

    testWidgets('m.typing expirado sem evento: os dois mudam juntos', (
      tester,
    ) async {
      await pumpScope(tester, ['@a:example.org']);
      expect(height(tester), typingIndicatorHeight);

      room.ephemerals.remove('m.typing');
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await pumpFrames(tester, 20);
      expect(height(tester), typingIndicatorHeight);

      rebuildScope(() {});
      await pumpFrames(tester, 20);
      expect(height(tester), 0);
    });
  });
}
