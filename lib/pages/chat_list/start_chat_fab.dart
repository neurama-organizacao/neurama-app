// SPDX-FileCopyrightText: 2019-Present Christian Kußowski
// SPDX-FileCopyrightText: 2019-Present Contributors to FluffyChat
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/config/neurama_palette.dart';
import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/widgets/layouts/empty_page.dart';
import 'package:fluffychat/widgets/neu_bot.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class StartChatFab extends StatelessWidget {
  final bool extended;
  final bool openNeuMenu;

  const StartChatFab({
    this.extended = false,
    this.openNeuMenu = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    if (openNeuMenu) {
      return FloatingActionButton.extended(
        heroTag: 'start_chat_fab',
        elevation: 6,
        backgroundColor: isDark
            ? NeuramaPalette.jacarandaCard
            : NeuramaPalette.pureWhite,
        foregroundColor: isDark
            ? NeuramaPalette.paperWhite
            : NeuramaPalette.jacaranda,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: NeuramaPalette.violet.withValues(
              alpha: isDark ? 0.85 : 0.45,
            ),
            width: 1.5,
          ),
        ),
        onPressed: () => EmptyPage.showMobileMenu(context),
        extendedIconLabelSpacing: extended ? 10 : 0,
        extendedPadding: extended
            ? const EdgeInsets.symmetric(horizontal: 16)
            : const EdgeInsets.symmetric(horizontal: 14),
        label: AnimatedSize(
          alignment: Alignment.centerLeft,
          duration: FluffyThemes.animationDuration,
          curve: Curves.easeOutCubic,
          child: extended
              ? const Text(
                  'Menu',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                )
              : const SizedBox.shrink(),
        ),
        icon: const NeuBot(state: NeuBotState.neutro, size: 30),
      );
    }

    return FloatingActionButton.extended(
      heroTag: 'start_chat_fab',
      backgroundColor: theme.colorScheme.primary,
      foregroundColor: theme.colorScheme.onPrimary,
      onPressed: () => context.go('/rooms/newprivatechat'),
      extendedIconLabelSpacing: extended ? 10 : 0,
      extendedPadding: extended
          ? null
          : const EdgeInsets.symmetric(horizontal: 16),
      label: AnimatedSize(
        alignment: Alignment.centerLeft,
        duration: FluffyThemes.animationDuration,
        curve: Curves.easeOutCubic,
        child: extended
            ? Text(L10n.of(context).newChat)
            : const SizedBox.shrink(),
      ),
      icon: const Icon(Icons.edit_square),
    );
  }
}
