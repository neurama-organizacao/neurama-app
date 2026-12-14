// SPDX-FileCopyrightText: 2019-Present Christian Kußowski
// SPDX-FileCopyrightText: 2019-Present Contributors to FluffyChat
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/chat_list/chat_list.dart';
import 'package:fluffychat/pages/chat_list/chat_list_item.dart';
import 'package:fluffychat/pages/chat_list/dummy_chat_list_item.dart';
import 'package:fluffychat/pages/chat_list/search_title.dart';
import 'package:fluffychat/pages/chat_list/space_view.dart';
import 'package:fluffychat/utils/date_time_extension.dart';
import 'package:fluffychat/utils/matrix_sdk_extensions/matrix_locals.dart';
import 'package:fluffychat/utils/semantic_message_search.dart';
import 'package:fluffychat/utils/stream_extension.dart';
import 'package:fluffychat/widgets/adaptive_dialogs/public_room_dialog.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/neu_bot.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';

import '../../config/themes.dart';
import '../../widgets/adaptive_dialogs/user_dialog.dart';
import '../../widgets/matrix.dart';
import 'chat_list_header.dart';

class ChatListViewBody extends StatelessWidget {
  final ChatListController controller;

  const ChatListViewBody(this.controller, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final client = Matrix.of(context).client;
    final activeSpace = controller.activeSpaceId;
    if (activeSpace != null) {
      return SpaceView(
        key: ValueKey(activeSpace),
        spaceId: activeSpace,
        onBack: controller.clearActiveSpace,
        onChatTab: controller.onChatTap,
        activeChat: controller.activeChat,
      );
    }
    final spaces = client.rooms.where(
      (r) => r.isSpace && r.membership == Membership.join,
    );
    final spaceDelegateCandidates = <String, Room>{};
    for (final space in spaces) {
      for (final spaceChild in space.spaceChildren) {
        final roomId = spaceChild.roomId;
        if (roomId == null) continue;
        spaceDelegateCandidates[roomId] = space;
      }
    }

    final publicRooms = controller.roomSearchResult?.chunk
        .where((room) => room.roomType != 'm.space')
        .toList();
    final publicSpaces = controller.roomSearchResult?.chunk
        .where((room) => room.roomType == 'm.space')
        .toList();
    final userSearchResult = controller.userSearchResult;
    const dummyChatCount = 4;
    final filter = controller.searchController.text.toLowerCase();
    return StreamBuilder(
      key: ValueKey(client.userID.toString()),
      stream: client.onSync.stream
          .where((s) => s.hasRoomUpdate)
          .rateLimit(const Duration(seconds: 1)),
      builder: (context, _) {
        final rooms = controller.filteredRooms
            .where(
              (room) =>
                  !AppSettings.hideRoomsInSpaces.value ||
                  spaceDelegateCandidates[room.id] == null,
            )
            .toList();

        final messagesCollapsed = controller.isSearchSectionCollapsed(
          'messages',
        );
        final publicRoomsCollapsed = controller.isSearchSectionCollapsed(
          'publicRooms',
        );
        final publicSpacesCollapsed = controller.isSearchSectionCollapsed(
          'publicSpaces',
        );
        final usersCollapsed = controller.isSearchSectionCollapsed('users');
        final chatsCollapsed = controller.isSearchSectionCollapsed('chats');

        return CustomScrollView(
          controller: controller.scrollController,
          slivers: [
            ChatListHeader(controller: controller),
            SliverList(
              delegate: SliverChildListDelegate([
                if (controller.isSearchMode && filter.trim().length >= 2) ...[
                  SearchTitle(
                    title: Localizations.localeOf(context).languageCode == 'pt'
                        ? 'Mensagens'
                        : L10n.of(context).messages,
                    icon: const Icon(Icons.manage_search_rounded),
                    trailing: _SearchSectionTrailing(
                      count: controller.messageSearchResults.length,
                      collapsed: messagesCollapsed,
                    ),
                    onTap: () => controller.toggleSearchSection('messages'),
                  ),
                  _SmoothCollapsibleSection(
                    collapsed: messagesCollapsed,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (controller.isSearchingMessages &&
                            controller.messageSearchResults.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 14),
                            child: Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator.adaptive(
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                          )
                        else if (controller.messageSearchResults.isEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                            child: Text(
                              Localizations.localeOf(context).languageCode ==
                                      'pt'
                                  ? 'Nenhuma mensagem encontrada para "${controller.searchController.text.trim()}"'
                                  : L10n.of(context).nothingFound,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          )
                        else
                          ...controller.messageSearchResults.map(
                            (hit) => _MessageSearchHitTile(
                              hit: hit,
                              onTap: () => controller.openMessageSearchHit(hit),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                if (controller.isSearchMode) ...[
                  SearchTitle(
                    title: L10n.of(context).publicRooms,
                    icon: const Icon(Icons.explore_outlined),
                    trailing: _SearchSectionTrailing(
                      count: publicRooms?.length ?? 0,
                      collapsed: publicRoomsCollapsed,
                    ),
                    onTap: () => controller.toggleSearchSection('publicRooms'),
                  ),
                  _SmoothCollapsibleSection(
                    collapsed: publicRoomsCollapsed,
                    child: PublicRoomsHorizontalList(publicRooms: publicRooms),
                  ),
                  SearchTitle(
                    title: L10n.of(context).publicSpaces,
                    icon: const Icon(Icons.workspaces_outlined),
                    trailing: _SearchSectionTrailing(
                      count: publicSpaces?.length ?? 0,
                      collapsed: publicSpacesCollapsed,
                    ),
                    onTap: () => controller.toggleSearchSection('publicSpaces'),
                  ),
                  _SmoothCollapsibleSection(
                    collapsed: publicSpacesCollapsed,
                    child: PublicRoomsHorizontalList(publicRooms: publicSpaces),
                  ),
                  SearchTitle(
                    title: L10n.of(context).users,
                    icon: const Icon(Icons.group_outlined),
                    trailing: _SearchSectionTrailing(
                      count: userSearchResult?.results.length ?? 0,
                      collapsed: usersCollapsed,
                    ),
                    onTap: () => controller.toggleSearchSection('users'),
                  ),
                  _SmoothCollapsibleSection(
                    collapsed: usersCollapsed,
                    child: AnimatedContainer(
                      clipBehavior: Clip.hardEdge,
                      decoration: const BoxDecoration(),
                      height:
                          userSearchResult == null ||
                              userSearchResult.results.isEmpty
                          ? 0
                          : 106,
                      duration: FluffyThemes.animationDuration,
                      curve: FluffyThemes.animationCurve,
                      child: userSearchResult == null
                          ? null
                          : ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: userSearchResult.results.length,
                              itemBuilder: (context, i) => _SearchItem(
                                title:
                                    userSearchResult.results[i].displayName ??
                                    userSearchResult
                                        .results[i]
                                        .userId
                                        .localpart ??
                                    L10n.of(context).unknownDevice,
                                avatar: userSearchResult.results[i].avatarUrl,
                                onPressed: () => UserDialog.show(
                                  context: context,
                                  profile: userSearchResult.results[i],
                                ),
                              ),
                            ),
                    ),
                  ),
                ],
                if (client.rooms.isNotEmpty && !controller.isSearchMode)
                  Container(
                    height: 36 + 8 + 8,
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 12.0),
                      shrinkWrap: true,
                      scrollDirection: Axis.horizontal,
                      children: [
                        ...ActiveFilter.values
                            .where((filter) => filter != ActiveFilter.tag)
                            .map(
                              (filter) => Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4.0,
                                ),
                                child: Center(
                                  child: FilterChip(
                                    selected: filter == controller.activeFilter,
                                    onSelected: (_) => controller
                                        .setActiveFilter(filter, null),
                                    label: Text(
                                      filter.toLocalizedString(context),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ...controller.roomTags.entries.map(
                          (entry) => Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4.0,
                            ),
                            child: Center(
                              child: FilterChip(
                                selected: entry.key == controller.activeTag,
                                onSelected: (_) => controller.setActiveFilter(
                                  ActiveFilter.tag,
                                  entry.key,
                                ),
                                label: Text(entry.key.replaceFirst('u.', '')),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (controller.isSearchMode)
                  SearchTitle(
                    title: L10n.of(context).chats,
                    icon: const Icon(Icons.forum_outlined),
                    trailing: _SearchSectionTrailing(
                      count: rooms.length,
                      collapsed: chatsCollapsed,
                    ),
                    onTap: () => controller.toggleSearchSection('chats'),
                  ),
                if (client.prevBatch != null &&
                    rooms.isEmpty &&
                    !controller.isSearchMode) ...[
                  Column(
                    mainAxisAlignment: .center,
                    children: [
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          const Column(
                            mainAxisSize: .min,
                            children: [
                              DummyChatListItem(opacity: 0.5, animate: false),
                              DummyChatListItem(opacity: 0.3, animate: false),
                            ],
                          ),
                          const NeuBot(state: NeuBotState.neutro, size: 88),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(
                          client.rooms.isEmpty
                              ? L10n.of(context).noChatsFoundHere
                              : L10n.of(context).noMoreChatsFound,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18,
                            color: theme.colorScheme.secondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ]),
            ),
            if (client.prevBatch == null)
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, i) => DummyChatListItem(
                    opacity: (dummyChatCount - i) / dummyChatCount,
                    animate: true,
                  ),
                  childCount: dummyChatCount,
                ),
              ),
            if (client.prevBatch != null)
              SliverSafeArea(
                top: false,
                sliver: controller.isSearchMode
                    ? SliverToBoxAdapter(
                        child: _SmoothCollapsibleSection(
                          collapsed: chatsCollapsed,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (final room in rooms)
                                ChatListItem(
                                  room,
                                  space: spaceDelegateCandidates[room.id],
                                  key: Key('chat_list_item_${room.id}'),
                                  filter: filter,
                                  onTap: () => controller.onChatTap(room),
                                  onLongPress: (context) =>
                                      controller.chatContextAction(
                                        room,
                                        context,
                                        spaceDelegateCandidates[room.id],
                                      ),
                                  activeChat: controller.activeChat == room.id,
                                ),
                            ],
                          ),
                        ),
                      )
                    : SliverList.builder(
                        itemCount: rooms.length,
                        itemBuilder: (BuildContext context, int i) {
                          final room = rooms[i];
                          final space = spaceDelegateCandidates[room.id];
                          return ChatListItem(
                            room,
                            space: space,
                            key: Key('chat_list_item_${room.id}'),
                            filter: filter,
                            onTap: () => controller.onChatTap(room),
                            onLongPress: (context) => controller
                                .chatContextAction(room, context, space),
                            activeChat: controller.activeChat == room.id,
                          );
                        },
                      ),
              ),
          ],
        );
      },
    );
  }
}

class _SearchSectionTrailing extends StatelessWidget {
  final int count;
  final bool collapsed;

  const _SearchSectionTrailing({required this.count, required this.collapsed});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (count > 0)
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Text(
              '$count',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        AnimatedRotation(
          turns: collapsed ? -0.25 : 0.0,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: Icon(
            Icons.expand_more_rounded,
            size: 18,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _SmoothCollapsibleSection extends StatelessWidget {
  final bool collapsed;
  final Widget child;

  const _SmoothCollapsibleSection({
    required this.collapsed,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => ClipRect(
    child: AnimatedSize(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: AnimatedOpacity(
        opacity: collapsed ? 0.0 : 1.0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        child: collapsed ? const SizedBox(width: double.infinity) : child,
      ),
    ),
  );
}

class _MessageSearchHitTile extends StatelessWidget {
  final SemanticSearchHit hit;
  final VoidCallback onTap;

  const _MessageSearchHitTile({required this.hit, required this.onTap});

  InlineSpan _buildHighlightedSnippet(ThemeData theme) {
    final text = hit.snippet;
    if (hit.matchedTokens.isEmpty) {
      return TextSpan(text: text);
    }
    final normalized = SemanticMessageSearch.normalize(text);
    final highlightMask = List<bool>.filled(text.length, false);
    for (final token in hit.matchedTokens) {
      if (token.length < 2) continue;
      var searchFrom = 0;
      while (searchFrom < normalized.length) {
        final idx = normalized.indexOf(token, searchFrom);
        if (idx == -1) break;
        final end = (idx + token.length).clamp(0, text.length);
        for (var i = idx; i < end; i++) {
          highlightMask[i] = true;
        }
        searchFrom = idx + token.length;
      }
    }

    final spans = <TextSpan>[];
    var i = 0;
    while (i < text.length) {
      final isHighlighted = highlightMask[i];
      var j = i + 1;
      while (j < text.length && highlightMask[j] == isHighlighted) {
        j++;
      }
      spans.add(
        TextSpan(
          text: text.substring(i, j),
          style: isHighlighted
              ? TextStyle(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                )
              : null,
        ),
      );
      i = j;
    }
    return TextSpan(children: spans);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = L10n.of(context);
    final isPt = Localizations.localeOf(context).languageCode == 'pt';
    final roomName = hit.room.getLocalizedDisplayname(MatrixLocals(l10n));
    final senderName = hit.event.senderFromMemoryOrFallback.calcDisplayname(
      i18n: MatrixLocals(l10n),
    );
    final timeLabel = hit.event.originServerTs.localizedTimeShort(context);

    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      onTap: onTap,
      leading: Avatar(
        mxContent: hit.room.avatar,
        name: roomName,
        size: 36,
        presenceUserId: hit.room.directChatMatrixID,
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              roomName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
          ),
          if (hit.isSemanticMatch)
            Container(
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                isPt ? 'Relacionado' : 'Related',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          Text(
            timeLabel,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text.rich(
          TextSpan(
            children: [
              if (!hit.room.isDirectChat)
                TextSpan(
                  text: '$senderName: ',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface.withAlpha(200),
                  ),
                ),
              _buildHighlightedSnippet(theme),
            ],
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            height: 1.3,
          ),
        ),
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        size: 18,
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class PublicRoomsHorizontalList extends StatelessWidget {
  const PublicRoomsHorizontalList({super.key, required this.publicRooms});

  final List<PublishedRoomsChunk>? publicRooms;

  @override
  Widget build(BuildContext context) {
    final publicRooms = this.publicRooms;
    return AnimatedContainer(
      clipBehavior: Clip.hardEdge,
      decoration: const BoxDecoration(),
      height: publicRooms == null || publicRooms.isEmpty ? 0 : 106,
      duration: FluffyThemes.animationDuration,
      curve: FluffyThemes.animationCurve,
      child: publicRooms == null
          ? null
          : ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: publicRooms.length,
              itemBuilder: (context, i) => _SearchItem(
                title:
                    publicRooms[i].name ??
                    publicRooms[i].canonicalAlias?.localpart ??
                    L10n.of(context).group,
                avatar: publicRooms[i].avatarUrl,
                onPressed: () => showAdaptiveDialog(
                  context: context,
                  barrierDismissible: true,
                  builder: (c) => PublicRoomDialog(
                    roomAlias:
                        publicRooms[i].canonicalAlias ?? publicRooms[i].roomId,
                    chunk: publicRooms[i],
                  ),
                ),
              ),
            ),
    );
  }
}

class _SearchItem extends StatelessWidget {
  final String title;
  final Uri? avatar;
  final void Function() onPressed;

  const _SearchItem({
    required this.title,
    this.avatar,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onPressed,
    child: SizedBox(
      width: 84,
      child: Column(
        mainAxisSize: .min,
        children: [
          const SizedBox(height: 8),
          Avatar(mxContent: avatar, name: title),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text(
              title,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    ),
  );
}
