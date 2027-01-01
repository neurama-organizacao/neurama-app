// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

// O serviço em primeiro plano pedia o ícone por um <meta-data> que não existia
// no manifesto, e o Android mostrava um aviso genérico no lugar.
void main() {
  const res = 'android/app/src/main/res';
  const sizes = {
    'mdpi': 24,
    'hdpi': 36,
    'xhdpi': 48,
    'xxhdpi': 72,
    'xxxhdpi': 96,
  };

  final service = File(
    'lib/utils/start_push_foreground_service.dart',
  ).readAsStringSync();
  final manifest = File(
    'android/app/src/main/AndroidManifest.xml',
  ).readAsStringSync();

  /// Nome do drawable que o manifesto dá ao ícone do serviço.
  String serviceIconDrawable() {
    final name = RegExp(
      r"metaDataName:\s*'([^']+)'",
    ).firstMatch(service)?.group(1);
    expect(name, isNotNull, reason: 'metaDataName não encontrado no serviço');

    final tags = RegExp(r'<meta-data\b[^>]*>')
        .allMatches(manifest)
        .map((match) => match.group(0)!)
        .where((tag) => tag.contains('android:name="$name"'))
        .toList();
    expect(tags, hasLength(1), reason: 'um <meta-data> com o nome "$name"');

    // O plugin lê com getInt(), que só funciona com android:resource.
    final drawable = RegExp(
      r'android:resource="@drawable/([^"]+)"',
    ).firstMatch(tags.single)?.group(1);
    expect(
      drawable,
      isNotNull,
      reason: '"$name" deve apontar para um drawable',
    );
    return drawable!;
  }

  test(
    'manifesto declara o ícone do serviço em primeiro plano',
    serviceIconDrawable,
  );

  test('ícone do serviço existe em todas as densidades', () {
    final drawable = serviceIconDrawable();
    for (final MapEntry(key: density, value: size) in sizes.entries) {
      final file = File('$res/drawable-$density/$drawable.png');
      expect(file.existsSync(), isTrue, reason: 'falta ${file.path}');

      // Cabeçalho PNG: largura nos bytes 16-19, altura nos 20-23, big-endian.
      final header = ByteData.sublistView(file.readAsBytesSync(), 16, 24);
      expect(
        (header.getUint32(0), header.getUint32(4)),
        (size, size),
        reason: file.path,
      );
    }
  });

  test('título do serviço é o nome do app configurado', () {
    expect(
      service.contains(
        RegExp(r'notificationTitle:\s*AppSettings\.applicationName\.value'),
      ),
      isTrue,
      reason: 'notificationTitle deve ser AppSettings.applicationName.value',
    );
  });
}
