// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:record/record.dart';

/// Escolhe o codec principal de gravação de voz e monta fallbacks compatíveis
/// com CoreAudio no macOS/iOS (onde Opus em 44,1 kHz dispara
/// `Format conversion isn't possible` e grava `.caf` em vez de `.ogg`).
abstract final class AudioRecordingConfigHelper {
  static AudioEncoder primaryEncoder({
    required bool isApplePlatform,
    required bool supportsOpus,
  }) =>
      !isApplePlatform && supportsOpus ? AudioEncoder.opus : AudioEncoder.aacLc;

  static List<RecordConfig> candidateConfigs({
    required AudioEncoder primaryEncoder,
    required int bitRate,
    required int sampleRate,
    required int numChannels,
    required bool autoGain,
    required bool echoCancel,
    required bool noiseSuppress,
  }) {
    final candidates = <RecordConfig>[
      RecordConfig(
        bitRate: bitRate,
        sampleRate: sampleRate,
        numChannels: numChannels,
        autoGain: autoGain,
        echoCancel: echoCancel,
        noiseSuppress: noiseSuppress,
        encoder: primaryEncoder,
      ),
      RecordConfig(
        bitRate: bitRate,
        sampleRate: 48000,
        numChannels: 1,
        autoGain: autoGain,
        echoCancel: echoCancel,
        noiseSuppress: noiseSuppress,
        encoder: AudioEncoder.aacLc,
      ),
      RecordConfig(
        bitRate: 128000,
        sampleRate: 48000,
        numChannels: 2,
        autoGain: autoGain,
        echoCancel: echoCancel,
        noiseSuppress: noiseSuppress,
        encoder: AudioEncoder.aacLc,
      ),
      const RecordConfig(encoder: AudioEncoder.aacLc),
    ];

    final unique = <RecordConfig>[];
    final seen = <String>{};
    for (final config in candidates) {
      final key =
          '${config.encoder.name}|${config.bitRate}|${config.sampleRate}|'
          '${config.numChannels}|${config.autoGain}|${config.echoCancel}|'
          '${config.noiseSuppress}';
      if (seen.add(key)) {
        unique.add(config);
      }
    }
    return unique;
  }
}
