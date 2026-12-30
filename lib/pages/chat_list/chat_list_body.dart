// SPDX-FileCopyrightText: 2019-Present Christian Kußowski
// SPDX-FileCopyrightText: 2019-Present Contributors to FluffyChat
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/chat_list/chat_list.dart';
import 'package:fluffychat/pages/chat_list/chat_list_item.dart';
import 'package:fluffychat/pages/chat_list/chat_list_search.dart';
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

const _dummyChatCount = 4;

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

        return CustomScrollView(
          controller: controller.scrollController,
          slivers: [
            ChatListHeader(controller: controller),
            if (controller.isSearchMode)
              _SearchResults(
                controller: controller,
                rooms: rooms,
                spaceDelegateCandidates: spaceDelegateCandidates,
              )
            else ...[
              SliverList(
                delegate: SliverChildListDelegate([
                  if (client.rooms.isNotEmpty)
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
                                      selected:
                                          filter == controller.activeFilter,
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
                  if (client.prevBatch != null && rooms.isEmpty) ...[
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
                      opacity: (_dummyChatCount - i) / _dummyChatCount,
                      animate: true,
                    ),
                    childCount: _dummyChatCount,
                  ),
                ),
              if (client.prevBatch != null)
                SliverSafeArea(
                  top: false,
                  sliver: SliverList.builder(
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
                        onLongPress: (context) =>
                            controller.chatContextAction(room, context, space),
                        activeChat: controller.activeChat == room.id,
                      );
                    },
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}

class _SearchResults extends StatelessWidget {
  final ChatListController controller;
  final List<Room> rooms;
  final Map<String, Room> spaceDelegateCandidates;

  const _SearchResults({
    required this.controller,
    required this.rooms,
    required this.spaceDelegateCandidates,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = L10n.of(context);
    final isPt = Localizations.localeOf(context).languageCode == 'pt';
    final isFirstSync = Matrix.of(context).client.prevBatch == null;
    final query = controller.searchController.text;

    final chats = isFirstSync
        ? const <Room>[]
        : filterRoomsByName(rooms, query, MatrixLocals(l10n));
    final messages = controller.messageSearchResults;
    final users = controller.userSearchResult?.results ?? const [];
    final publicChunk = controller.roomSearchResult?.chunk ?? const [];
    final publicRooms = publicChunk
        .where((room) => room.roomType != 'm.space')
        .toList();
    final publicSpaces = publicChunk
        .where((room) => room.roomType == 'm.space')
        .toList();

    return SliverSafeArea(
      top: false,
      sliver: SliverToBoxAdapter(
        child: RepaintBoundary(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SearchSection(
                key: const ValueKey('search_chats'),
                title: l10n.chats,
                icon: Icons.forum_outlined,
                count: chats.length,
                collapsed: controller.isSearchSectionCollapsed('chats'),
                onTap: () => controller.toggleSearchSection('chats'),
                child: Column(
                  children: [
                    for (final room in chats)
                      ChatListItem(
                        room,
                        space: spaceDelegateCandidates[room.id],
                        key: Key('chat_list_item_${room.id}'),
                        onTap: () => controller.onChatTap(room),
                        onLongPress: (context) => controller.chatContextAction(
                          room,
                          context,
                          spaceDelegateCandidates[room.id],
                        ),
                        activeChat: controller.activeChat == room.id,
                      ),
                  ],
                ),
              ),
              if (isFirstSync)
                for (var i = 0; i < _dummyChatCount; i++)
                  DummyChatListItem(
                    opacity: (_dummyChatCount - i) / _dummyChatCount,
                    animate: true,
                  ),
              if (query.trim().length >= 2)
                _SearchSection(
                  key: const ValueKey('search_messages'),
                  title: isPt ? 'Mensagens' : l10n.messages,
                  icon: Icons.manage_search_rounded,
                  count: messages.length,
                  collapsed: controller.isSearchSectionCollapsed('messages'),
                  onTap: () => controller.toggleSearchSection('messages'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (controller.isSearchingMessages && messages.isEmpty)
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
                      else if (messages.isEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                          child: Text(
                            isPt
                                ? 'Nenhuma mensagem encontrada para "${query.trim()}"'
                                : l10n.nothingFound,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        )
                      else
                        for (final hit in messages)
                          _MessageSearchHitTile(
                            hit: hit,
                            onTap: () => controller.openMessageSearchHit(hit),
                          ),
                    ],
                  ),
                ),
              _SearchSection(
                key: const ValueKey('search_users'),
                title: l10n.users,
                icon: Icons.group_outlined,
                count: users.length,
                collapsed: controller.isSearchSectionCollapsed('users'),
                onTap: () => controller.toggleSearchSection('users'),
                child: AnimatedContainer(
                  clipBehavior: Clip.hardEdge,
                  decoration: const BoxDecoration(),
                  height: users.isEmpty ? 0 : 106,
                  duration: FluffyThemes.animationDuration,
                  curve: FluffyThemes.animationCurve,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: users.length,
                    itemBuilder: (context, i) => _SearchItem(
                      title:
                          users[i].displayName ??
                          users[i].userId.localpart ??
                          l10n.unknownDevice,
                      avatar: users[i].avatarUrl,
                      onPressed: () =>
                          UserDialog.show(context: context, profile: users[i]),
                    ),
                  ),
                ),
              ),
              _SearchSection(
                key: const ValueKey('search_publicRooms'),
                title: l10n.publicRooms,
                icon: Icons.explore_outlined,
                count: publicRooms.length,
                collapsed: controller.isSearchSectionCollapsed('publicRooms'),
                onTap: () => controller.toggleSearchSection('publicRooms'),
                child: PublicRoomsHorizontalList(publicRooms: publicRooms),
              ),
              _SearchSection(
                key: const ValueKey('search_publicSpaces'),
                title: l10n.publicSpaces,
                icon: Icons.workspaces_outlined,
                count: publicSpaces.length,
                collapsed: controller.isSearchSectionCollapsed('publicSpaces'),
                onTap: () => controller.toggleSearchSection('publicSpaces'),
                child: PublicRoomsHorizontalList(publicRooms: publicSpaces),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final int count;
  final bool collapsed;
  final VoidCallback onTap;
  final Widget child;

  const _SearchSection({
    required this.title,
    required this.icon,
    required this.count,
    required this.collapsed,
    required this.onTap,
    required this.child,
    super.key,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SearchTitle(
        title: title,
        icon: Icon(icon),
        trailing: _SearchSectionTrailing(count: count, collapsed: collapsed),
        onTap: onTap,
      ),
      _SmoothCollapsibleSection(collapsed: collapsed, child: child),
    ],
  );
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
