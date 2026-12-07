// SPDX-FileCopyrightText: 2019-Present Christian Kußowski
// SPDX-FileCopyrightText: 2019-Present Contributors to FluffyChat
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';
import 'dart:ui' as ui;

import 'package:collection/collection.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:fluffychat/config/neurama_palette.dart';
import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/adaptive_bottom_sheet.dart';
import 'package:fluffychat/utils/date_time_extension.dart';
import 'package:fluffychat/utils/file_description.dart';
import 'package:fluffychat/utils/matrix_sdk_extensions/matrix_locals.dart';
import 'package:fluffychat/utils/string_color.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/member_actions_popup_menu_button.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';
import 'package:swipe_to_action/swipe_to_action.dart';

import '../../../config/app_config.dart';
import '../sticker_picker_dialog.dart';
import 'message_content.dart';
import 'message_reactions.dart';
import 'reply_content.dart';
import 'state_message.dart';

class Message extends StatelessWidget {
  final Event event;
  final Event? nextEvent;
  final Event? previousEvent;
  final bool displayReadMarker;
  final void Function(Event) onSelect;
  final void Function(Event) onInfoTab;
  final void Function(String) scrollToEventId;
  final void Function() onSwipe;
  final void Function() onMention;
  final void Function() onEdit;
  final void Function()? onQuickEdit;
  final void Function()? onQuickDelete;
  final void Function(String eventId)? enterThread;
  final bool longPressSelect;
  final bool selected;
  final bool singleSelected;
  final Timeline timeline;
  final bool highlightMarker;
  final bool animateIn;
  final bool wallpaperMode;
  final ScrollController scrollController;
  final List<Color> colors;
  final void Function()? onExpand;
  final bool isCollapsed;
  final Set<String> bigEmojis;

