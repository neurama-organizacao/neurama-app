// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:js_interop';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:fluffychat/config/neurama_palette.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/chat/chat_attachment_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

@JS('captureAttachment')
external JSPromise<JSAny?> _captureAttachment(
  JSString name,
  JSNumber width,
  JSNumber height,
);

void registerAttachmentMenuTests(IntegrationTestWidgetsFlutterBinding binding) {
  Future<void> openMenu(
    WidgetTester tester,
    ValueChanged<String> onSelected, {
    double width = 390,
    double textScale = 1,
    bool dark = false,
  }) async {
    await _captureAttachment('viewport'.toJS, width.toJS, 844.toJS).toDart;
    await binding.setSurfaceSize(Size(width, 844));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        localizationsDelegates: [
          ...L10n.localizationsDelegates,
          ...GlobalMaterialLocalizations.delegates,
          ...GlobalCupertinoLocalizations.delegates,
        ],
        supportedLocales: L10n.supportedLocales,
        theme: ThemeData(
          colorScheme: dark
              ? NeuramaPalette.darkColorScheme()
              : NeuramaPalette.lightColorScheme(),
          fontFamily: NeuramaPalette.bodyFont,
          platform: width < 600 ? TargetPlatform.iOS : TargetPlatform.windows,
        ),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) {
              final l10n = L10n.of(context);
              return Align(
                alignment: Alignment.bottomLeft,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: ChatAttachmentButton<String>(
                    onSelected: onSelected,
                    actions: [
                      if (width < 600)
                        ChatAttachmentAction(
                          value: 'camera',
                          icon: Icons.camera_alt_outlined,
                          label: l10n.attachmentCamera,
                        ),
                      ChatAttachmentAction(
                        value: 'gallery',
                        icon: Icons.photo_library_outlined,
                        label: l10n.gallery,
                      ),
                      ChatAttachmentAction(
                        value: 'file',
                        icon: Icons.attach_file_rounded,
                        label: l10n.attachmentFile,
                      ),
                      if (width < 600)
                        ChatAttachmentAction(
                          value: 'video',
                          icon: Icons.videocam_outlined,
                          label: l10n.attachmentVideo,
                        ),
                      if (width < 600)
                        ChatAttachmentAction(
                          value: 'location',
                          icon: Icons.location_on_outlined,
                          label: l10n.attachmentLocation,
                        ),
                      ChatAttachmentAction(
                        value: 'poll',
                        icon: Icons.poll_outlined,
                        label: l10n.attachmentPoll,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Adicionar à conversa'));
    await tester.pumpAndSettle();
  }

  testWidgets('mobile attachment sheet shows six actions and selects once', (
    tester,
  ) async {
    final selected = <String>[];
    await openMenu(tester, selected.add);
    expect(find.byType(BottomSheet), findsOneWidget);
    for (final label in [
      'Câmera',
      'Galeria',
      'Arquivo',
      'Vídeo',
      'Localização',
      'Enquete',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    await _captureAttachment('menu-mobile'.toJS, 390.toJS, 844.toJS).toDart;
    await tester.tap(find.text('Galeria'));
    await tester.pumpAndSettle();
    expect(selected, ['gallery']);
    expect(find.byType(BottomSheet), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'mobile attachment sheet dismisses with a drag without selecting',
    (tester) async {
      final selected = <String>[];
      await openMenu(tester, selected.add);
      await tester.drag(find.byType(BottomSheet), const Offset(0, 500));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(selected, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'desktop attachment panel stays next to the add button and dismisses',
    (tester) async {
      final selected = <String>[];
      await openMenu(tester, selected.add, width: 1100);
      expect(find.byType(BottomSheet), findsNothing);
      final panel = tester.getRect(
        find.byKey(const ValueKey('chat-attachment-panel')),
      );
      expect(panel.width, lessThanOrEqualTo(348));
      expect(panel.left, lessThan(80));
      expect(panel.bottom, lessThan(800));
      await _captureAttachment('menu-desktop'.toJS, 1100.toJS, 844.toJS).toDart;
      await tester.tapAt(const Offset(700, 100));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('chat-attachment-panel')), findsNothing);
      expect(selected, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('dark attachment sheet supports large text on a narrow screen', (
    tester,
  ) async {
    await openMenu(tester, (_) {}, width: 320, textScale: 2, dark: true);
    expect(find.text('Localização'), findsOneWidget);
    final label = tester.renderObject<RenderBox>(find.text('Localização'));
    expect(
      label.getMinIntrinsicHeight(label.size.width),
      lessThanOrEqualTo(label.size.height + 0.1),
    );
    expect(tester.takeException(), isNull);
    await _captureAttachment(
      'menu-dark-large-text'.toJS,
      320.toJS,
      844.toJS,
    ).toDart;
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
  });
}
