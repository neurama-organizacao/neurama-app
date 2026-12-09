// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
// SPDX-License-Identifier: AGPL-3.0-or-later

// Regressão do ogg_caf_converter com um Ogg/Opus no formato das mensagens de
// voz do Element: 48 kHz, mono, pacotes hybrid de 20 ms (TOC config 15),
// pre-skip 3840 e taxa de entrada informativa de 44,1 kHz no OpusHead. A
// 0.1.4 gerava para esse arquivo um CAF com 3x a duração real, que no iOS
// tocava mudo.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ogg_caf_converter/ogg_caf_converter.dart';

void main() {
  const fixture = 'test/fixtures/voice_message_element.ogg';
  const fixtureSeconds = 2.0;

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('ogg_caf_converter_test');
  });

  tearDown(() async {
    await tempDir.delete(recursive: true);
  });

  test('converte a voz do Element em CAF com a duração correta', () async {
    final input = '${tempDir.path}/voice.ogg';
    final output = '${tempDir.path}/voice.ogg.caf';
    await File(fixture).copy(input);

    await OggCafConverter().convertOggToCaf(input: input, output: output);

    final bytes = await File(output).readAsBytes();
    final reader = CafReader();
    final audioFormat = reader.readAudioFormat(bytes);
    final packetTable = reader.readPacketTable(bytes, audioFormat: audioFormat);

    expect(audioFormat.sampleRate, 48000);
    expect(audioFormat.framesPerPacket, 960);
    expect(packetTable.header.primingFrames, 3840);
    expect(
      packetTable.header.numberValidFrames / 48000,
      closeTo(fixtureSeconds, 0.1),
    );
  });
}
