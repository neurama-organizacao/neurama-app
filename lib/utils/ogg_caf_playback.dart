// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
// SPDX-License-Identifier: AGPL-3.0-or-later

// O iOS não toca Ogg/Opus. Mensagens de voz nesse formato (as do Element,
// por exemplo) são convertidas para CAF antes de tocar. Aqui ficam as regras
// desse caminho que não dependem de plugin, para poderem ser testadas.

abstract class OggCafPlayback {
  /// Sufixo do CAF em cache. Muda junto com a versão do ogg_caf_converter:
  /// os CAFs gerados pela 0.1.4 declaram a duração errada e tocam mudos, então
  /// não podem ser reaproveitados.
  static const String cacheSuffix = '.occ-0.4.caf';

  /// Sufixo usado até a 0.1.4. O arquivo antigo é apagado quando encontrado.
  static const String legacyCacheSuffix = '.caf';

  /// Diferença absoluta aceita entre a duração do player e a do evento.
  static const Duration durationTolerance = Duration(seconds: 1);

  /// Razão máxima aceita entre a duração do player e a do evento (e o
  /// inverso dela). O CAF ruim da 0.1.4 declara 3x ou 4x a duração real.
  static const double durationMaxRatio = 1.5;

  /// Se o arquivo precisa virar CAF antes de tocar. Compara por prefixo para
  /// aceitar também `audio/ogg; codecs=opus`.
  static bool needsConversion({
    required bool isIOS,
    required String mimeType,
  }) => isIOS && mimeType.trim().toLowerCase().startsWith('audio/ogg');

  static String cachePath(String oggPath) => '$oggPath$cacheSuffix';

  static String legacyCachePath(String oggPath) => '$oggPath$legacyCacheSuffix';

  /// Se a duração que o player leu do CAF é coerente com a do evento
  /// (`info.duration`, em ms).
  ///
  /// Duração `null` é desconhecida e é aceita: o defeito da 0.1.4 aparece
  /// como duração errada, não como ausência dela, e recusar `null` arriscaria
  /// bloquear áudio bom. Duração zero ou negativa é recusada. Sem duração no
  /// evento, qualquer duração positiva é aceita.
  static bool isPlausibleDuration(Duration? loaded, {int? expectedMs}) {
    if (loaded == null) return true;
    if (loaded <= Duration.zero) return false;
    if (expectedMs == null || expectedMs <= 0) return true;
    final expected = Duration(milliseconds: expectedMs);
    if ((loaded - expected).abs() <= durationTolerance) return true;
    final ratio = loaded.inMilliseconds / expectedMs;
    return ratio >= 1 / durationMaxRatio && ratio <= durationMaxRatio;
  }
}
