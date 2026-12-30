// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/chat_list/chat_list.dart';
import 'package:fluffychat/pages/chat_list/chat_list_body.dart';
import 'package:fluffychat/pages/chat_list/search_title.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../utils/test_client.dart';

class TestChatListController extends ChatListController {
  void update(VoidCallback change) => setState(change);

  @override
  Widget build(BuildContext context) => Scaffold(body: ChatListViewBody(this));
}

class _TestChatList extends ChatList {
  const _TestChatList() : super(activeChat: null);

  @override
  ChatListController createState() => TestChatListController();
}

class _FakeMatrixState extends MatrixState {
  _FakeMatrixState(this.client, this.store);

  @override
  final Client client;

  @override
  final SharedPreferences store;

  @override
  Map<String?, List<Client?>> get accountBundles => {};
}

Future<Client> prepareChatListClient({FakeMatrixApi? api}) async {
  SharedPreferences.setMockInitialValues({});
  await AppSettings.init();
  final client = await prepareTestClient(loggedIn: true, api: api);
  if (client.prevBatch == null) await client.onSync.stream.first;
  client.backgroundSync = false;
  // Sem isto a tela agenda o aviso de aparelho não verificado.
  client.userDeviceKeys.clear();
  // Deixa em cache o perfil que o cabeçalho busca.
  await client.fetchOwnProfile();
  return client;
}

Room testRoom(Client client, String name, {int notificationCount = 0}) {
  final room = Room(
    id: '!${name.toLowerCase().replaceAll(' ', '_')}:example.org',
    client: client,
    notificationCount: notificationCount,
  );
  return room..setState(
    StrippedStateEvent(
      type: EventTypes.RoomName,
      senderId: '@alice:example.org',
      stateKey: '',
      content: {'name': name},
    ),
  );
}

Future<TestChatListController> pumpChatList(
  WidgetTester tester,
  Client client, {
  EdgeInsets safeArea = EdgeInsets.zero,
}) async {
  const locale = Locale('pt', 'BR');
  await tester.runAsync(() => L10n.delegate.load(locale));
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => MediaQuery(
          data: MediaQuery.of(context).copyWith(padding: safeArea),
          child: const _TestChatList(),
        ),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    Provider<MatrixState>.value(
      value: _FakeMatrixState(client, AppSettings.store),
      child: Builder(
        builder: (context) => MaterialApp.router(
          theme: FluffyThemes.buildTheme(context, Brightness.light),
          locale: locale,
          localizationsDelegates: [
            ...L10n.localizationsDelegates,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: L10n.supportedLocales,
          routerConfig: router,
        ),
      ),
    ),
  );
  await tester.pump(const Duration(seconds: 1));
  return tester.state<TestChatListController>(find.byType(_TestChatList));
}

/// Títulos dos blocos, de cima para baixo.
List<String> sectionTitles(WidgetTester tester) => tester
    .widgetList<SearchTitle>(find.byType(SearchTitle))
    .map((title) => title.title)
    .toList();
