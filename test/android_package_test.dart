// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
// SPDX-License-Identifier: AGPL-3.0-or-later

// O app Android passou a ser publicado na Play como com.neuramatech.chat
// (o com.imfxtech.chat ficou preso à ficha antiga). iOS e macOS seguem com
// com.imfxtech.chat, e os esquemas de deep link e SSO não mudam.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const androidPackage = 'com.neuramatech.chat';

void main() {
  test('applicationId e namespace do Android são com.neuramatech.chat', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('namespace = "$androidPackage"'));
    expect(gradle, contains('applicationId = "$androidPackage"'));
  });

  test('classes Kotlin estão no pacote do namespace', () {
    final dir = Directory('android/app/src/main/kotlin/com/neuramatech/chat');
    for (final name in ['MainActivity.kt', 'FcmPushService.kt']) {
      final content = File('${dir.path}/$name').readAsStringSync();
      expect(content, startsWith('package $androidPackage\n'), reason: name);
    }
    expect(
      Directory('android/app/src/main/kotlin/com/imfxtech').existsSync(),
      isFalse,
    );
  });

  test('upload para a Play usa o pacote novo', () {
    final workflow = File(
      '.github/workflows/release-and-build.yml',
    ).readAsStringSync();
    expect(workflow, contains('packageName: $androidPackage'));
  });

  test('esquemas de deep link e SSO continuam iguais aos das outras '
      'plataformas', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(manifest, contains('android:scheme="com.imfxtech.chat"'));
    expect(manifest, contains('android:scheme="com.imfxtech.chat.auth"'));
  });
}
