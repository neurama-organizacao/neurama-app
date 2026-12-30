// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/chat/chat.dart';
import 'package:fluffychat/pages/chat/events/message.dart';
import 'package:fluffychat/pages/chat/typing_indicators.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';
// ignore: implementation_imports
import 'package:matrix/src/models/timeline_chunk.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../utils/test_client.dart';
import '../../utils/typing.dart';

class _FakeMatrixState extends Fake implements MatrixState {
  _FakeMatrixState(this.client, this.store);

  @override
  final Client client;

  @override
  final SharedPreferences store;

  @override
  bool get isMultiAccount => false;

  @override
  bool get hasComplexBundles => false;

  @override
  String toString({DiagnosticLevel minLevel = DiagnosticLevel.info}) =>
      'FakeMatrixState';
}

void main() {
  late Client client;
  late SharedPreferences store;
  late Room room;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    store = await AppSettings.init(loadWebConfigFile: false);
    await L10n.delegate.load(const Locale('pt', 'BR'));
    client = await prepareTestClient();
  });

  // Com o balão na tela, pumpAndSettle não termina: a animação dele é contínua.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<ChatController> pumpChatPage(WidgetTester tester) async {
    room = Room(id: '!a:example.org', client: client);
    room.setState(User('@a:example.org', membership: 'join', room: room));
    await tester.pumpWidget(
      Provider<MatrixState>.value(
        value: _FakeMatrixState(client, store),
        child: MaterialApp(
          locale: const Locale('pt', 'BR'),
          localizationsDelegates: [
            ...L10n.localizationsDelegates,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: L10n.supportedLocales,
          home: ChatPageWithRoom(
            room: room,
            timeline: Timeline(
              room: room,
              chunk: TimelineChunk(
                events: [
                  for (var i = 0; i < 40; i++)
                    Event(
                      eventId: 'e$i',
                      type: EventTypes.Message,
                      senderId: '@a:example.org',
                      originServerTs: DateTime(2026),
                      content: {'msgtype': 'm.text', 'body': 'Mensagem $i'},
                      room: room,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await settle(tester);
    return tester.state(find.byType(ChatPageWithRoom));
  }

  testWidgets('a última mensagem fica acima do balão "digitando"', (
    tester,
  ) async {
    await pumpChatPage(tester);
    final lastMessage = find.byType(Message).first;
    final bottom = tester.getRect(lastMessage).bottom;

    setTyping(room, ['@a:example.org']);
    await settle(tester);
    expect(
      tester.getRect(lastMessage).bottom,
      closeTo(bottom - typingIndicatorHeight, .01),
    );
    expect(
      tester.getRect(lastMessage).bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(TypingBubble)).top),
    );

    setTyping(room);
    await settle(tester);
    expect(tester.getRect(lastMessage).bottom, closeTo(bottom, .01));
  });

  testWidgets('o botão de descer some se o balão fecha perto do fim', (
    tester,
  ) async {
    final chat = await pumpChatPage(tester);
    setTyping(room, ['@a:example.org']);
    await settle(tester);
    chat.scrollController.jumpTo(50);
    await settle(tester);
    expect(chat.showScrollDownButton, isTrue);

    setTyping(room);
    await settle(tester);
    expect(chat.scrollController.offset, closeTo(12, .01));
    expect(chat.showScrollDownButton, isFalse);
  });
}
