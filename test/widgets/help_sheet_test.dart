// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/chat/sticker_picker_dialog.dart';
import 'package:fluffychat/utils/adaptive_bottom_sheet.dart';
import 'package:fluffychat/widgets/help_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';

import '../utils/test_client.dart';

void main() {
  late Client client;

  setUpAll(() async {
    client = await prepareTestClient();
  });

  // Celular pequeno (folha) e tela larga (diálogo).
  for (final size in const [Size(320, 480), Size(1280, 800)]) {
    testWidgets('Explorar abre a ajuda sobre o seletor das reações: $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const locale = Locale('pt', 'BR');
      final l10n = (await tester.runAsync(() => L10n.delegate.load(locale)))!;

      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: [
            ...L10n.localizationsDelegates,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: L10n.supportedLocales,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showAdaptiveBottomSheet(
                context: context,
                builder: (_) => StickerPickerDialog(
                  room: Room(id: '!a:example.org', client: client),
                  onSelected: (_) {},
                ),
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.discover));
      await tester.pumpAndSettle();

      expect(find.text(l10n.help), findsOneWidget);
      expect(
        find.textContaining(
          '"Configurações > Conversar > Emojis e stickers customizados"',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      expect(find.byType(HelpSheet), findsNothing);
      expect(find.text(l10n.discover), findsOneWidget);
    });
  }
}
