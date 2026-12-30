// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/pages/chat_list/chat_list_search.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';

import '../../utils/test_client.dart';
import 'chat_list_test_app.dart';

void main() {
  late Client client;
  late List<Room> rooms;

  setUpAll(() async {
    client = await prepareTestClient();
    rooms = [
      testRoom(client, 'Mariana'),
      testRoom(client, 'Financeiro'),
      testRoom(client, 'Ana'),
    ];
  });

  List<String> search(String query) => [
    for (final room in filterRoomsByName(
      rooms,
      query,
      const MatrixDefaultLocalizations(),
    ))
      room.name,
  ];

  test('ignora maiúsculas e mantém a ordem', () {
    expect(search('ANA'), ['Mariana', 'Ana']);
  });

  test('ignora espaços nas pontas', () {
    expect(search('ana '), ['Mariana', 'Ana']);
  });

  test('sem texto devolve todas', () {
    expect(search(''), ['Mariana', 'Financeiro', 'Ana']);
    expect(search('   '), ['Mariana', 'Financeiro', 'Ana']);
  });

  test('sem resultado devolve lista vazia', () {
    expect(search('xyz'), isEmpty);
  });

  test('sala sem nome é achada pelo nome exibido', () {
    final unnamed = Room(id: '!sem_nome:example.org', client: client);
    expect(
      filterRoomsByName([unnamed], 'empty', const MatrixDefaultLocalizations()),
      [unnamed],
    );
  });

  test('estado da busca', () {
    ChatSearchStatus status({
      String query = 'ana',
      bool results = false,
      bool pending = false,
      bool failed = false,
    }) => chatSearchStatus(
      query: query,
      hasResults: results,
      isPending: pending,
      hasFailed: failed,
    );

    expect(status(), ChatSearchStatus.nothingFound);
    expect(status(failed: true), ChatSearchStatus.failed);
    expect(status(pending: true, failed: true), ChatSearchStatus.loading);
    expect(
      status(results: true, pending: true, failed: true),
      ChatSearchStatus.none,
    );
    expect(status(query: '  ', pending: true), ChatSearchStatus.none);
  });
}
