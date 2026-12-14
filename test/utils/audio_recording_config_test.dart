// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/utils/audio_recording_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:record/record.dart';

void main() {
  group('AudioRecordingConfigHelper.primaryEncoder', () {
    test('usa aacLc no macOS e iOS mesmo quando opus é reportado', () {
      expect(
        AudioRecordingConfigHelper.primaryEncoder(
          isApplePlatform: true,
          supportsOpus: true,
        ),
        AudioEncoder.aacLc,
      );
      expect(
        AudioRecordingConfigHelper.primaryEncoder(
          isApplePlatform: true,
          supportsOpus: false,
        ),
        AudioEncoder.aacLc,
      );
    });

    test(
      'usa opus fora da Apple quando suportado e cai para aacLc caso não',
      () {
        expect(
          AudioRecordingConfigHelper.primaryEncoder(
            isApplePlatform: false,
            supportsOpus: true,
          ),
          AudioEncoder.opus,
        );
        expect(
          AudioRecordingConfigHelper.primaryEncoder(
            isApplePlatform: false,
            supportsOpus: false,
          ),
          AudioEncoder.aacLc,
        );
      },
    );
  });

  group('AudioRecordingConfigHelper.candidateConfigs', () {
    test('inclui fallbacks em 48 kHz e config padrão sem duplicar', () {
      final configs = AudioRecordingConfigHelper.candidateConfigs(
        primaryEncoder: AudioEncoder.aacLc,
        bitRate: 64000,
        sampleRate: 44100,
        numChannels: 1,
        autoGain: true,
        echoCancel: false,
        noiseSuppress: true,
      );

      expect(configs.length, 4);
      expect(configs.first.encoder, AudioEncoder.aacLc);
      expect(configs.first.sampleRate, 44100);
      expect(configs[1].sampleRate, 48000);
      expect(configs[1].numChannels, 1);
      expect(configs[2].sampleRate, 48000);
      expect(configs[2].numChannels, 2);
      expect(configs.last.encoder, AudioEncoder.aacLc);
      expect(configs.last.bitRate, 128000);
    });

    test('deduplica quando o codec primário já coincide com o padrão', () {
      final configs = AudioRecordingConfigHelper.candidateConfigs(
        primaryEncoder: AudioEncoder.aacLc,
        bitRate: 128000,
        sampleRate: 44100,
        numChannels: 2,
        autoGain: false,
        echoCancel: false,
        noiseSuppress: false,
      );

      expect(configs.length, 3);
    });
  });
}
