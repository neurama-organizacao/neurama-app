// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/pages/bootstrap/view_model/bootstrap_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('nome do arquivo da chave: marca Neurama e data aceita no Windows', () {
    expect(
      recoveryKeyFileName(DateTime(2027, 1, 2, 8, 5, 9, 123, 456)),
      'Neurama-Recovery-Key-2027-01-02_08-05-09.txt',
    );
  });
}
