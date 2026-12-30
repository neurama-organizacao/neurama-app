// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/pages/chat_list/chat_list.dart';
import 'package:fluffychat/pages/chat_list/chat_list_item.dart';
import 'package:fluffychat/pages/chat_list/search_title.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';

import 'chat_list_test_app.dart';

void main() {
  late Client client;

  setUpAll(() async {
    client = await prepareChatListClient();
  });

  setUp(() {
    client.rooms
      ..clear()
      ..addAll([
        testRoom(client, 'Ana Souza'),
        testRoom(client, 'Financeiro', notificationCount: 2),
        testRoom(client, 'Suporte'),
      ]);
  });

  PublishedRoomsChunk publicRoom(String name, {String? type}) =>
      PublishedRoomsChunk(
        name: name,
        roomType: type,
        roomId: '!$name:example.org',
        guestCanJoin: false,
        numJoinedMembers: 1,
        worldReadable: false,
      );

  Future<void> showSearch(
    WidgetTester tester,
    TestChatListController controller,
    String text, {
    bool serverResults = false,
  }) async {
    controller.update(() {
      controller.isSearchMode = true;
      controller.searchController.text = text;
      if (serverResults) {
        controller.userSearchResult = SearchUserDirectoryResponse(
          limited: false,
          results: [Profile(userId: '@bia:example.org', displayName: 'Bia')],
        );
        controller.roomSearchResult = QueryPublicRoomsResponse(
          chunk: [
            publicRoom('Aberta'),
            publicRoom('Comunidade', type: 'm.space'),
          ],
        );
      }
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  Finder inSection(String title, Finder finder) => find.descendant(
    of: find.widgetWithText(SearchTitle, title),
    matching: finder,
  );

  testWidgets('Conversas vem primeiro', (tester) async {
    final controller = await pumpChatList(tester, client);
    await showSearch(tester, controller, 'ana', serverResults: true);

    expect(sectionTitles(tester), [
      'Conversas',
      'Mensagens',
      'Usuários',
      'Salas públicas',
      'Espaços públicos',
    ]);
  });

  testWidgets('contador bate com as conversas listadas', (tester) async {
    final controller = await pumpChatList(tester, client);
    await showSearch(tester, controller, 'ana ');

    expect(inSection('Conversas', find.text('1')), findsOneWidget);
    expect(find.byType(ChatListItem), findsOneWidget);
    expect(find.text('Ana Souza'), findsOneWidget);
  });

  testWidgets('busca sem texto lista todas', (tester) async {
    final controller = await pumpChatList(tester, client);
    await showSearch(tester, controller, '');

    expect(inSection('Conversas', find.text('3')), findsOneWidget);
    expect(find.byType(ChatListItem), findsNWidgets(3));
  });

  testWidgets('filtro de não lidas vale na busca', (tester) async {
    final controller = await pumpChatList(tester, client);
    controller.update(() => controller.activeFilter = ActiveFilter.unread);
    await showSearch(tester, controller, '');

    expect(inSection('Conversas', find.text('1')), findsOneWidget);
    expect(find.byType(ChatListItem), findsOneWidget);
    expect(find.text('Financeiro'), findsOneWidget);
  });

  testWidgets('recolher esconde a lista e mantém o contador', (tester) async {
    final controller = await pumpChatList(tester, client);
    await showSearch(tester, controller, '');
    await tester.tap(find.text('Conversas'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(ChatListItem), findsNothing);
    expect(inSection('Conversas', find.text('3')), findsOneWidget);
  });

  testWidgets('o fim da busca respeita a área segura', (tester) async {
    client.rooms.addAll([
      for (var i = 0; i < 20; i++) testRoom(client, 'Sala $i'),
    ]);
    final controller = await pumpChatList(
      tester,
      client,
      safeArea: const EdgeInsets.only(bottom: 34),
    );
    await showSearch(tester, controller, '', serverResults: true);
    controller.scrollController.jumpTo(
      controller.scrollController.position.maxScrollExtent,
    );
    await tester.pump();

    expect(tester.getBottomLeft(find.text('Comunidade')).dy, lessThan(766));
    expect(
      tester.getBottomLeft(find.byKey(const ValueKey('search_publicSpaces'))),
      const Offset(0, 766),
    );
  });

  testWidgets('fora da busca nada muda', (tester) async {
    await pumpChatList(tester, client);

    expect(find.byType(FilterChip), findsNWidgets(4));
    expect(find.byType(SearchTitle), findsNothing);
    expect(find.byType(ChatListItem), findsNWidgets(3));
  });
}
