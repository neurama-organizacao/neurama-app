// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/widgets/neu_bot.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app({required bool disableAnimations}) => MediaQuery(
  data: MediaQueryData(disableAnimations: disableAnimations),
  child: const Directionality(
    textDirection: TextDirection.ltr,
    child: Center(child: NeuBot()),
  ),
);

void main() {
  testWidgets(
    'sem animações o NeuBot não agenda frames (pumpAndSettle termina)',
    (tester) async {
      await tester.pumpWidget(_app(disableAnimations: true));
      await tester.pumpAndSettle();
      expect(tester.binding.hasScheduledFrame, isFalse);
    },
  );

  testWidgets('com animações o NeuBot fica em loop', (tester) async {
    await tester.pumpWidget(_app(disableAnimations: false));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('desligar as animações depois para o loop', (tester) async {
    await tester.pumpWidget(_app(disableAnimations: false));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(_app(disableAnimations: true));
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