  const Message(
    this.event, {
    this.nextEvent,
    this.previousEvent,
    this.displayReadMarker = false,
    this.longPressSelect = false,
    required this.bigEmojis,
    required this.onSelect,
    required this.onInfoTab,
    required this.scrollToEventId,
    required this.onSwipe,
    this.selected = false,
    required this.onEdit,
    this.onQuickEdit,
    this.onQuickDelete,
    required this.singleSelected,
    required this.timeline,
    this.highlightMarker = false,
    this.animateIn = false,
    this.wallpaperMode = false,
    required this.onMention,
    required this.scrollController,
    required this.colors,
    this.onExpand,
    required this.enterThread,
    this.isCollapsed = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (!{
      EventTypes.Message,
      EventTypes.Sticker,
      EventTypes.CallInvite,
      PollEventContent.startType,
    }.contains(event.type)) {
      if (event.type.startsWith('m.call.')) {
        return const SizedBox.shrink();
      }
      return StateMessage(event, onExpand: onExpand, isCollapsed: isCollapsed);
    }

    if (event.type == EventTypes.Message &&
        event.messageType == EventTypes.KeyVerificationRequest) {
      return StateMessage(event);
    }

    final client = Matrix.of(context).client;
    final ownMessage = event.senderId == client.userID;
    final alignment = ownMessage ? Alignment.topRight : Alignment.topLeft;

    var color = theme.colorScheme.surfaceContainerHigh;
    final displayTime =
        event.type == EventTypes.RoomCreate ||
        previousEvent == null ||
        !event.originServerTs.sameEnvironment(previousEvent!.originServerTs);

    final nextEventSameSender =
        nextEvent != null &&
        {EventTypes.Message, EventTypes.Sticker}.contains(nextEvent!.type) &&
        nextEvent!.senderId == event.senderId &&
        nextEvent!.originServerTs.sameEnvironment(event.originServerTs);

    final previousEventSameSender =
        previousEvent != null &&
        {
          EventTypes.Message,
          EventTypes.Sticker,
        }.contains(previousEvent!.type) &&
        previousEvent!.senderId == event.senderId &&
        previousEvent!.originServerTs.sameEnvironment(event.originServerTs);

    final textColor = ownMessage
        ? theme.onBubbleColor
        : theme.colorScheme.onSurface;

    final linkColor = ownMessage
        ? theme.brightness == Brightness.light
              ? theme.colorScheme.primaryFixed
              : theme.colorScheme.onTertiaryContainer
        : theme.colorScheme.primary;

    final rowMainAxisAlignment = ownMessage
        ? MainAxisAlignment.end
        : MainAxisAlignment.start;

    final displayEvent = event.getDisplayEvent(timeline);
    const hardCorner = Radius.circular(3);
    const roundedCorner = Radius.circular(AppConfig.borderRadius);
    final borderRadius = BorderRadius.only(
      topLeft: !ownMessage ? hardCorner : roundedCorner,
      topRight: ownMessage && nextEventSameSender ? hardCorner : roundedCorner,
      bottomLeft: !ownMessage && previousEventSameSender
          ? hardCorner
          : roundedCorner,
      bottomRight: ownMessage ? hardCorner : roundedCorner,
    );
    const avatarSize = Avatar.defaultSize;
    final noBubble =
        ({
          MessageTypes.Video,
          MessageTypes.Image,
          MessageTypes.Sticker,
        }.contains(event.messageType) &&
        event.fileDescription == null &&
        !event.redacted);

    if (ownMessage) {
      color = displayEvent.status.isError
          ? Colors.redAccent
          : theme.bubbleColor;
    }

    final sentReactions = <String>{};
    if (singleSelected) {
      sentReactions.addAll(
        event
            .aggregatedEvents(timeline, RelationshipTypes.reaction)
            .where(
              (event) =>
                  event.senderId == event.room.client.userID &&
                  event.type == 'm.reaction',
            )
            .map(
              (event) => event.content
                  .tryGetMap<String, Object?>('m.relates_to')
                  ?.tryGet<String>('key'),
            )
            .whereType<String>(),
      );
    }

    final hasReactions = event.hasAggregatedEvents(
      timeline,
      RelationshipTypes.reaction,
    );

    final threadChildren = event.aggregatedEvents(
      timeline,
      RelationshipTypes.thread,
    );
    final isEdited = event.hasAggregatedEvents(
      timeline,
      RelationshipTypes.edit,
    );

    final showReactionPicker =
        singleSelected && event.room.canSendDefaultMessages;

    final enterThread = this.enterThread;
    final sender = event.senderFromMemoryOrFallback;

    final wallpaperTextShadow = !wallpaperMode
        ? null
        : [
            Shadow(
              offset: Offset(0.0, 0.0),
              blurRadius: 2,
              color: theme.colorScheme.surface,
            ),
          ];
    final eventStateTextColor = theme.colorScheme.onSurface;

    return LayoutBuilder(
      builder: (context, constraints) {
        final bubbleMaxWidth = FluffyThemes.bubbleMaxWidth(
          constraints.maxWidth.clamp(0.0, FluffyThemes.maxTimelineWidth),
        );
        return Center(
          child: Swipeable(
            key: ValueKey(event.transactionId ?? event.eventId),
            background: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12.0),
              child: Center(child: Icon(Icons.check_outlined)),
            ),
            direction: AppSettings.swipeRightToLeftToReply.value
                ? SwipeDirection.endToStart
                : SwipeDirection.startToEnd,
            onSwipe: (_) => onSwipe(),
            child: _MessageHoverActions(
              enabled: !selected && !longPressSelect && !event.redacted,
              canEdit:
                  ownMessage &&
                  event.type == EventTypes.Message &&
                  event.status.isSent &&
                  onQuickEdit != null,
              canDelete: event.canRedact && onQuickDelete != null,
              onReact: () => onSelect(event),
              onReply: onSwipe,
              onCopy: () {
                final text = event.calcLocalizedBodyFallback(
                  MatrixLocals(L10n.of(context)),
                  withSenderNamePrefix: false,
                  hideReply: true,
                );
                Clipboard.setData(ClipboardData(text: text));
              },
              onThread: enterThread == null
                  ? null
                  : () => enterThread(event.eventId),
              onEdit: onQuickEdit,
              onDelete: onQuickDelete,
              onMore: () => onSelect(event),
              child: Container(
                constraints: const BoxConstraints(
                  maxWidth: FluffyThemes.maxTimelineWidth,
                ),
                padding: EdgeInsets.only(
                  left: 8.0,
                  right: 8.0,
                  top: nextEventSameSender ? 1.0 : 8.0,
                  bottom: previousEventSameSender || previousEvent == null
                      ? 1.0
                      : 8.0,
                ),
                child: Column(
                  mainAxisSize: .min,
                  crossAxisAlignment: ownMessage ? .end : .start,
                  children: <Widget>[
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          top: 0,
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: InkWell(
                            hoverColor: longPressSelect
                                ? Colors.transparent
                                : null,
                            enableFeedback: !selected,
                            onTap: longPressSelect
                                ? null
                                : () => onSelect(event),
                            borderRadius: BorderRadius.circular(
                              AppConfig.borderRadius / 2,
                            ),
                            child: Material(
                              borderRadius: BorderRadius.circular(
                                AppConfig.borderRadius / 2,
                              ),
                              color: selected || highlightMarker
                                  ? theme.colorScheme.secondaryContainer
                                        .withAlpha(128)
                                  : Colors.transparent,
                            ),
                          ),
                        ),
                        Row(
                          crossAxisAlignment: .start,
                          mainAxisAlignment: rowMainAxisAlignment,
                          children: [
                            if (longPressSelect && !event.redacted)
                              SizedBox(
                                height: avatarSize,
                                width: avatarSize,
                                child: IconButton(
                                  padding: EdgeInsets.zero,
                                  tooltip: L10n.of(context).select,
                                  icon: Icon(
                                    selected
                                        ? Icons.check_circle
                                        : Icons.circle_outlined,
                                  ),
                                  onPressed: () => onSelect(event),
                                ),
                              )
                            else if (nextEventSameSender || ownMessage)
                              SizedBox(width: avatarSize)
                            else
                              FutureBuilder<User?>(
                                future: event.fetchSenderUser(),
                                builder: (context, snapshot) {
                                  final user = snapshot.data ?? sender;
                                  return Avatar(
                                    mxContent: user.avatarUrl,
                                    name: user.calcDisplayname(),
                                    onTap: () => showMemberActionsPopupMenu(
                                      context: context,
                                      user: user,
                                      onMention: onMention,
                                    ),
                                    size: avatarSize,
                                    presenceUserId: user.stateKey,
                                    presenceBackgroundColor: wallpaperMode
                                        ? Colors.transparent
                                        : null,
                                  );
                                },
                              ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: .start,
                                mainAxisSize: .min,
                                children: [
                                  Padding(
                                    padding: EdgeInsets.only(left: 8.0),
                                    child: Row(
                                      mainAxisAlignment: ownMessage
                                          ? .end
                                          : .start,
                                      children: [
                                        if (sender.powerLevel.role !=
                                                PowerLevelRole.user &&
                                            !nextEventSameSender &&
                                            !ownMessage &&
                                            !event.room.isDirectChat)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              right: 2.0,
                                            ),
                                            child: Icon(
                                              sender.powerLevel.role ==
                                                      PowerLevelRole.moderator
                                                  ? Icons.add_moderator_outlined
                                                  : Icons.admin_panel_settings,
                                              size: 14,
                                              color: theme
                                                  .colorScheme
                                                  .onPrimaryContainer,
                                            ),
                                          ),
                                        if ((!nextEventSameSender) &&
                                            !ownMessage)
                                          FutureBuilder<User?>(
                                            future: event.fetchSenderUser(),
                                            builder: (context, snapshot) {
                                              final displayname =
                                                  snapshot.data
                                                      ?.calcDisplayname() ??
                                                  sender.calcDisplayname();
                                              return ConstrainedBox(
                                                constraints: BoxConstraints(
                                                  maxWidth: 200,
                                                ),
                                                child: Text(
                                                  displayname,
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    color:
                                                        event.room.isDirectChat
                                                        ? Colors.transparent
                                                        : (theme.brightness ==
                                                                  Brightness
                                                                      .light
                                                              ? displayname
                                                                    .colorScheme
                                                                    .primary
                                                              : displayname
                                                                    .colorScheme
                                                                    .primaryContainer),
                                                    fontSize: 11,
                                                    shadows:
                                                        event.room.isDirectChat
                                                        ? null
                                                        : wallpaperTextShadow,
                                                  ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              );
                                            },
                                          ),
                                      ],
                                    ),
                                  ),

                                  Container(
                                    alignment: alignment,
                                    padding: const EdgeInsets.only(left: 8),
                                    child: GestureDetector(
                                      onDoubleTap:
                                          AppSettings.doubleTapToReact.value &&
                                              event.room.canSendDefaultMessages
                                          ? () {
                                              HapticFeedback.lightImpact();
                                              final emoji = AppSettings
                                                  .doubleTapReaction
                                                  .value;
                                              final existingReaction = event
                                                  .aggregatedEvents(
                                                    timeline,
                                                    RelationshipTypes.reaction,
                                                  )
                                                  .firstWhereOrNull(
                                                    (e) =>
                                                        e.senderId ==
                                                            event
                                                                .room
                                                                .client
                                                                .userID &&
                                                        e.content
                                                                .tryGetMap<
                                                                  String,
                                                                  Object?
                                                                >('m.relates_to')
                                                                ?.tryGet<
                                                                  String
                                                                >('key') ==
                                                            emoji,
                                                  );
                                              if (existingReaction != null) {
                                                existingReaction.redactEvent();
                                              } else {
                                                event.room.sendReaction(
                                                  event.eventId,
                                                  emoji,
                                                );
                                              }
                                            }
                                          : null,
                                      onLongPress: longPressSelect
                                          ? null
                                          : () {
                                              HapticFeedback.heavyImpact();
                                              onSelect(event);
                                            },
                                      child: _AnimateIn(
                                        key: ValueKey(
                                          event.transactionId ?? event.eventId,
                                        ),
                                        animateIn: animateIn,
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: noBubble
                                                ? Colors.transparent
                                                : color,
                                            borderRadius: borderRadius,
                                          ),
                                          clipBehavior: Clip.antiAlias,
                                          child: BubbleBackground(
                                            colors: colors,
                                            ignore:
                                                noBubble ||
                                                !ownMessage ||
                                                MediaQuery.highContrastOf(
                                                  context,
                                                ),
                                            scrollController: scrollController,
                                            child: Container(
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      AppConfig.borderRadius,
                                                    ),
                                              ),
                                              constraints: BoxConstraints(
                                                maxWidth: bubbleMaxWidth,
                                              ),
                                              child: Column(
                                                mainAxisSize: .min,
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: <Widget>[
                                                  if (event.inReplyToEventId(
                                                        includingFallback:
                                                            false,
                                                      ) !=
                                                      null)
                                                    FutureBuilder<Event?>(
                                                      future: event
                                                          .getReplyEvent(
                                                            timeline,
                                                          ),
                                                      builder:
                                                          (
                                                            BuildContext
                                                            context,
                                                            snapshot,
                                                          ) {
                                                            final replyEvent =
                                                                snapshot.hasData
                                                                ? snapshot.data!
                                                                : Event(
                                                                    eventId:
                                                                        event
                                                                            .inReplyToEventId() ??
                                                                        '\$fake_event_id',
                                                                    content: {
                                                                      'msgtype':
                                                                          'm.text',
                                                                      'body':
                                                                          '...',
                                                                    },
                                                                    senderId: event
                                                                        .senderId,
                                                                    type:
                                                                        'm.room.message',
                                                                    room: event
                                                                        .room,
                                                                    status:
                                                                        EventStatus
                                                                            .sent,
                                                                    originServerTs:
                                                                        DateTime.now(),
                                                                  );
                                                            return Padding(
                                                              padding:
                                                                  const EdgeInsets.only(
                                                                    left: 16,
                                                                    right: 16,
                                                                    top: 8,
                                                                  ),
                                                              child: Material(
                                                                color: Colors
                                                                    .transparent,
                                                                borderRadius:
                                                                    ReplyContent
                                                                        .borderRadius,
                                                                child: InkWell(
                                                                  borderRadius:
                                                                      ReplyContent
                                                                          .borderRadius,
                                                                  onTap: () =>
                                                                      scrollToEventId(
                                                                        replyEvent
                                                                            .eventId,
                                                                      ),
                                                                  child: AbsorbPointer(
                                                                    child: ReplyContent(
                                                                      replyEvent,
                                                                      ownMessage:
                                                                          ownMessage,
                                                                      timeline:
                                                                          timeline,
                                                                    ),
                                                                  ),
                                                                ),
                                                              ),
                                                            );
                                                          },
                                                    ),
                                                  MessageContent(
                                                    displayEvent,
                                                    textColor: textColor,
                                                    linkColor: linkColor,
                                                    onInfoTab: onInfoTab,
                                                    borderRadius: borderRadius,
                                                    timeline: timeline,
                                                    selected: selected,
                                                    bigEmojis: bigEmojis,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),

                                  AnimatedSize(
                                    duration: FluffyThemes.animationDuration,
                                    curve: FluffyThemes.animationCurve,
                                    alignment: Alignment.bottomCenter,
                                    child: !hasReactions
                                        ? const SizedBox.shrink()
                                        : Container(
                                            alignment: ownMessage
                                                ? Alignment.centerRight
                                                : Alignment.centerLeft,
                                            padding: EdgeInsets.only(
                                              top: 1.0,
                                              left: 8.0,
                                              right: ownMessage ? 0 : 12.0,
                                            ),
                                            child: MessageReactions(
                                              event,
                                              timeline,
                                            ),
                                          ),
                                  ),
                                  Row(
                                    mainAxisAlignment: ownMessage
                                        ? .end
                                        : .start,
                                    children: [
                                      const SizedBox(width: 8),
                                      if (event.status.isSent &&
                                          (displayTime ||
                                              !previousEventSameSender ||
                                              selected))
                                        Text(
                                          ' ${selected ? event.originServerTs.localizedDetailedTime(context) : event.originServerTs.localizedTimeOfDay(context)}',
                                          style: TextStyle(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w500,
                                            shadows: wallpaperTextShadow,
                                          ),
                                        ),
                                      if (isEdited) ...[
                                        const Text(
                                          ' ',
                                          style: TextStyle(fontSize: 11.5),
                                        ),
                                        Text(
                                          L10n.of(context).edited,
                                          style: TextStyle(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w500,
                                            shadows: wallpaperTextShadow,
                                          ),
                                        ),
                                      ],
                                      if (event.status ==
                                          EventStatus.error) ...[
                                        Text(
                                          ' ',
                                          style: TextStyle(fontSize: 11),
                                        ),
                                        Text(
                                          L10n.of(context).couldNotBeSent,
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: theme.colorScheme.error,
                                            shadows: wallpaperTextShadow,
                                          ),
                                        ),
                                        Text(
                                          ' ',
                                          style: TextStyle(fontSize: 11),
                                        ),
                                        Icon(
                                          Icons.error_outlined,
                                          size: 14,
                                          color: theme.colorScheme.error,
                                          shadows: wallpaperTextShadow,
                                        ),
                                      ],
                                      if (event.status ==
                                          EventStatus.sending) ...[
                                        Text(
                                          switch (event.fileSendingStatus) {
                                            null => L10n.of(context).sending,
                                            FileSendingStatus
                                                .generatingThumbnail =>
                                              L10n.of(
                                                context,
                                              ).generatingThumbnail,
                                            FileSendingStatus.encrypting =>
                                              L10n.of(context).encrypting,
                                            FileSendingStatus.uploading =>
                                              L10n.of(context).uploading,
                                          },
                                          style: TextStyle(
                                            color: eventStateTextColor,
                                            fontSize: 11,
                                            shadows: wallpaperTextShadow,
                                          ),
                                        ),
                                        Text(
                                          ' ',
                                          style: TextStyle(fontSize: 11),
                                        ),
                                        SizedBox.square(
                                          dimension: 11,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 1,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  Align(
                                    alignment: ownMessage
                                        ? Alignment.bottomRight
                                        : Alignment.bottomLeft,
                                    child: AnimatedSize(
                                      duration: FluffyThemes.animationDuration,
                                      curve: FluffyThemes.animationCurve,
                                      child: showReactionPicker
                                          ? Padding(
                                              padding: const EdgeInsets.all(
                                                4.0,
                                              ),
                                              child: Material(
                                                elevation: 4,
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      AppConfig.borderRadius,
                                                    ),
                                                shadowColor: theme
                                                    .colorScheme
                                                    .surface
                                                    .withAlpha(128),
                                                child: SingleChildScrollView(
                                                  scrollDirection:
                                                      Axis.horizontal,
                                                  child: Row(
                                                    mainAxisSize: .min,
                                                    children: [
                                                      ...AppConfig.defaultReactions.map(
                                                        (emoji) => IconButton(
                                                          padding:
                                                              EdgeInsets.zero,
                                                          icon: Center(
                                                            child: Opacity(
                                                              opacity:
                                                                  sentReactions
                                                                      .contains(
                                                                        emoji,
                                                                      )
                                                                  ? 0.33
                                                                  : 1,
                                                              child: Text(
                                                                emoji,
                                                                style:
                                                                    const TextStyle(
                                                                      fontSize:
                                                                          20,
                                                                    ),
                                                                textAlign:
                                                                    TextAlign
                                                                        .center,
                                                              ),
                                                            ),
                                                          ),
                                                          onPressed:
                                                              sentReactions
                                                                  .contains(
                                                                    emoji,
                                                                  )
                                                              ? null
                                                              : () {
                                                                  onSelect(
                                                                    event,
                                                                  );
                                                                  event.room
                                                                      .sendReaction(
                                                                        event
                                                                            .eventId,
                                                                        emoji,
                                                                      );
                                                                },
                                                        ),
                                                      ),
                                                      IconButton(
                                                        icon: const Icon(
                                                          Icons
                                                              .add_reaction_outlined,
                                                        ),
                                                        tooltip: L10n.of(
                                                          context,
                                                        ).customReaction,
                                                        onPressed: () async {
                                                          final emoji = await showAdaptiveBottomSheet<String>(
                                                            context: context,
                                                            builder: (context) => Scaffold(
                                                              appBar: AppBar(
                                                                title: Text(
                                                                  L10n.of(
                                                                    context,
                                                                  ).customReaction,
                                                                ),
                                                                leading: CloseButton(
                                                                  onPressed: () =>
                                                                      Navigator.of(
                                                                        context,
                                                                      ).pop(
                                                                        null,
                                                                      ),
                                                                ),
                                                              ),
                                                              body: SizedBox(
                                                                height: double
                                                                    .infinity,
                                                                child: DefaultTabController(
                                                                  length: 2,
                                                                  child: Column(
                                                                    children: [
                                                                      TabBar(
                                                                        tabs: [
                                                                          Tab(
                                                                            text: L10n.of(
                                                                              context,
                                                                            ).emojis,
                                                                          ),
                                                                          Tab(
                                                                            text: L10n.of(
                                                                              context,
                                                                            ).stickers,
                                                                          ),
                                                                        ],
                                                                      ),
                                                                      Expanded(
                                                                        child: TabBarView(
                                                                          children: [
                                                                            EmojiPicker(
                                                                              onEmojiSelected:
                                                                                  (
                                                                                    _,
                                                                                    emoji,
                                                                                  ) =>
                                                                                      Navigator.of(
                                                                                        context,
                                                                                      ).pop(
                                                                                        emoji.emoji,
                                                                                      ),
                                                                              config: Config(
                                                                                locale: Localizations.localeOf(
                                                                                  context,
                                                                                ),
                                                                                emojiViewConfig: const EmojiViewConfig(
                                                                                  backgroundColor: Colors.transparent,
                                                                                ),
                                                                                bottomActionBarConfig: const BottomActionBarConfig(
                                                                                  enabled: false,
                                                                                ),
                                                                                categoryViewConfig: CategoryViewConfig(
                                                                                  initCategory: Category.SMILEYS,
                                                                                  backspaceColor: theme.colorScheme.primary,
                                                                                  iconColor: theme.colorScheme.primary.withAlpha(
                                                                                    128,
                                                                                  ),
                                                                                  iconColorSelected: theme.colorScheme.primary,
                                                                                  indicatorColor: theme.colorScheme.primary,
                                                                                  backgroundColor: theme.colorScheme.surface,
                                                                                ),
                                                                                skinToneConfig: SkinToneConfig(
                                                                                  dialogBackgroundColor: Color.lerp(
                                                                                    theme.colorScheme.surface,
                                                                                    theme.colorScheme.primaryContainer,
                                                                                    0.75,
                                                                                  )!,
                                                                                  indicatorColor: theme.colorScheme.onSurface,
                                                                                ),
                                                                              ),
                                                                            ),
                                                                            StickerPickerDialog(
                                                                              room: event.room,
                                                                              usage: ImagePackUsage.emoticon,
                                                                              onSelected:
                                                                                  (
                                                                                    sticker,
                                                                                  ) =>
                                                                                      Navigator.of(
                                                                                        context,
                                                                                      ).pop(
                                                                                        sticker.url.toString(),
                                                                                      ),
                                                                            ),
                                                                          ],
                                                                        ),
                                                                      ),
                                                                    ],
                                                                  ),
                                                                ),
                                                              ),
                                                            ),
                                                          );
                                                          if (emoji == null) {
                                                            return;
                                                          }
                                                          if (sentReactions
                                                              .contains(
                                                                emoji,
                                                              )) {
                                                            return;
                                                          }
                                                          onSelect(event);

                                                          await event.room
                                                              .sendReaction(
                                                                event.eventId,
                                                                emoji,
                                                              );
                                                        },
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            )
                                          : const SizedBox.shrink(),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (enterThread != null)
                      AnimatedSize(
                        duration: FluffyThemes.animationDuration,
                        curve: FluffyThemes.animationCurve,
                        alignment: Alignment.bottomCenter,
                        child: threadChildren.isEmpty
                            ? const SizedBox.shrink()
                            : Padding(
                                padding: const EdgeInsets.only(
                                  top: 2.0,
                                  bottom: 8.0,
                                  left: avatarSize + 8,
                                ),
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: bubbleMaxWidth,
                                  ),
                                  child: TextButton.icon(
                                    style: TextButton.styleFrom(
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      foregroundColor: theme
                                          .colorScheme
                                          .onSecondaryContainer,
                                      backgroundColor:
                                          theme.colorScheme.secondaryContainer,
                                    ),
                                    onPressed: () => enterThread(event.eventId),
                                    icon: const Icon(Icons.message),
                                    label: Text(
                                      '${L10n.of(context).countReplies(threadChildren.length)} | ${threadChildren.first.calcLocalizedBodyFallback(MatrixLocals(L10n.of(context)), withSenderNamePrefix: true)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ),
                      ),
                    if (displayReadMarker)
                      Row(
                        children: [
                          Expanded(
                            child: Divider(
                              color: theme.colorScheme.surfaceContainerHighest,
                            ),
                          ),
                          Container(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 16.0,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                AppConfig.borderRadius / 3,
                              ),
                              color: theme.colorScheme.surface.withAlpha(128),
                            ),
                            child: Text(
                              L10n.of(context).readUpToHere,
                              style: TextStyle(fontSize: 11),
                            ),
                          ),
                          Expanded(
                            child: Divider(
                              color: theme.colorScheme.surfaceContainerHighest,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MessageHoverActions extends StatefulWidget {
  final bool enabled;
  final bool canEdit;
  final bool canDelete;
  final VoidCallback onReact;
  final VoidCallback onReply;
  final VoidCallback onCopy;
  final VoidCallback? onThread;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback onMore;
  final Widget child;

  const _MessageHoverActions({
    required this.enabled,
    required this.canEdit,
    required this.canDelete,
    required this.onReact,
    required this.onReply,
    required this.onCopy,
    required this.onMore,
    required this.child,
    this.onThread,
    this.onEdit,
    this.onDelete,
  });

  @override
  State<_MessageHoverActions> createState() => _MessageHoverActionsState();
}

class _MessageHoverActionsState extends State<_MessageHoverActions> {
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  Timer? _hideTimer;
  bool _hoveringMessage = false;
  bool _hoveringBar = false;
  bool _copied = false;

  @override
  void didUpdateWidget(covariant _MessageHoverActions oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled) {
      _removeOverlay();
    } else if (_overlayEntry != null) {
      _overlayEntry!.markNeedsBuild();
    }
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _removeOverlay();
    super.dispose();
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(milliseconds: 110), () {
      if (!_hoveringMessage && !_hoveringBar) {
        _removeOverlay();
      }
    });
  }

  void _showOverlay() {
    if (!widget.enabled || !mounted) return;
    _hideTimer?.cancel();
    if (_overlayEntry != null) {
      _overlayEntry!.markNeedsBuild();
      return;
    }
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;
    _overlayEntry = OverlayEntry(builder: _buildOverlayBar);
    overlay.insert(_overlayEntry!);
  }

  void _removeOverlay() {
    _hideTimer?.cancel();
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _handleCopy() {
    widget.onCopy();
    if (!mounted) return;
    _copied = true;
    _overlayEntry?.markNeedsBuild();
    Future<void>.delayed(const Duration(milliseconds: 1400), () {
      if (mounted) {
        _copied = false;
        _overlayEntry?.markNeedsBuild();
      }
    });
  }

  Future<void> _showContextMenu(Offset globalPos) async {
    if (!widget.enabled) return;
    _removeOverlay();
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (overlay == null) return;
    final theme = Theme.of(context);
    final selected = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromLTWH(globalPos.dx, globalPos.dy, 0, 0),
        Offset.zero & overlay.size,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      items: [
        const PopupMenuItem(
          value: 'reply',
          child: Row(
            children: [
              Icon(Icons.reply_rounded, size: 18),
              SizedBox(width: 10),
              Text('Responder'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'copy',
          child: Row(
            children: [
              Icon(Icons.copy_rounded, size: 18),
              SizedBox(width: 10),
              Text('Copiar texto'),
            ],
          ),
        ),
        if (widget.onThread != null)
          const PopupMenuItem(
            value: 'thread',
            child: Row(
              children: [
                Icon(Icons.forum_outlined, size: 18),
                SizedBox(width: 10),
                Text('Responder no tópico'),
              ],
            ),
          ),
        if (widget.canEdit && widget.onEdit != null)
          const PopupMenuItem(
            value: 'edit',
            child: Row(
              children: [
                Icon(Icons.edit_outlined, size: 18),
                SizedBox(width: 10),
                Text('Editar'),
              ],
            ),
          ),
        if (widget.canDelete && widget.onDelete != null)
          PopupMenuItem(
            value: 'delete',
            child: Row(
              children: [
                Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(width: 10),
                Text(
                  'Excluir',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ],
            ),
          ),
        const PopupMenuItem(
          value: 'more',
          child: Row(
            children: [
              Icon(Icons.more_horiz_rounded, size: 18),
              SizedBox(width: 10),
              Text('Mais opções'),
            ],
          ),
        ),
      ],
    );
    if (!mounted || selected == null) return;
    switch (selected) {
      case 'reply':
        widget.onReply();
      case 'copy':
        _handleCopy();
      case 'thread':
        widget.onThread?.call();
      case 'edit':
        widget.onEdit?.call();
      case 'delete':
        widget.onDelete?.call();
      case 'more':
        widget.onMore();
    }
  }

  Widget _buildOverlayBar(BuildContext overlayContext) {
    if (!mounted || !widget.enabled) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final barBg = isDark
        ? NeuramaPalette.jacarandaCard
        : NeuramaPalette.pureWhite;
    final barBorder = isDark
        ? NeuramaPalette.violetDarkBorder
        : NeuramaPalette.violetBorder;
    final iconColor = isDark
        ? NeuramaPalette.paperWhite
        : NeuramaPalette.jacaranda;

    return Positioned(
      left: 0,
      top: 0,
      child: CompositedTransformFollower(
        link: _layerLink,
        showWhenUnlinked: false,
        targetAnchor: Alignment.topRight,
        followerAnchor: Alignment.bottomRight,
        offset: const Offset(-12, 4),
        child: MouseRegion(
          onEnter: (_) {
            _hoveringBar = true;
            _hideTimer?.cancel();
          },
          onExit: (_) {
            _hoveringBar = false;
            _scheduleHide();
          },
          child: Material(
            color: barBg,
            elevation: 0,
            borderRadius: BorderRadius.circular(11),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              decoration: BoxDecoration(
                color: barBg,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: barBorder, width: 1),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.40 : 0.14),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _HoverActionIcon(
                    icon: Icons.add_reaction_outlined,
                    tooltip: 'Reagir',
                    color: iconColor,
                    onTap: () {
                      _removeOverlay();
                      widget.onReact();
                    },
                  ),
                  _HoverActionIcon(
                    icon: Icons.reply_rounded,
                    tooltip: 'Responder',
                    color: iconColor,
                    onTap: () {
                      _removeOverlay();
                      widget.onReply();
                    },
                  ),
                  _HoverActionIcon(
                    icon: _copied ? Icons.check_rounded : Icons.copy_rounded,
                    tooltip: _copied ? 'Copiado!' : 'Copiar',
                    color: _copied ? NeuramaPalette.violet : iconColor,
                    onTap: _handleCopy,
                  ),
                  if (widget.onThread != null)
                    _HoverActionIcon(
                      icon: Icons.forum_outlined,
                      tooltip: 'Responder no tópico',
                      color: iconColor,
                      onTap: () {
                        _removeOverlay();
                        widget.onThread!();
                      },
                    ),
                  if (widget.canEdit && widget.onEdit != null)
                    _HoverActionIcon(
                      icon: Icons.edit_outlined,
                      tooltip: 'Editar',
                      color: iconColor,
                      onTap: () {
                        _removeOverlay();
                        widget.onEdit!();
                      },
                    ),
                  if (widget.canDelete && widget.onDelete != null)
                    _HoverActionIcon(
                      icon: Icons.delete_outline_rounded,
                      tooltip: 'Excluir',
                      color: theme.colorScheme.error,
                      onTap: () {
                        _removeOverlay();
                        widget.onDelete!();
                      },
                    ),
                  _HoverActionIcon(
                    icon: Icons.more_horiz_rounded,
                    tooltip: 'Mais opções',
                    color: iconColor,
                    onTap: () {
                      _removeOverlay();
                      widget.onMore();
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onSecondaryTapUp: (details) => _showContextMenu(details.globalPosition),
      child: MouseRegion(
        onEnter: (_) {
          _hoveringMessage = true;
          _showOverlay();
        },
        onExit: (_) {
          _hoveringMessage = false;
          _scheduleHide();
        },
        child: CompositedTransformTarget(link: _layerLink, child: widget.child),
      ),
    );
  }
}

class _HoverActionIcon extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onTap;

  const _HoverActionIcon({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onTap,
  });

  @override
  State<_HoverActionIcon> createState() => _HoverActionIconState();
}

class _HoverActionIconState extends State<_HoverActionIcon> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Tooltip(
      message: widget.tooltip,
      waitDuration: const Duration(milliseconds: 350),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: 30,
            height: 28,
            decoration: BoxDecoration(
              color: _hovered
                  ? (isDark
                        ? NeuramaPalette.violet.withValues(alpha: 0.28)
                        : NeuramaPalette.violetSoft)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              widget.icon,
              size: 16,
              color: _hovered ? NeuramaPalette.violet : widget.color,
            ),
          ),
        ),
      ),
    );
  }
}

class BubbleBackground extends StatelessWidget {
  const BubbleBackground({
    super.key,
    required this.scrollController,
    required this.colors,
    required this.ignore,
    required this.child,
  });

  final ScrollController scrollController;
  final List<Color> colors;
  final bool ignore;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (ignore) return child;
    return CustomPaint(
      painter: BubblePainter(
        repaint: scrollController,
        colors: colors,
        context: context,
      ),
      child: child,
    );
  }
}

class BubblePainter extends CustomPainter {
  BubblePainter({
    required this.context,
    required this.colors,
    required super.repaint,
  });

  final BuildContext context;
  final List<Color> colors;
  ScrollableState? _scrollable;

  @override
  void paint(Canvas canvas, Size size) {
    final scrollable = _scrollable ??= Scrollable.of(context);
    final scrollableBox = scrollable.context.findRenderObject() as RenderBox;
    final scrollableRect = Offset.zero & scrollableBox.size;
    final bubbleBox = context.findRenderObject() as RenderBox;

    final origin = bubbleBox.localToGlobal(
      Offset.zero,
      ancestor: scrollableBox,
    );
    final paint = Paint()
      ..shader = ui.Gradient.linear(
        scrollableRect.topCenter,
        scrollableRect.bottomCenter,
        colors,
        [0.0, 1.0],
        TileMode.clamp,
        Matrix4.translationValues(-origin.dx, -origin.dy, 0.0).storage,
      );
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(BubblePainter oldDelegate) {
    final scrollable = Scrollable.of(context);
    final oldScrollable = _scrollable;
    _scrollable = scrollable;
    return scrollable.position != oldScrollable?.position;
  }
}

class _AnimateIn extends StatefulWidget {
  final bool animateIn;
  final Widget child;
  const _AnimateIn({required this.animateIn, required this.child, super.key});

  @override
  State<_AnimateIn> createState() => __AnimateInState();
}

class __AnimateInState extends State<_AnimateIn> {
  bool _animationFinished = false;

  @override
  Widget build(BuildContext context) {
    if (!widget.animateIn) return widget.child;
    if (!_animationFinished) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        setState(() {
          _animationFinished = true;
        });
      });
    }

    return AnimatedSize(
      duration: FluffyThemes.animationDuration,
      curve: FluffyThemes.animationCurve,
      child: _animationFinished ? widget.child : const SizedBox.shrink(),
    );
  }
}
