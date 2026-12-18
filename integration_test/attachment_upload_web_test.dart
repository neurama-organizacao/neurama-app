// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
// SPDX-License-Identifier: AGPL-3.0-or-later
// Local browser integration tests. Transport/storage are deterministic doubles;
// the dialog, lifecycle, image preparation, and Matrix send pipeline are real.
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/chat/send_file_dialog.dart';
import 'package:fluffychat/utils/custom_image_resizer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';

import 'attachment_menu_cases.dart';

@JS('document')
external _DomDocument get _document;

extension type _DomDocument(JSObject _) implements JSObject {
  external _DomElement createElement(String tagName);
  external _DomElement? get body;
}

extension type _DomElement(JSObject _) implements JSObject {
  external set id(String value);
  external set textContent(String? value);
  external _DomStyle get style;
  external void appendChild(_DomElement child);
}

extension type _DomStyle(JSObject _) implements JSObject {
  external set cssText(String value);
}

class MemoryFiles implements DatabaseApi {
  final files = <Uri, Uint8List>{};
  @override
  Future<void> storeFile(Uri uri, Uint8List bytes, int time) async {
    files[uri] = bytes;
  }

  @override
  Future<bool> deleteFile(Uri uri) async => files.remove(uri) != null;
  @override
  Future<void> transaction(Future<void> Function() action) => action();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class AttachmentClient extends Client {
  AttachmentClient(this.files)
    : super(
        'browser-test',
        database: files,
        customImageResizer: customImageResizer,
      );
  final MemoryFiles files;
  bool rejectUpload = false;
  bool rejectMessage = false;
  final uploaded = <Uint8List>[];
  final messages = <Map<String, Object?>>[];
  @override
  String? get userID => '@test:example.invalid';
  @override
  Future<MediaConfig> getConfig({
    Duration cacheLifetime = const Duration(days: 3),
    bool throwOnUpdateFailure = false,
  }) async => MediaConfig(mUploadSize: 10000000);
  @override
  Future<Uri> uploadContent(
    Uint8List file, {
    String? filename,
    String? contentType,
  }) async {
    if (rejectUpload) {
      throw MatrixException.fromJson({
        'errcode': 'M_UNKNOWN',
        'error': 'quota-test',
      });
    }
    uploaded.add(file);
    return Uri.parse('mxc://example.invalid/media-${uploaded.length}');
  }

  @override
  Future<void> handleSync(SyncUpdate sync, {Direction? direction}) async {}
  @override
  Future<String> sendMessage(
    String roomId,
    String eventType,
    String txnId,
    Map<String, Object?> body,
  ) async {
    if (rejectMessage) {
      throw MatrixException.fromJson({
        'errcode': 'M_UNKNOWN',
        'error': 'message-test',
      });
    }
    messages.add(body);
    return '\$sent-${messages.length}';
  }
}

Future<void> openAttachment(WidgetTester tester, Room room, XFile file) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: [
        ...L10n.localizationsDelegates,
        ...GlobalMaterialLocalizations.delegates,
        ...GlobalCupertinoLocalizations.delegates,
      ],
      supportedLocales: L10n.supportedLocales,
      theme: ThemeData(platform: TargetPlatform.iOS),
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: ElevatedButton(
              onPressed: () => showAdaptiveDialog<void>(
                context: context,
                builder: (_) => SendFileDialog(
                  room: room,
                  files: [file],
                  outerContext: context,
                  threadRootEventId: r'$thread',
                  threadLastEventId: r'$last',
                ),
              ),
              child: const Text('Open attachment'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Open attachment'));
  await tester.pumpAndSettle();
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.allTestsPassed.future.then((passed) {
    final result = _document.createElement('div')
      ..id = 'attachment-test-results'
      ..textContent = jsonEncode({
        'passed': passed,
        'results': binding.results.map(
          (name, value) => MapEntry(name, value.toString()),
        ),
      });
    result.style.cssText =
        'position:fixed;top:0;left:0;right:0;z-index:99999;background:white;color:black;padding:12px;font:14px monospace;';
    _document.body?.appendChild(result);
  });
  Logs().level = Level.error;
  registerAttachmentMenuTests(binding);
  late AttachmentClient client;
  late Room room;
  setUp(() {
    client = AttachmentClient(MemoryFiles());
    room = Room(
      id: '!local:example.invalid',
      client: client,
      membership: Membership.join,
    );
  });

  testWidgets(
    'PDF sends with caption after preview is disposed and preserves thread',
    (tester) async {
      await openAttachment(
        tester,
        room,
        XFile.fromData(
          Uint8List.fromList(utf8.encode('%PDF-local-test')),
          name: 'test.pdf',
          mimeType: 'application/pdf',
        ),
      );
      await tester.enterText(find.byType(EditableText), 'local caption');
      await tester.tap(find.text('Send'));
      await tester.pumpAndSettle();
      expect(client.messages, hasLength(1));
      expect(client.messages.single['body'], 'local caption');
      expect(
        (client.messages.single['m.relates_to'] as Map)['event_id'],
        r'$thread',
      );
      expect(find.byType(SendFileDialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('upload rejection is visible after preview closes', (
    tester,
  ) async {
    client.rejectUpload = true;
    await openAttachment(
      tester,
      room,
      XFile.fromData(
        Uint8List.fromList([1, 2, 3]),
        name: 'test.pdf',
        mimeType: 'application/pdf',
      ),
    );
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(find.textContaining('quota-test'), findsOneWidget);
    expect(find.text('Could not be sent'), findsOneWidget);
    expect(client.messages, isEmpty);
    expect(client.files.files, isNotEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('null result is reported after preview closes', (tester) async {
    client.rejectMessage = true;
    await openAttachment(
      tester,
      room,
      XFile.fromData(
        Uint8List.fromList([1, 2, 3]),
        name: 'test.pdf',
        mimeType: 'application/pdf',
      ),
    );
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(find.text('Could not be sent'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('PNG preview and image upload complete through the real dialog', (
    tester,
  ) async {
    final png = image.encodePng(image.Image(width: 8, height: 8));
    await openAttachment(
      tester,
      room,
      XFile.fromData(png, name: 'test.png', mimeType: 'image/png'),
    );
    expect(find.byType(Image), findsWidgets);
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    final waiting = Stopwatch()..start();
    while (client.messages.isEmpty &&
        waiting.elapsed < const Duration(seconds: 20)) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(client.uploaded, isNotEmpty);
    expect(client.messages.single['msgtype'], 'm.image');
    expect(client.files.files, isEmpty);
    expect(find.text('Could not be sent'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
