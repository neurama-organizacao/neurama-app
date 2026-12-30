// SPDX-FileCopyrightText: 2019-Present Christian Kußowski
// SPDX-FileCopyrightText: 2019-Present Contributors to FluffyChat
// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:math' show min;

import 'package:fluffychat/config/app_config.dart';
import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/pages/chat/chat.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/neu_bot.dart';
import 'package:fluffychat/widgets/typing_animation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';

class TypingIndicators extends StatelessWidget {
  final ChatController controller;
  const TypingIndicators(this.controller, {super.key});

  @override
  Widget build(BuildContext context) {
    const avatarSize = Avatar.defaultSize / 2;

    return StreamBuilder<Object>(
      stream: controller.room.client.onSync.stream.where(
        (syncUpdate) =>
            syncUpdate.rooms?.join?[controller.room.id]?.ephemeral?.any(
              (ephemeral) => ephemeral.type == 'm.typing',
            ) ??
            false,
      ),
      builder: (context, _) {
        final typingUsers = controller.room.typingUsers
          ..removeWhere((u) => u.stateKey == Matrix.of(context).client.userID);

        return Container(
          width: double.infinity,
          alignment: Alignment.center,
          child: AnimatedContainer(
            constraints: const BoxConstraints(
              maxWidth: FluffyThemes.maxTimelineWidth,
            ),
            height: typingUsers.isEmpty ? 0 : avatarSize + 14,
            duration: FluffyThemes.animationDuration,
            curve: FluffyThemes.animationCurve,
            alignment: Alignment.topLeft,
            clipBehavior: Clip.hardEdge,
            decoration: const BoxDecoration(),
            padding: const EdgeInsets.symmetric(
              horizontal: 14.0,
              vertical: 4.0,
            ),
            child: typingUsers.isEmpty
                ? const SizedBox.shrink()
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TypingBubble(
                        users: typingUsers,
                        client: controller.room.client,
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}

/// Balão com as fotos de quem está digitando, o Neu e os três pontinhos.
/// Espera uma lista não vazia.
class TypingBubble extends StatelessWidget {
  final List<User> users;
  final Client client;

  const TypingBubble({required this.users, required this.client, super.key});

  static const int _maxCircles = 3;
  static const double _circleSize = 22;
  static const double _circleStep = 17;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Ordem fixa, para as fotos não trocarem de lugar a cada evento.
    final sortedUsers = [...users]..sort((a, b) => a.id.compareTo(b.id));
    final hasCounter = sortedUsers.length > _maxCircles;
    final visibleUsers = sortedUsers
        .take(hasCounter ? _maxCircles - 1 : _maxCircles)
        .toList();
    final hiddenCount = sortedUsers.length - visibleUsers.length;
    final circleCount = visibleUsers.length + (hasCounter ? 1 : 0);
    final circleBorder = CircleBorder(
      side: BorderSide(color: theme.colorScheme.outline),
    );

    return Material(
      color: theme.colorScheme.secondaryContainer,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(
          Radius.circular(AppConfig.borderRadius),
        ),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: _circleSize + _circleStep * (circleCount - 1),
              height: _circleSize,
              child: Stack(
                children: [
                  for (final (index, user) in visibleUsers.indexed)
                    PositionedDirectional(
                      start: _circleStep * index,
                      child: Avatar(
                        mxContent: user.avatarUrl,
                        name: user.calcDisplayname(),
                        size: _circleSize,
                        client: client,
                        shapeBorder: circleBorder,
                      ),
                    ),
                  if (hasCounter)
                    PositionedDirectional(
                      start: _circleStep * visibleUsers.length,
                      width: _circleSize,
                      height: _circleSize,
                      child: Material(
                        color: theme.colorScheme.surfaceContainerHighest,
                        shape: circleBorder,
                        child: Padding(
                          padding: const EdgeInsets.all(3),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '+${min(hiddenCount, 99)}',
                              style: TextStyle(
                                color: theme.colorScheme.onSurface,
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 7),
            const NeuBot(state: NeuBotState.pensando, size: 22),
            const SizedBox(width: 7),
            const TypingAnimation(size: 6.5),
          ],
        ),
      ),
    );
  }
}
