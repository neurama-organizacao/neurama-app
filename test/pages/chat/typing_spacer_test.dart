// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:math' as math;

import 'package:fluffychat/pages/chat/typing_indicators.dart';
import 'package:fluffychat/pages/chat/typing_spacer.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';

import '../../utils/test_client.dart';
import '../../utils/typing.dart';

const frame = Duration(milliseconds: 16);
const animationFrames = 20;

void main() {
  late Client client;
  late Room room;
  late ScrollController scroll;
  var itemBuilds = 0;
  late List<double> settledOffsets;

  setUpAll(() async {
    client = await prepareTestClient();
  });

  void type(bool typing) => setTyping(room, [if (typing) '@a:example.org']);

  // Tela de 800x600 com 80 px de barra: a última mensagem termina em 520.
  Future<void> pumpChat(
    WidgetTester tester, {
    int count = 200,
    double offset = 0,
    bool typing = false,
  }) async {
    room = Room(id: '!a:example.org', client: client);
    if (typing) type(true);
    scroll = ScrollController();
    addTearDown(scroll.dispose);
    settledOffsets = [];
    await tester.pumpWidget(
      Directionality(
        key: UniqueKey(),
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(size: Size(800, 600)),
          child: TypingScope(
            room: room,
            ownUserId: '@eu:example.org',
            child: CustomScrollView(
              reverse: true,
              controller: scroll,
              slivers: [
                TypingSpacer(
                  onSettled: () => settledOffsets.add(scroll.offset),
                ),
                SliverPadding(
                  padding: const EdgeInsets.only(bottom: 80, top: 8),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate((_, i) {
                      itemBuilds++;
                      return SizedBox(
                        key: ValueKey(i),
                        height: 40.0 + (i * 37) % 90,
                      );
                    }, childCount: count),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    scroll.jumpTo(offset);
    await tester.pump();
    itemBuilds = 0;
  }

  double bottomOf(WidgetTester tester, int item) =>
      tester.getRect(find.byKey(ValueKey(item))).bottom;

  int itemOnScreen(WidgetTester tester) => tester
      .widgetList<SizedBox>(find.byType(SizedBox))
      .map((box) => (box.key! as ValueKey<int>).value)
      .firstWhere(
        (i) => tester.getRect(find.byKey(ValueKey(i))).center.dy < 300,
      );

  double spacerExtent(WidgetTester tester) => tester
      .renderObject<RenderSliver>(
        find.byType(TypingSpacer, skipOffstage: false),
      )
      .geometry!
      .scrollExtent;

  Future<double> maxShift(WidgetTester tester, int item) async {
    final start = bottomOf(tester, item);
    var shift = 0.0;
    for (var i = 0; i < animationFrames; i++) {
      await tester.pump(frame);
      shift = math.max(shift, (bottomOf(tester, item) - start).abs());
    }
    return shift;
  }

  Future<void> expectStill(WidgetTester tester, int item) async {
    final offset = scroll.offset;
    for (final typing in [true, false]) {
      type(typing);
      expect(await maxShift(tester, item), lessThan(.01));
      expect(spacerExtent(tester), typing ? 38 : 0);
    }
    expect(scroll.offset, closeTo(offset, .01));
  }

  for (final reduced in [false, true]) {
    final suffix = reduced ? ', com animações desligadas' : '';

    void setUpAnimations(WidgetTester tester) {
      if (!reduced) return;
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
    }

    testWidgets('no fim: a última mensagem sobe com o balão e volta$suffix', (
      tester,
    ) async {
      setUpAnimations(tester);
      await pumpChat(tester);
      expect(bottomOf(tester, 0), 520);

      type(true);
      final frames = await tester.pumpAndSettle(frame);
      expect(frames, reduced ? lessThan(5) : greaterThan(10));
      expect(bottomOf(tester, 0), 482);
      expect(scroll.offset, 0);
      expect(itemBuilds, 0, reason: 'a animação não reconstrói as mensagens');

      type(false);
      await tester.pumpAndSettle();
      expect(bottomOf(tester, 0), 520);
      expect(scroll.offset, 0);
    });

    for (final offset in [24.5, 25.0, 50.0, 100.0, 500.0, 5000.0]) {
      testWidgets('rolado em $offset: o texto não se mexe$suffix', (
        tester,
      ) async {
        setUpAnimations(tester);
        await pumpChat(tester, offset: offset);
        await expectStill(tester, itemOnScreen(tester));
      });
    }
  }

  testWidgets('no limite de 24 px ainda conta como fim', (tester) async {
    await pumpChat(tester, offset: chatEndThreshold);
    final bottom = bottomOf(tester, 0);

    type(true);
    await tester.pumpAndSettle();
    expect(bottomOf(tester, 0), bottom - 38);
    expect(scroll.offset, 24);
  });

  testWidgets('conversa que cabe na tela: sobe e volta', (tester) async {
    await pumpChat(tester, count: 2);
    expect(scroll.position.maxScrollExtent, 0);

    for (final (typing, bottom) in [(true, 482), (false, 520)]) {
      type(typing);
      await tester.pumpAndSettle();
      expect(bottomOf(tester, 0), bottom);
      expect(scroll.offset, 0);
    }
  });

  testWidgets('no topo do histórico: o texto não se mexe', (tester) async {
    await pumpChat(tester, count: 12);
    scroll.jumpTo(scroll.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(scroll.offset, scroll.position.maxScrollExtent);

    await expectStill(tester, 11);
    expect(scroll.offset, closeTo(scroll.position.maxScrollExtent, .01));
  });

  testWidgets('voltar ao fim enquanto o balão abre ou fecha', (tester) async {
    await pumpChat(tester, offset: 500);
    for (final (typing, bottom) in [(true, 482), (false, 520)]) {
      scroll.jumpTo(500);
      scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
      );
      await tester.pump(frame);
      type(typing);
      await tester.pumpAndSettle();
      expect(scroll.offset, 0);
      expect(bottomOf(tester, 0), bottom);
    }
  });

  for (final fling in [false, true]) {
    testWidgets(
      '${fling ? 'arremesso' : 'arraste'}: igual a uma rolagem sem digitação',
      (tester) async {
        Future<List<double>> run({required bool withTyping}) async {
          await pumpChat(tester, offset: 1500);
          final item = itemOnScreen(tester);
          final bottoms = <double>[];
          final gesture = await tester.startGesture(const Offset(400, 200));
          for (var i = 0; i < 6; i++) {
            await gesture.moveBy(const Offset(0, 12), timeStamp: frame * i);
            await tester.pump(frame);
          }
          if (fling) await gesture.up(timeStamp: frame * 6);
          for (var i = 0; i < 2 * animationFrames; i++) {
            if (withTyping && i % animationFrames == 0) type(i == 0);
            if (!fling) {
              await gesture.moveBy(
                const Offset(0, 3),
                timeStamp: frame * (7 + i),
              );
            }
            await tester.pump(frame);
            bottoms.add(bottomOf(tester, item));
          }
          if (!fling) await gesture.up();
          await tester.pumpAndSettle();
          return bottoms;
        }

        final control = await run(withTyping: false);
        final typing = await run(withTyping: true);
        expect(control.last - control.first, greaterThan(50));
        for (final (i, bottom) in control.indexed) {
          expect(typing[i], closeTo(bottom, .01), reason: 'quadro $i');
        }
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.iOS,
      }),
    );
  }

  testWidgets('cruzar os 24 px com o dedo na abertura não dá salto', (
    tester,
  ) async {
    await pumpChat(tester);
    final gesture = await tester.startGesture(const Offset(400, 200));
    await gesture.moveBy(const Offset(0, 20));
    await tester.pump(frame);
    final startOffset = scroll.offset;
    expect(startOffset, lessThan(chatEndThreshold));

    type(true);
    await tester.pump();
    for (var i = 0; i < animationFrames; i++) {
      final bottom = bottomOf(tester, 0);
      final extent = spacerExtent(tester);
      await gesture.moveBy(const Offset(0, 3));
      await tester.pump(frame);
      final step = spacerExtent(tester) - extent;
      expect(
        bottomOf(tester, 0) - bottom,
        inInclusiveRange(3 - step - .01, 3.01),
        reason: 'quadro $i',
      );
    }
    expect(scroll.offset, greaterThan(startOffset + 3 * animationFrames));
    await gesture.up();
  });

  testWidgets('conversa aberta com alguém já digitando', (tester) async {
    await pumpChat(tester, typing: true);
    expect(tester.hasRunningAnimations, isFalse);
    expect(bottomOf(tester, 0), 482);
    expect(scroll.offset, 0);
  });

  group('onSettled', () {
    Future<void> pumpOpenAt50(WidgetTester tester) async {
      await pumpChat(tester, typing: true);
      scroll.jumpTo(50);
      await tester.pump();
      expect(settledOffsets, isEmpty);
    }

    testWidgets('avisa uma vez, já com o offset final', (tester) async {
      await pumpOpenAt50(tester);
      type(false);
      await tester.pumpAndSettle();
      expect(settledOffsets, [closeTo(12, 1e-6)]);
    });

    testWidgets('animação interrompida só avisa no fim da última', (
      tester,
    ) async {
      await pumpOpenAt50(tester);
      for (final typing in [false, true, false]) {
        type(typing);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(settledOffsets, isEmpty);
      }
      await tester.pumpAndSettle();
      expect(settledOffsets, [closeTo(12, 1e-6)]);
    });

    testWidgets('lista desmontada no meio não avisa', (tester) async {
      await pumpOpenAt50(tester);
      type(false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect(settledOffsets, isEmpty);
    });
  });
}
