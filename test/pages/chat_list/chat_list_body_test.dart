// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';

import 'package:fluffychat/pages/chat_list/chat_list.dart';
import 'package:fluffychat/pages/chat_list/chat_list_item.dart';
import 'package:fluffychat/pages/chat_list/search_title.dart';
import 'package:fluffychat/utils/semantic_message_search.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show Request, Response;
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';

import 'chat_list_test_app.dart';

class _GatedApi extends FakeMatrixApi {
  final gates = <Future<void>>[];

  @override
  FutureOr<Response> mockIntercept(Request request) async {
    if (request.url.path == '/_matrix$publicRoomsPath' && gates.isNotEmpty) {
      await gates.removeAt(0);
    }
    return super.mockIntercept(request);
  }
}

const publicRoomsPath = '/client/v3/publicRooms';
const usersPath = '/client/v3/user_directory/search';

void main() {
  late Client client;
  final api = _GatedApi();

  setUpAll(() async {
    client = await prepareChatListClient(api: api);
  });

  setUp(() {
    api.gates.clear();
    FakeMatrixApi.calledEndpoints.clear();
    api.api['POST']![publicRoomsPath] = (_) => {'chunk': []};
    api.api['POST']![usersPath] = (_) => {'results': [], 'limited': false};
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

  SemanticSearchHit messageHit() {
    const sender = '@bia:example.org';
    const body = 'recado da ana';
    final room = client.rooms.first
      ..setState(
        StrippedStateEvent(
          type: EventTypes.RoomMember,
          senderId: sender,
          stateKey: sender,
          content: {'membership': 'join', 'displayname': 'Bia'},
        ),
      );
    return SemanticSearchHit(
      room: room,
      event: Event(
        type: EventTypes.Message,
        eventId: r'$msg',
        senderId: sender,
        originServerTs: DateTime(2026),
        room: room,
        content: {'msgtype': MessageTypes.Text, 'body': body},
      ),
      body: body,
      snippet: body,
      score: 1,
      isSemanticMatch: false,
      matchedTokens: {'ana'},
    );
  }

  Future<void> showSearch(
    WidgetTester tester,
    TestChatListController controller,
    String text, {
    bool messageResults = false,
    bool serverResults = false,
  }) async {
    controller.update(() {
      controller.isSearchMode = true;
      controller.searchController.text = text;
      if (messageResults) controller.messageSearchResults = [messageHit()];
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

  // A rede falsa e o banco respondem fora do relógio falso do teste.
  Future<void> flushRealAsync(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 10));
  }

  Future<void> finishSearch(
    WidgetTester tester,
    TestChatListController controller,
  ) async {
    for (
      var i = 0;
      i < 100 && (controller.isSearching || controller.isSearchingMessages);
      i++
    ) {
      await flushRealAsync(tester);
    }
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> openGate(WidgetTester tester, Completer<void> gate) async {
    gate.complete();
    for (var i = 0; i < 10; i++) {
      await flushRealAsync(tester);
    }
  }

  Future<void> search(
    WidgetTester tester,
    TestChatListController controller,
    String text,
  ) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump(const Duration(milliseconds: 500));
    await finishSearch(tester, controller);
  }

  const loading = 'Carregando... Aguarde.';
  const nothingFound = 'Nada foi encontrado...';
  const failed = 'Opa, algo deu errado…';
  final statusLine = find.byKey(const ValueKey('search_status'));
  Finder status(String text) =>
      find.descendant(of: statusLine, matching: find.text(text));

  Finder inSection(String title, Finder finder) => find.descendant(
    of: find.widgetWithText(SearchTitle, title),
    matching: finder,
  );

  testWidgets('Conversas vem primeiro', (tester) async {
    final controller = await pumpChatList(tester, client);
    await showSearch(
      tester,
      controller,
      'ana',
      messageResults: true,
      serverResults: true,
    );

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

  testWidgets('só aparecem os blocos com resultado', (tester) async {
    final controller = await pumpChatList(tester, client);
    await showSearch(tester, controller, 'ana');
    expect(sectionTitles(tester), ['Conversas']);

    await showSearch(tester, controller, 'ana', messageResults: true);
    expect(sectionTitles(tester), ['Conversas', 'Mensagens']);

    await tester.tap(find.text('Mensagens'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(sectionTitles(tester), ['Conversas', 'Mensagens']);
    expect(statusLine, findsNothing);
  });

  testWidgets('com uma letra, mensagens antigas não aparecem', (tester) async {
    final controller = await pumpChatList(tester, client);
    await showSearch(tester, controller, 'a', messageResults: true);

    expect(sectionTitles(tester), ['Conversas']);
  });

  testWidgets('sem texto e sem conversas não há aviso', (tester) async {
    client.rooms.clear();
    final controller = await pumpChatList(tester, client);
    controller.startSearch();
    await tester.pump(const Duration(milliseconds: 500));
    await finishSearch(tester, controller);

    expect(sectionTitles(tester), isEmpty);
    expect(statusLine, findsNothing);
  });

  testWidgets('termo inexistente: carregando e depois um só aviso', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final controller = await pumpChatList(tester, client);
    final gate = Completer<void>();
    api.gates.add(gate.future);

    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.pump();
    expect(status(loading), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 260));
    expect(status(loading), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 240));
    expect(status(loading), findsOneWidget);
    expect(
      tester.getSemantics(statusLine),
      isSemantics(label: loading, isLiveRegion: true),
    );
    final loadingRect = tester.getRect(statusLine);

    await openGate(tester, gate);
    await finishSearch(tester, controller);
    expect(status(nothingFound), findsOneWidget);
    expect(find.textContaining('encontrad'), findsOneWidget);
    expect(sectionTitles(tester), isEmpty);
    expect(tester.getRect(statusLine), loadingRect);
    semantics.dispose();
  });

  testWidgets('com conversa na tela, só o campo mostra o andamento', (
    tester,
  ) async {
    final controller = await pumpChatList(tester, client);
    final fieldSpinner = find.descendant(
      of: find.byType(TextField),
      matching: find.byType(CircularProgressIndicator),
    );
    await tester.enterText(find.byType(TextField), 'ana');
    await tester.pump();

    expect(sectionTitles(tester), ['Conversas']);
    expect(statusLine, findsNothing);
    expect(fieldSpinner, findsOneWidget);

    await tester.pump(const Duration(milliseconds: 500));
    await finishSearch(tester, controller);
    expect(fieldSpinner, findsNothing);
  });

  testWidgets('falha do servidor só vira aviso sem resultado', (tester) async {
    api.api['POST']![publicRoomsPath] = (_) => {
      'errcode': 'M_FORBIDDEN',
      'error': 'negado',
    };
    final controller = await pumpChatList(tester, client);

    await search(tester, controller, 'xyz');
    expect(status(failed), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);

    await search(tester, controller, 'ana');
    expect(sectionTitles(tester), ['Conversas']);
    expect(statusLine, findsNothing);
  });

  testWidgets('apelido inexistente é busca sem resultado', (tester) async {
    const alias = '#nao-existe:example.org';
    api.api['GET']!['/client/v3/directory/room/'
        '${Uri.encodeComponent(alias)}'] = (_) => {
      'errcode': 'M_NOT_FOUND',
      'error': 'não existe',
    };
    final controller = await pumpChatList(tester, client);
    await search(tester, controller, alias);

    expect(status(nothingFound), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('resposta atrasada não substitui a mais nova', (tester) async {
    Map<String, Object?> room(String name) => {
      'chunk': [
        {
          'room_id': '!$name:example.org',
          'name': name,
          'guest_can_join': false,
          'num_joined_members': 1,
          'world_readable': false,
        },
      ],
    };
    api.api['POST']![publicRoomsPath] = (body) =>
        room('$body'.contains('primeira') ? 'Velha' : 'Nova');
    final controller = await pumpChatList(tester, client);
    final gate = Completer<void>();
    api.gates.add(gate.future);

    await tester.enterText(find.byType(TextField), 'primeira');
    await tester.pump(const Duration(milliseconds: 500));
    await search(tester, controller, 'segunda');
    expect(find.text('Nova'), findsOneWidget);

    await openGate(tester, gate);
    expect(find.text('Nova'), findsOneWidget);
    expect(find.text('Velha'), findsNothing);
  });

  testWidgets('fechar a busca cancela a consulta agendada', (tester) async {
    final controller = await pumpChatList(tester, client);
    await tester.enterText(find.byType(TextField), 'ana');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.enterText(find.byType(TextField), '');
    await tester.pump(const Duration(seconds: 1));

    expect(FakeMatrixApi.calledEndpoints[publicRoomsPath], isNull);
    expect(controller.isSearching, isFalse);
  });

  testWidgets('sair da tela durante a consulta não causa erro', (tester) async {
    await pumpChatList(tester, client);
    final gate = Completer<void>();
    api.gates.add(gate.future);
    await tester.enterText(find.byType(TextField), 'ana');
    await tester.pump(const Duration(milliseconds: 500));

    await tester.pumpWidget(const SizedBox());
    await openGate(tester, gate);

    expect(tester.takeException(), isNull);
  });
}
