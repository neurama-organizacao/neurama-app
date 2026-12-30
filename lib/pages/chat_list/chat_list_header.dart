// SPDX-FileCopyrightText: 2019-Present Christian Kußowski
// SPDX-FileCopyrightText: 2019-Present Contributors to FluffyChat
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/chat_list/chat_list.dart';
import 'package:fluffychat/pages/chat_list/client_chooser_button.dart';
import 'package:fluffychat/utils/sync_status_localization.dart';
import 'package:fluffychat/widgets/neu_bot.dart';
import 'package:fluffychat/widgets/neurama_brand_mark.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';

import '../../widgets/matrix.dart';

class ChatListHeader extends StatelessWidget implements PreferredSizeWidget {
  final ChatListController controller;
  final bool globalSearch;

  const ChatListHeader({
    super.key,
    required this.controller,
    this.globalSearch = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final client = Matrix.of(context).client;
    final isColumnMode = FluffyThemes.isColumnMode(context);

    return SliverAppBar(
      floating: true,
      toolbarHeight: 54,
      pinned: isColumnMode,
      scrolledUnderElevation: 0,
      shape: isColumnMode
          ? Border(bottom: BorderSide(color: theme.dividerColor, width: 1))
          : null,
      backgroundColor: isColumnMode
          ? theme.colorScheme.surface.withAlpha(240)
          : theme.colorScheme.surface,
      automaticallyImplyLeading: false,
      titleSpacing: 16,
      title: const Align(
        alignment: Alignment.centerLeft,
        child: NeuramaWordmark(width: 108, isMorphTarget: true),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ClientChooserButton(controller),
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(62),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: StreamBuilder(
            stream: client.onSyncStatus.stream,
            builder: (context, snapshot) {
              final status =
                  client.onSyncStatus.value ??
                  const SyncStatusUpdate(SyncStatus.waitingForResponse);
              final hide =
                  client.onSync.value != null &&
                  status.status != SyncStatus.error &&
                  client.prevBatch != null;
              return TextField(
                controller: controller.searchController,
                focusNode: controller.searchFocusNode,
                textInputAction: TextInputAction.search,
                onChanged: (text) =>
                    controller.onSearchEnter(text, globalSearch: globalSearch),
                decoration: InputDecoration(
                  filled: true,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  fillColor: theme.brightness == Brightness.light
                      ? Colors.white
                      : theme.colorScheme.surfaceContainer,
                  border: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: theme.colorScheme.outlineVariant,
                    ),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: theme.colorScheme.outlineVariant,
                    ),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: theme.colorScheme.primary,
                      width: 1.6,
                    ),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  hintText: hide
                      ? L10n.of(context).searchChatsRooms
                      : status.calcLocalizedString(context),
                  hintStyle: TextStyle(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.normal,
                  ),
                  prefixIcon: hide
                      ? controller.isSearchMode
                            ? IconButton(
                                tooltip: L10n.of(context).cancel,
                                icon: const Icon(Icons.close_outlined),
                                onPressed: controller.cancelSearch,
                                color: theme.colorScheme.onPrimaryContainer,
                              )
                            : isColumnMode ||
                                  (controller.spaces.isEmpty &&
                                      !AppSettings.displayNavigationRail.value)
                            ? IconButton(
                                tooltip: L10n.of(context).search,
                                onPressed: controller.startSearch,
                                icon: Icon(
                                  Icons.search_outlined,
                                  color: theme.colorScheme.onPrimaryContainer,
                                ),
                              )
                            : IconButton(
                                tooltip: L10n.of(context).displayNavigationRail,
                                onPressed: controller.openNavrail,
                                icon: Icon(
                                  Icons.menu,
                                  color: theme.colorScheme.onPrimaryContainer,
                                ),
                              )
                      : const Padding(
                          padding: EdgeInsets.all(11),
                          child: NeuBot(state: NeuBotState.pensando, size: 22),
                        ),
                  suffixIcon: controller.isSearchMode && globalSearch
                      ? controller.isSearchPending
                            ? const Padding(
                                padding: EdgeInsets.symmetric(
                                  vertical: 10.0,
                                  horizontal: 12,
                                ),
                                child: SizedBox.square(
                                  dimension: 24,
                                  child: CircularProgressIndicator.adaptive(
                                    strokeWidth: 2,
                                  ),
                                ),
                              )
                            : TextButton.icon(
                                onPressed: controller.setServer,
                                style: TextButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  textStyle: const TextStyle(fontSize: 12),
                                ),
                                icon: const Icon(Icons.edit_outlined, size: 16),
                                label: Text(
                                  controller.searchServer ??
                                      Matrix.of(
                                        context,
                                      ).client.homeserver!.host,
                                  maxLines: 2,
                                ),
                              )
                      : null,
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(116);
}
