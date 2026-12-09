// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
// SPDX-License-Identifier: AGPL-3.0-or-later

// Regras do caminho Ogg/Opus -> CAF usado no iOS para tocar mensagens de voz
// gravadas em outros clientes (o Element, por exemplo).

import 'package:fluffychat/utils/ogg_caf_playback.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('needsConversion', () {
    test('converte audio/ogg no iOS', () {
      for (final mimeType in [
        'audio/ogg',
        'audio/ogg; codecs=opus',
        'Audio/OGG',
        ' audio/ogg',
      ]) {
        expect(
          OggCafPlayback.needsConversion(isIOS: true, mimeType: mimeType),
          isTrue,
          reason: mimeType,
        );
      }
    });

    test('não converte outros formatos no iOS', () {
      for (final mimeType in [
        'audio/mp4',
        'audio/aac',
        'audio/mpeg',
        'audio/opus',
        '',
      ]) {
        expect(
          OggCafPlayback.needsConversion(isIOS: true, mimeType: mimeType),
          isFalse,
          reason: mimeType,
        );
      }
    });

    test('não converte fora do iOS', () {
      expect(
        OggCafPlayback.needsConversion(isIOS: false, mimeType: 'audio/ogg'),
        isFalse,
      );
    });
  });

  group('cachePath', () {
    const oggPath = '/tmp/x_Voice message.ogg';

    test('usa o sufixo da versão nova do conversor', () {
      expect(
        OggCafPlayback.cachePath(oggPath),
        '/tmp/x_Voice message.ogg.occ-0.4.caf',
      );
    });

    test('não reaproveita o CAF gerado pela 0.1.4', () {
      expect(OggCafPlayback.legacyCachePath(oggPath), '$oggPath.caf');
      expect(
        OggCafPlayback.cachePath(oggPath),
        isNot(OggCafPlayback.legacyCachePath(oggPath)),
      );
    });
  });

  group('isPlausibleDuration', () {
    bool plausible(int? loadedMs, [int? expectedMs]) =>
        OggCafPlayback.isPlausibleDuration(
          loadedMs == null ? null : Duration(milliseconds: loadedMs),
          expectedMs: expectedMs,
        );

    test('duração desconhecida (null) é aceita', () {
      expect(plausible(null), isTrue);
      expect(plausible(null, 4000), isTrue);
    });

    test('duração zero ou negativa é recusada', () {
      expect(plausible(0), isFalse);
      expect(plausible(0, 4000), isFalse);
      expect(plausible(-1, 4000), isFalse);
    });

    test('aceita duração próxima da do evento', () {
      expect(plausible(4020, 4000), isTrue);
    });

    test('sem duração no evento, aceita qualquer duração positiva', () {
      expect(plausible(4000), isTrue);
      expect(plausible(4000, 0), isTrue);
      expect(plausible(4000, -5), isTrue);
    });

    test('recusa o CAF da 0.1.4, com 3x ou 4x a duração real', () {
      expect(plausible(12060, 4000), isFalse);
      expect(plausible(16000, 4000), isFalse);
    });

    test('aceita diferença de até 1 s em áudio curto', () {
      expect(plausible(1600, 800), isTrue);
    });

    test('aplica a razão máxima de 1,5 nos dois sentidos', () {
      expect(plausible(5800, 4000), isTrue);
      expect(plausible(6500, 4000), isFalse);
      expect(plausible(1500, 4000), isFalse);
    });

    test('aceita diferença pequena em áudio longo', () {
      expect(plausible(60000, 62000), isTrue);
    });
  });
}
