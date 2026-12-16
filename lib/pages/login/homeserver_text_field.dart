// SPDX-FileCopyrightText: 2019-Present Christian Kußowski
// SPDX-FileCopyrightText: 2019-Present Contributors to FluffyChat
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

class HomeserverTextField extends StatelessWidget {
  final TextEditingController controller;
  final bool readOnly;
  final String? errorText;

  const HomeserverTextField({
    required this.controller,
    required this.readOnly,
    this.errorText,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: const Key('login_homeserver_field'),
      readOnly: readOnly,
      controller: controller,
      autocorrect: false,
      enableSuggestions: false,
      keyboardType: TextInputType.url,
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.dns_outlined),
        labelText: L10n.of(context).homeserverLabel,
        errorText: errorText,
      ),
    );
  }
}
