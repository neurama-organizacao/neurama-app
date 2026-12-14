// SPDX-FileCopyrightText: 2019-Present Christian Kußowski
// SPDX-FileCopyrightText: 2019-Present Contributors to FluffyChat
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';
import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:fluffychat/config/app_config.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/chat_list/active_call_indicator.dart';
import 'package:fluffychat/pages/chat_list/unread_bubble.dart';
import 'package:fluffychat/utils/localized_exception_extension.dart';
import 'package:fluffychat/utils/matrix_live_kit_calls/matrix_live_kit_call.dart';
import 'package:fluffychat/utils/stream_extension.dart';
import 'package:fluffychat/widgets/adaptive_dialogs/show_ok_cancel_alert_dialog.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/future_loading_dialog.dart';
import 'package:fluffychat/widgets/hover_builder.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart' as sdk;
import 'package:matrix/matrix.dart';

enum SpaceChildAction {
  mute,
  unmute,
  markAsUnread,
  markAsRead,
  removeFromSpace,
  leave,
}

enum _SpaceQuickFilter { all, unread, people, rooms }

enum SpaceActions { addChild, invite, newPrivateChat, settings, leave }

class SpaceView extends StatefulWidget {
  final String spaceId;
  final void Function() onBack;
  final void Function(Room room) onChatTab;
  final String? activeChat;

  const SpaceView({
    required this.spaceId,
    required this.onBack,
    required this.onChatTab,
    required this.activeChat,
    super.key,
  });

  @override
  State<SpaceView> createState() => _SpaceViewState();
}

class _SpaceViewState extends State<SpaceView> {
  final List<SpaceRoomsChunk$2> _discoveredChildren = [];
  final TextEditingController _filterController = TextEditingController();
  _SpaceQuickFilter _quickFilter = _SpaceQuickFilter.all;
  bool _favouritesCollapsed = false;
  bool _peopleCollapsed = false;
  bool _roomsCollapsed = false;
  String? _nextBatch;
  bool _noMoreRooms = false;
  bool _isLoading = false;

  StreamSubscription? _childStateSub;

  @override
  void initState() {
    _loadHierarchy();
    _childStateSub = Matrix.of(context).client.onSync.stream
        .where(
          (syncUpdate) =>
              syncUpdate.rooms?.join?[widget.spaceId]?.timeline?.events?.any(
                (event) => event.type == EventTypes.SpaceChild,
              ) ??
              false,
        )
        .listen(_loadHierarchy);
    super.initState();
  }

  @override
  void dispose() {
    _childStateSub?.cancel();
    _filterController.dispose();
    super.dispose();
  }

  Future<void> _loadHierarchy([_]) async {
    final matrix = Matrix.of(context);
    final room = matrix.client.getRoomById(widget.spaceId);
    if (room == null) return;

    final cacheKey = 'spaces_history_cache${room.id}';
    if (_discoveredChildren.isEmpty) {
      final cachedChildren = matrix.store.getStringList(cacheKey);
      if (cachedChildren != null) {
        try {
          _discoveredChildren.addAll(
            cachedChildren.map(
              (jsonString) =>
                  SpaceRoomsChunk$2.fromJson(jsonDecode(jsonString)),
            ),
          );
        } catch (e, s) {
          Logs().e('Unable to json decode spaces hierarchy cache!', e, s);
          matrix.store.remove(cacheKey);
        }
      }
    }

    setState(() {
      _isLoading = true;
    });

    unawaited(
      room
          .requestParticipants([Membership.join])
          .then((_) {
            if (mounted) setState(() {});
          })
          .catchError((_) {}),
    );

    try {
      final hierarchy = await room.client.getSpaceHierarchy(
        widget.spaceId,
        suggestedOnly: false,
        maxDepth: 2,
        from: _nextBatch,
      );
      if (!mounted) return;
      setState(() {
        if (_nextBatch == null) _discoveredChildren.clear();
        _nextBatch = hierarchy.nextBatch;
        if (hierarchy.nextBatch == null) {
          _noMoreRooms = true;
        }
        _discoveredChildren.addAll(
          hierarchy.rooms.where((room) => room.roomId != widget.spaceId),
        );
        _isLoading = false;
      });

      if (_nextBatch == null) {
        matrix.store.setStringList(
          cacheKey,
          _discoveredChildren
              .map((child) => jsonEncode(child.toJson()))
              .toList(),
        );
      }
    } catch (e, s) {
      Logs().w('Unable to load hierarchy', e, s);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toLocalizedString(context))));
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _joinChildRoom(SpaceRoomsChunk$2 item) async {
    final client = Matrix.of(context).client;
    final space = client.getRoomById(widget.spaceId);
    final via = space?.spaceChildren
        .firstWhereOrNull((child) => child.roomId == item.roomId)
        ?.via;
    final roomResult = await showFutureLoadingDialog(
      context: context,
      future: () async {
        final waitForRoom = client.waitForRoomInSync(item.roomId, join: true);
        await client.joinRoom(item.roomId, via: via);
        await waitForRoom;
        return client.getRoomById(item.roomId)!;
      },
    );
    final room = roomResult.result;
    if (room != null) widget.onChatTab(room);
  }

  Future<void> _onSpaceAction(SpaceActions action) async {
    final space = Matrix.of(context).client.getRoomById(widget.spaceId);

    switch (action) {
      case SpaceActions.settings:
        await space?.postLoad();
        if (!mounted) return;
        context.push('/rooms/${widget.spaceId}/details');
        break;
      case SpaceActions.addChild:
        context.go('/rooms/newgroup?space_id=${widget.spaceId}');
        break;
      case SpaceActions.invite:
        context.push('/rooms/${widget.spaceId}/invite');
        break;
      case SpaceActions.newPrivateChat:
        context.go('/rooms/newprivatechat');
        break;
      case SpaceActions.leave:
        final confirmed = await showOkCancelAlertDialog(
          context: context,
          title: L10n.of(context).areYouSure,
          message: L10n.of(context).archiveRoomDescription,
          okLabel: L10n.of(context).leave,
          cancelLabel: L10n.of(context).cancel,
          isDestructive: true,
        );
        if (!mounted) return;
        if (confirmed != OkCancelResult.ok) return;

        final matrix = Matrix.of(context);
        final success = await showFutureLoadingDialog(
          context: context,
          future: () async {
            if (space == null) return;
            if (space.membership != Membership.leave) {
              try {
                await space.leave();
              } catch (e, s) {
                Logs().w(
                  'Leave space failed, attempting forget/cleanup anyway',
                  e,
                  s,
                );
                final msg = e.toString().toLowerCase();
                final isGhostSpace =
                    msg.contains('not_found') ||
                    msg.contains('not in room') ||
                    msg.contains('unknown room') ||
                    msg.contains('404');
                if (!isGhostSpace) rethrow;
              }
            }
            try {
              await space.forget();
            } catch (e, s) {
              Logs().w('Unable to forget space after leave', e, s);
            }
            await matrix.store.remove('spaces_history_cache${widget.spaceId}');
          },
        );
        if (!mounted) return;
        if (success.error != null) return;
        widget.onBack();
    }
  }

  Future<void> _showSpaceChildEditMenu(
    BuildContext posContext,
    String roomId,
  ) async {
    final client = Matrix.of(context).client;
    final space = client.getRoomById(widget.spaceId);
    final room = client.getRoomById(roomId);
    if (space == null) return;
    final overlay =
        Overlay.of(posContext).context.findRenderObject() as RenderBox;

    final button = posContext.findRenderObject() as RenderBox;

    final position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(const Offset(0, -65), ancestor: overlay),
        button.localToGlobal(
          button.size.bottomRight(Offset.zero) + const Offset(-50, 0),
          ancestor: overlay,
        ),
      ),
      Offset.zero & overlay.size,
    );

    final action = await showMenu<SpaceChildAction>(
      context: posContext,
      position: position,
      items: [
        if (room != null && room.membership == Membership.join) ...[
          PopupMenuItem(
            value: room.pushRuleState == PushRuleState.notify
                ? SpaceChildAction.mute
                : SpaceChildAction.unmute,
            child: Row(
              mainAxisSize: .min,
              children: [
                Icon(
                  room.pushRuleState == PushRuleState.notify
                      ? Icons.notifications_off_outlined
                      : Icons.notifications_on_outlined,
                ),
                const SizedBox(width: 12),
                Text(
                  room.pushRuleState == PushRuleState.notify
                      ? L10n.of(context).muteChat
                      : L10n.of(context).unmuteChat,
                ),
              ],
            ),
          ),
          PopupMenuItem(
            value: room.markedUnread
                ? SpaceChildAction.markAsRead
                : SpaceChildAction.markAsUnread,
            child: Row(
              mainAxisSize: .min,
              children: [
                Icon(
                  room.markedUnread
                      ? Icons.mark_as_unread
                      : Icons.mark_as_unread_outlined,
                ),
                const SizedBox(width: 12),
                Text(
                  room.isUnread
                      ? L10n.of(context).markAsRead
                      : L10n.of(context).markAsUnread,
                ),
              ],
            ),
          ),
          PopupMenuItem(
            value: SpaceChildAction.leave,
            child: Row(
              mainAxisSize: .min,
              children: [
                Icon(
                  Icons.delete_outlined,
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
                const SizedBox(width: 12),
                Text(
                  L10n.of(context).leave,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
                ),
              ],
            ),
          ),
        ],
        if (space.canChangeStateEvent(EventTypes.SpaceChild) == true)
          PopupMenuItem(
            value: SpaceChildAction.removeFromSpace,
            child: Row(
              mainAxisSize: .min,
              children: [
                Icon(
                  Icons.remove,
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
                const SizedBox(width: 12),
                Text(
                  L10n.of(context).removeFromSpace,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
    if (action == null) return;
    if (!mounted) return;
    switch (action) {
      case SpaceChildAction.removeFromSpace:
        final consent = await showOkCancelAlertDialog(
          context: context,
          title: L10n.of(context).removeFromSpace,
          message: L10n.of(context).removeFromSpaceDescription,
        );
        if (consent != OkCancelResult.ok) return;
        if (!mounted) return;
        final result = await showFutureLoadingDialog(
          context: context,
          future: () => space.removeSpaceChild(roomId),
        );
        if (result.isError) return;
        if (!mounted) return;
        _nextBatch = null;
        return;
      case SpaceChildAction.mute:
        await showFutureLoadingDialog(
          context: context,
          future: () => room!.setPushRuleState(PushRuleState.mentionsOnly),
        );
      case SpaceChildAction.unmute:
        await showFutureLoadingDialog(
          context: context,
          future: () => room!.setPushRuleState(PushRuleState.notify),
        );
      case SpaceChildAction.markAsUnread:
        await showFutureLoadingDialog(
          context: context,
          future: () => room!.markUnread(true),
        );
      case SpaceChildAction.markAsRead:
        await showFutureLoadingDialog(
          context: context,
          future: () => room!.markUnread(false),
        );
      case SpaceChildAction.leave:
        await showFutureLoadingDialog(
          context: context,
          future: () => room!.leave(),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final room = Matrix.of(context).client.getRoomById(widget.spaceId);
    final displayname =
        room?.getLocalizedDisplayname() ?? L10n.of(context).nothingFound;
    const avatarSize = Avatar.defaultSize / 1.5;
    final isAdmin = room?.canChangeStateEvent(EventTypes.SpaceChild) == true;
    return Scaffold(
      body: room == null
          ? const Center(child: Icon(Icons.search_outlined, size: 80))
          : StreamBuilder(
              stream: room.client.onSync.stream
                  .where((s) => s.hasRoomUpdate)
                  .rateLimit(const Duration(seconds: 1)),
              builder: (context, snapshot) {
                final filter = _filterController.text.trim().toLowerCase();
                final childRoomIds = _discoveredChildren
                    .map((item) => item.roomId)
                    .toSet();
                final ownUserId = room.client.userID;
                final spaceMemberIds = <String>{
                  for (final member in room.getParticipants())
                    if (member.membership == Membership.join &&
                        member.id != ownUserId)
                      member.id,
                };
                for (final item in _discoveredChildren) {
                  final childRoom = room.client.getRoomById(item.roomId);
                  if (childRoom == null ||
                      childRoom.membership != Membership.join) {
                    continue;
                  }
                  for (final member in childRoom.getParticipants()) {
                    if (member.membership == Membership.join &&
                        member.id != ownUserId) {
                      spaceMemberIds.add(member.id);
                    }
                  }
                }

                final visibleChildren = _discoveredChildren.where((item) {
                  final joinedRoom = room.client.getRoomById(item.roomId);
                  final itemName =
                      item.name ??
                      item.canonicalAlias ??
                      joinedRoom?.getLocalizedDisplayname() ??
                      L10n.of(context).emptyChat;
                  return itemName.toLowerCase().contains(filter);
                }).toList();

                final spaceDirectRooms = room.client.rooms.where((r) {
                  if (r.isSpace ||
                      !r.isDirectChat ||
                      r.membership != Membership.join ||
                      childRoomIds.contains(r.id)) {
                    return false;
                  }
                  final dmUserId = r.directChatMatrixID;
                  if (dmUserId == null || !spaceMemberIds.contains(dmUserId)) {
                    return false;
                  }
                  return r.getLocalizedDisplayname().toLowerCase().contains(
                    filter,
                  );
                }).toList();

                bool matchesQuickFilter(Room? targetRoom, bool isDirect) {
                  switch (_quickFilter) {
                    case _SpaceQuickFilter.all:
                      return true;
                    case _SpaceQuickFilter.unread:
                      return targetRoom != null &&
                          (targetRoom.isUnread ||
                              targetRoom.markedUnread ||
                              targetRoom.notificationCount > 0);
                    case _SpaceQuickFilter.people:
                      return isDirect;
                    case _SpaceQuickFilter.rooms:
                      return !isDirect;
                  }
                }

                final favouriteEntries =
                    <({SpaceRoomsChunk$2? child, Room? dm})>[];
                final directEntries =
                    <({SpaceRoomsChunk$2? child, Room? dm})>[];
                final roomEntries = <({SpaceRoomsChunk$2? child, Room? dm})>[];

                for (final dm in spaceDirectRooms) {
                  if (!matchesQuickFilter(dm, true)) continue;
                  if (dm.isFavourite) {
                    favouriteEntries.add((child: null, dm: dm));
                  } else {
                    directEntries.add((child: null, dm: dm));
                  }
                }
                for (final item in visibleChildren) {
                  final joinedRoom = room.client.getRoomById(item.roomId);
                  final isJoined =
                      joinedRoom != null &&
                      joinedRoom.membership != Membership.leave;
                  final isDirect = isJoined && joinedRoom.isDirectChat;
                  if (!matchesQuickFilter(
                    isJoined ? joinedRoom : null,
                    isDirect,
                  )) {
                    continue;
                  }
                  if (isJoined && joinedRoom.isFavourite) {
                    favouriteEntries.add((child: item, dm: null));
                  } else if (isDirect) {
                    directEntries.add((child: item, dm: null));
                  } else {
                    roomEntries.add((child: item, dm: null));
                  }
                }

                final hasAnyVisible =
                    favouriteEntries.isNotEmpty ||
                    directEntries.isNotEmpty ||
                    roomEntries.isNotEmpty;

                Widget buildChildTile(SpaceRoomsChunk$2 item) {
                  var joinedRoom = room.client.getRoomById(item.roomId);
                  final itemDisplayname =
                      item.name ??
                      item.canonicalAlias ??
                      joinedRoom?.getLocalizedDisplayname() ??
                      L10n.of(context).emptyChat;
                  final avatarUrl = item.avatarUrl ?? joinedRoom?.avatar;
                  if (joinedRoom?.membership == Membership.leave) {
                    joinedRoom = null;
                  }

                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 1,
                    ),
                    child: Material(
                      borderRadius: BorderRadius.circular(
                        AppConfig.borderRadius,
                      ),
                      clipBehavior: Clip.hardEdge,
                      color:
                          joinedRoom != null &&
                              widget.activeChat == joinedRoom.id
                          ? theme.colorScheme.secondaryContainer
                          : Colors.transparent,
                      child: HoverBuilder(
                        builder: (context, hovered) => ListTile(
                          visualDensity: const VisualDensity(vertical: -0.5),
                          contentPadding: EdgeInsets.only(
                            left: 8,
                            right: joinedRoom == null ? 0 : 8,
                          ),
                          onTap: joinedRoom != null
                              ? () => widget.onChatTab(joinedRoom!)
                              : null,
                          onLongPress: joinedRoom != null
                              ? () => _showSpaceChildEditMenu(
                                  context,
                                  item.roomId,
                                )
                              : null,
                          leading: hovered && (isAdmin || joinedRoom != null)
                              ? SizedBox.square(
                                  dimension: avatarSize,
                                  child: IconButton(
                                    splashRadius: avatarSize,
                                    iconSize: 14,
                                    style: IconButton.styleFrom(
                                      foregroundColor:
                                          theme.colorScheme.onTertiaryContainer,
                                      backgroundColor:
                                          theme.colorScheme.tertiaryContainer,
                                    ),
                                    onPressed: () => _showSpaceChildEditMenu(
                                      context,
                                      item.roomId,
                                    ),
                                    icon: const Icon(Icons.edit_outlined),
                                  ),
                                )
                              : Avatar(
                                  size: avatarSize,
                                  mxContent: avatarUrl,
                                  name: itemDisplayname,
                                  shapeBorder: item.roomType == 'm.space'
                                      ? RoundedSuperellipseBorder(
                                          side: BorderSide(
                                            color: theme
                                                .colorScheme
                                                .surfaceContainerHighest,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            AppConfig.borderRadius / 4,
                                          ),
                                        )
                                      : null,
                                  borderRadius: item.roomType == 'm.space'
                                      ? BorderRadius.circular(
                                          AppConfig.borderRadius / 4,
                                        )
                                      : null,
                                ),
                          title: Row(
                            children: [
                              if (joinedRoom != null &&
                                  joinedRoom.hasActiveMatrixRtcCall == true)
                                Padding(
                                  padding: const EdgeInsets.only(right: 4.0),
                                  child: ActiveCallIndicator(room: joinedRoom),
                                ),
                              Expanded(
                                child: Opacity(
                                  opacity: joinedRoom == null ? 0.5 : 1,
                                  child: Text(
                                    itemDisplayname,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              if (joinedRoom != null &&
                                  joinedRoom.pushRuleState !=
                                      PushRuleState.notify)
                                const Padding(
                                  padding: EdgeInsets.only(left: 4.0),
                                  child: Icon(
                                    Icons.notifications_off_outlined,
                                    size: 16,
                                  ),
                                ),
                              if (joinedRoom != null)
                                UnreadBubble(room: joinedRoom)
                              else
                                TextButton(
                                  onPressed: () => _joinChildRoom(item),
                                  child: Text(L10n.of(context).join),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }

                Widget buildEntryTile(
                  ({SpaceRoomsChunk$2? child, Room? dm}) entry,
                ) {
                  final item = entry.child;
                  if (item == null) {
                    final dm = entry.dm!;
                    final dmName = dm.getLocalizedDisplayname();
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 1,
                      ),
                      child: Material(
                        borderRadius: BorderRadius.circular(
                          AppConfig.borderRadius,
                        ),
                        clipBehavior: Clip.hardEdge,
                        color: widget.activeChat == dm.id
                            ? theme.colorScheme.secondaryContainer
                            : Colors.transparent,
                        child: ListTile(
                          visualDensity: const VisualDensity(vertical: -0.5),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                          ),
                          onTap: () => widget.onChatTab(dm),
                          leading: Avatar(
                            size: avatarSize,
                            mxContent: dm.avatar,
                            name: dmName,
                            presenceUserId: dm.directChatMatrixID,
                          ),
                          title: Row(
                            children: [
                              if (dm.hasActiveMatrixRtcCall)
                                Padding(
                                  padding: const EdgeInsets.only(right: 4.0),
                                  child: ActiveCallIndicator(room: dm),
                                ),
                              Expanded(
                                child: Text(
                                  dmName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (dm.pushRuleState != PushRuleState.notify)
                                const Padding(
                                  padding: EdgeInsets.only(left: 4.0),
                                  child: Icon(
                                    Icons.notifications_off_outlined,
                                    size: 16,
                                  ),
                                ),
                              UnreadBubble(room: dm),
                            ],
                          ),
                        ),
                      ),
                    );
                  }
                  return buildChildTile(item);
                }

                final isPt =
                    Localizations.localeOf(context).languageCode == 'pt';
                final addRoomOrSpaceLabel = isPt
                    ? 'Adicionar grupo ou espaço'
                    : L10n.of(context).addChatOrSubSpace;
                final favouritesLabel = isPt ? 'Favoritos' : 'Favorites';
                final peopleLabel = isPt ? 'Pessoas' : 'People';
                final roomsLabel = isPt ? 'Salas' : 'Rooms';
                final allLabel = isPt ? 'Tudo' : 'All';
                final unreadLabel = isPt ? 'Não lidos' : 'Unread';

                final slivers = <Widget>[
                  SliverAppBar(
                    toolbarHeight: 72,
                    floating: true,
                    scrolledUnderElevation: 0,
                    backgroundColor: Colors.transparent,
                    automaticallyImplyLeading: false,
                    title: TextField(
                      controller: _filterController,
                      onChanged: (_) => setState(() {}),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: theme.colorScheme.secondaryContainer,
                        border: OutlineInputBorder(
                          borderSide: BorderSide.none,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        contentPadding: EdgeInsets.zero,
                        hintText: L10n.of(context).search,
                        hintStyle: TextStyle(
                          color: theme.colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.normal,
                        ),
                        floatingLabelBehavior: FloatingLabelBehavior.never,
                        prefixIcon: IconButton(
                          onPressed: () {},
                          icon: Icon(
                            Icons.search_outlined,
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                        suffixIcon: PopupMenuButton<SpaceActions>(
                          icon: Avatar(
                            size: avatarSize,
                            mxContent: room.avatar,
                            name: displayname,
                            shapeBorder: RoundedSuperellipseBorder(
                              side: BorderSide(
                                width: 1,
                                color: theme.dividerColor,
                              ),
                              borderRadius: BorderRadius.circular(
                                AppConfig.spaceBorderRadius,
                              ),
                            ),
                            borderRadius: BorderRadius.circular(
                              AppConfig.spaceBorderRadius,
                            ),
                          ),
                          useRootNavigator: true,
                          onSelected: _onSpaceAction,
                          itemBuilder: (context) => [
                            if (isAdmin)
                              PopupMenuItem(
                                value: SpaceActions.addChild,
                                child: ListTile(
                                  leading: Icon(Icons.edit_square),
                                  title: Text(addRoomOrSpaceLabel),
                                ),
                              ),
                            PopupMenuItem(
                              value: SpaceActions.settings,
                              child: ListTile(
                                leading: Icon(Icons.settings_outlined),
                                title: Text(L10n.of(context).settings),
                              ),
                            ),
                            PopupMenuItem(
                              value: SpaceActions.leave,
                              child: ListTile(
                                leading: Icon(Icons.delete_outlined),
                                title: Text(L10n.of(context).leave),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              displayname,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          PopupMenuButton<SpaceActions>(
                            tooltip: addRoomOrSpaceLabel,
                            icon: const Icon(Icons.add_rounded, size: 20),
                            onSelected: _onSpaceAction,
                            itemBuilder: (context) => [
                              if (isAdmin)
                                PopupMenuItem(
                                  value: SpaceActions.addChild,
                                  child: ListTile(
                                    leading: const Icon(
                                      Icons.group_add_outlined,
                                    ),
                                    title: Text(addRoomOrSpaceLabel),
                                  ),
                                ),
                              if (room.canInvite)
                                PopupMenuItem(
                                  value: SpaceActions.invite,
                                  child: ListTile(
                                    leading: const Icon(
                                      Icons.person_add_alt_1_outlined,
                                    ),
                                    title: Text(L10n.of(context).inviteContact),
                                  ),
                                ),
                              PopupMenuItem(
                                value: SpaceActions.newPrivateChat,
                                child: ListTile(
                                  leading: const Icon(
                                    Icons.chat_bubble_outline_rounded,
                                  ),
                                  title: Text(L10n.of(context).newChat),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(14, 2, 14, 6),
                      child: Row(
                        children: [
                          _SpaceFilterChip(
                            label: allLabel,
                            selected: _quickFilter == _SpaceQuickFilter.all,
                            onSelected: () => setState(
                              () => _quickFilter = _SpaceQuickFilter.all,
                            ),
                          ),
                          const SizedBox(width: 6),
                          _SpaceFilterChip(
                            label: unreadLabel,
                            selected: _quickFilter == _SpaceQuickFilter.unread,
                            onSelected: () => setState(() {
                              _quickFilter =
                                  _quickFilter == _SpaceQuickFilter.unread
                                  ? _SpaceQuickFilter.all
                                  : _SpaceQuickFilter.unread;
                            }),
                          ),
                          const SizedBox(width: 6),
                          _SpaceFilterChip(
                            label: peopleLabel,
                            selected: _quickFilter == _SpaceQuickFilter.people,
                            onSelected: () => setState(() {
                              _quickFilter =
                                  _quickFilter == _SpaceQuickFilter.people
                                  ? _SpaceQuickFilter.all
                                  : _SpaceQuickFilter.people;
                            }),
                          ),
                          const SizedBox(width: 6),
                          _SpaceFilterChip(
                            label: roomsLabel,
                            selected: _quickFilter == _SpaceQuickFilter.rooms,
                            onSelected: () => setState(() {
                              _quickFilter =
                                  _quickFilter == _SpaceQuickFilter.rooms
                                  ? _SpaceQuickFilter.all
                                  : _SpaceQuickFilter.rooms;
                            }),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!hasAnyVisible &&
                      !_isLoading &&
                      _quickFilter == _SpaceQuickFilter.all &&
                      filter.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (isAdmin)
                              OutlinedButton.icon(
                                onPressed: () =>
                                    _onSpaceAction(SpaceActions.addChild),
                                icon: const Icon(Icons.add_rounded, size: 18),
                                label: Text(addRoomOrSpaceLabel),
                              ),
                            if (room.canInvite) ...[
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                onPressed: () =>
                                    _onSpaceAction(SpaceActions.invite),
                                icon: const Icon(
                                  Icons.person_add_alt_1_outlined,
                                  size: 18,
                                ),
                                label: Text(L10n.of(context).inviteContact),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  if (favouriteEntries.isNotEmpty) ...[
                    SliverToBoxAdapter(
                      child: _SpaceSectionHeader(
                        label: favouritesLabel,
                        count: favouriteEntries.length,
                        collapsed: _favouritesCollapsed,
                        onToggle: () => setState(
                          () => _favouritesCollapsed = !_favouritesCollapsed,
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: ClipRect(
                        child: AnimatedSize(
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutCubic,
                          alignment: Alignment.topCenter,
                          child: AnimatedOpacity(
                            opacity: _favouritesCollapsed ? 0.0 : 1.0,
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOut,
                            child: _favouritesCollapsed
                                ? const SizedBox(width: double.infinity)
                                : Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: favouriteEntries
                                        .map(buildEntryTile)
                                        .toList(),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (directEntries.isNotEmpty) ...[
                    SliverToBoxAdapter(
                      child: _SpaceSectionHeader(
                        label: peopleLabel,
                        count: directEntries.length,
                        collapsed: _peopleCollapsed,
                        onToggle: () => setState(
                          () => _peopleCollapsed = !_peopleCollapsed,
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: ClipRect(
                        child: AnimatedSize(
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutCubic,
                          alignment: Alignment.topCenter,
                          child: AnimatedOpacity(
                            opacity: _peopleCollapsed ? 0.0 : 1.0,
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOut,
                            child: _peopleCollapsed
                                ? const SizedBox(width: double.infinity)
                                : Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: directEntries
                                        .map(buildEntryTile)
                                        .toList(),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (roomEntries.isNotEmpty) ...[
                    SliverToBoxAdapter(
                      child: _SpaceSectionHeader(
                        label: roomsLabel,
                        count: roomEntries.length,
                        collapsed: _roomsCollapsed,
                        onToggle: () =>
                            setState(() => _roomsCollapsed = !_roomsCollapsed),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: ClipRect(
                        child: AnimatedSize(
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutCubic,
                          alignment: Alignment.topCenter,
                          child: AnimatedOpacity(
                            opacity: _roomsCollapsed ? 0.0 : 1.0,
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOut,
                            child: _roomsCollapsed
                                ? const SizedBox(width: double.infinity)
                                : Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: roomEntries
                                        .map(buildEntryTile)
                                        .toList(),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (!_noMoreRooms)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12.0,
                          vertical: 2.0,
                        ),
                        child: TextButton(
                          onPressed: _isLoading ? null : _loadHierarchy,
                          child: _isLoading
                              ? const CircularProgressIndicator.adaptive()
                              : Text(L10n.of(context).loadMore),
                        ),
                      ),
                    ),
                  const SliverPadding(padding: EdgeInsets.only(top: 32)),
                ];

                return CustomScrollView(slivers: slivers);
              },
            ),
    );
  }
}

class _SpaceFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onSelected;

  const _SpaceFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) => ChoiceChip(
    label: Text(label),
    selected: selected,
    showCheckmark: false,
    visualDensity: const VisualDensity(horizontal: -2, vertical: -3),
    labelPadding: const EdgeInsets.symmetric(horizontal: 6),
    onSelected: (_) => onSelected(),
  );
}

class _SpaceSectionHeader extends StatelessWidget {
  final String label;
  final int count;
  final bool collapsed;
  final VoidCallback onToggle;

  const _SpaceSectionHeader({
    required this.label,
    required this.count,
    required this.collapsed,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onToggle,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 16, 4),
        child: Row(
          children: [
            AnimatedRotation(
              turns: collapsed ? -0.25 : 0.0,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: Icon(
                Icons.expand_more_rounded,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '$count',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant.withAlpha(160),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
