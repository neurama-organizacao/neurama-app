// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/chat/chat.dart';
import 'package:fluffychat/utils/matrix_sdk_extensions/matrix_locals.dart';
import 'package:fluffychat/utils/stream_extension.dart';
import 'package:fluffychat/widgets/adaptive_dialogs/show_ok_cancel_alert_dialog.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/future_loading_dialog.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';

/// Painel lateral de informações da sala/contato no estilo do Element,
/// adaptado à identidade visual Neurama.
class RoomInfoPanel extends StatefulWidget {
  final ChatController controller;
  final VoidCallback onClose;
  final bool closeOnNavigate;

  const RoomInfoPanel({
    required this.controller,
    required this.onClose,
    this.closeOnNavigate = false,
    super.key,
  });

  @override
  State<RoomInfoPanel> createState() => _RoomInfoPanelState();
}

class _RoomInfoPanelState extends State<RoomInfoPanel> {
  bool _togglingFavourite = false;
  bool _togglingMute = false;

  Room get _room => widget.controller.room;

  void _navigate(VoidCallback action) {
    if (widget.closeOnNavigate) {
      widget.onClose();
    }
    action();
  }

  Future<void> _toggleFavourite(bool nextValue) async {
    if (_togglingFavourite) return;
    setState(() => _togglingFavourite = true);
    try {
      await _room.setFavourite(nextValue);
    } finally {
      if (mounted) setState(() => _togglingFavourite = false);
    }
  }

  Future<void> _toggleMute() async {
    if (_togglingMute) return;
    setState(() => _togglingMute = true);
    try {
      final isMuted = _room.pushRuleState != PushRuleState.notify;
      await _room.setPushRuleState(
        isMuted ? PushRuleState.notify : PushRuleState.mentionsOnly,
      );
    } finally {
      if (mounted) setState(() => _togglingMute = false);
    }
  }

  Future<void> _copyRoomLink(BuildContext context, bool isPt) async {
    final target = _room.canonicalAlias.isNotEmpty
        ? _room.canonicalAlias
        : _room.id;
    final link = 'https://matrix.to/#/$target';
    await Clipboard.setData(ClipboardData(text: link));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isPt
              ? 'Link da sala copiado para a área de transferência'
              : L10n.of(context).copiedToClipboard,
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _leaveRoom(BuildContext context) async {
    final l10n = L10n.of(context);
    final router = GoRouter.of(context);
    final confirmed = await showOkCancelAlertDialog(
      context: context,
      title: l10n.areYouSure,
      message: l10n.archiveRoomDescription,
      okLabel: l10n.leave,
      cancelLabel: l10n.cancel,
      isDestructive: true,
    );
    if (confirmed != OkCancelResult.ok || !context.mounted) return;
    final result = await showFutureLoadingDialog(
      context: context,
      future: () => _room.leave(),
    );
    if (result.error == null && context.mounted) {
      if (widget.closeOnNavigate) {
        widget.onClose();
      }
      router.go('/rooms');
    }
  }

  void _showPinnedMessages(BuildContext context, bool isPt) {
    final pinnedIds = _room.pinnedEventIds;
    if (pinnedIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isPt
                ? 'Nenhuma mensagem fixada nesta conversa'
                : 'No pinned messages in this chat',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }
    if (widget.closeOnNavigate) {
      widget.onClose();
    }
    widget.controller.scrollToEventId(pinnedIds.last);
  }

  String _historyVisibilityLabel(HistoryVisibility? visibility, bool isPt) {
    return switch (visibility) {
      HistoryVisibility.worldReadable =>
        isPt ? 'Histórico público' : 'Anyone can see history',
      HistoryVisibility.shared =>
        isPt ? 'Histórico visível a membros' : 'Members can see history',
      HistoryVisibility.invited =>
        isPt ? 'Visível a partir do convite' : 'Visible since invited',
      HistoryVisibility.joined =>
        isPt
            ? 'Novos membros não veem o histórico'
            : "New members don't see history",
      null => isPt ? 'Histórico padrão' : 'Default history visibility',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isPt = Localizations.localeOf(context).languageCode == 'pt';
    final l10n = L10n.of(context);

    return StreamBuilder(
      stream: _room.client.onSync.stream
          .where((s) => s.hasRoomUpdate)
          .rateLimit(const Duration(milliseconds: 500)),
      builder: (context, _) {
        final displayName = _room.getLocalizedDisplayname(MatrixLocals(l10n));
        final topic = _room.topic.trim();
        final isEncrypted = _room.encrypted;
        final isFavourite = _room.isFavourite;
        final isMuted = _room.pushRuleState != PushRuleState.notify;
        final pinnedCount = _room.pinnedEventIds.length;
        final memberCount =
            _room.summary.mJoinedMemberCount ?? _room.getParticipants().length;

        final encryptedBg = isEncrypted
            ? (isDark ? const Color(0xFF143526) : const Color(0xFFE3F5EC))
            : theme.colorScheme.surfaceContainerHighest;
        final encryptedFg = isEncrypted
            ? (isDark ? const Color(0xFF6CE5A6) : const Color(0xFF0E6B40))
            : theme.colorScheme.onSurfaceVariant;

        final historyBg = isDark
            ? theme.colorScheme.primaryContainer.withAlpha(90)
            : const Color(0xFFEAE8FF);
        final historyFg = isDark
            ? theme.colorScheme.primary
            : const Color(0xFF4725B8);

        return Material(
          color: theme.colorScheme.surface,
          child: SafeArea(
            left: false,
            child: Column(
              children: [
                // Top bar: Search pill + Close button (Element style)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 8, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(99),
                          onTap: () => _navigate(
                            () => context.go('/rooms/${_room.id}/search'),
                          ),
                          child: Container(
                            height: 38,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest
                                  .withAlpha(isDark ? 120 : 140),
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                color: theme.dividerColor.withAlpha(110),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.search_rounded,
                                  size: 18,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    isPt
                                        ? 'Pesquisar mensagens...'
                                        : '${l10n.search}...',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        tooltip: l10n.close,
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: widget.onClose,
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: theme.dividerColor),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    children: [
                      // Centered Avatar + Room Name + Badges
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          children: [
                            Avatar(
                              mxContent: _room.avatar,
                              name: displayName,
                              size: 76,
                              presenceUserId: _room.directChatMatrixID,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              displayName,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                                fontSize: 19,
                              ),
                            ),
                            if (topic.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                topic,
                                textAlign: TextAlign.center,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              alignment: WrapAlignment.center,
                              children: [
                                InkWell(
                                  borderRadius: BorderRadius.circular(99),
                                  onTap: () => _navigate(
                                    () => context.go(
                                      '/rooms/${_room.id}/encryption',
                                    ),
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: encryptedBg,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          isEncrypted
                                              ? Icons.lock_rounded
                                              : Icons.lock_open_rounded,
                                          size: 13,
                                          color: encryptedFg,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          isEncrypted
                                              ? (isPt
                                                    ? 'Criptografada'
                                                    : 'Encrypted')
                                              : (isPt
                                                    ? 'Sem criptografia'
                                                    : 'Not encrypted'),
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: encryptedFg,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                if (!_room.isDirectChat)
                                  InkWell(
                                    borderRadius: BorderRadius.circular(99),
                                    onTap: () => _navigate(
                                      () => context.go(
                                        '/rooms/${_room.id}/details/access',
                                      ),
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: historyBg,
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            _room.historyVisibility ==
                                                    HistoryVisibility.joined
                                                ? Icons.visibility_off_outlined
                                                : Icons.visibility_outlined,
                                            size: 13,
                                            color: historyFg,
                                          ),
                                          const SizedBox(width: 5),
                                          Flexible(
                                            child: Text(
                                              _historyVisibilityLabel(
                                                _room.historyVisibility,
                                                isPt,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                                color: historyFg,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Divider(height: 1, color: theme.dividerColor),

                      // Quick Actions: Favourite + Invite
                      ListTile(
                        dense: true,
                        leading: Icon(
                          isFavourite
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: isFavourite
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                        title: Text(isPt ? 'Favoritar' : 'Favourite'),
                        trailing: Transform.scale(
                          scale: 0.85,
                          child: Switch.adaptive(
                            value: isFavourite,
                            onChanged: _togglingFavourite
                                ? null
                                : _toggleFavourite,
                          ),
                        ),
                        onTap: _togglingFavourite
                            ? null
                            : () => _toggleFavourite(!isFavourite),
                      ),
                      if (_room.canInvite)
                        ListTile(
                          dense: true,
                          leading: Icon(
                            Icons.person_add_alt_1_outlined,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          title: Text(isPt ? 'Convidar' : l10n.inviteContact),
                          onTap: () => _navigate(
                            () => context.push('/rooms/${_room.id}/invite'),
                          ),
                        ),
                      Divider(height: 12, color: theme.dividerColor),

                      // Room Sections: People, Pinned, Files, Notifications
                      ListTile(
                        dense: true,
                        leading: Icon(
                          Icons.people_outline_rounded,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        title: Text(isPt ? 'Pessoas' : 'People'),
                        trailing: Text(
                          '$memberCount',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onTap: () => _navigate(
                          () =>
                              context.go('/rooms/${_room.id}/details/members'),
                        ),
                      ),
                      ListTile(
                        dense: true,
                        leading: Icon(
                          Icons.push_pin_outlined,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        title: Text(
                          isPt ? 'Mensagens fixadas' : 'Pinned messages',
                        ),
                        trailing: Text(
                          '$pinnedCount',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onTap: () => _showPinnedMessages(context, isPt),
                      ),
                      ListTile(
                        dense: true,
                        leading: Icon(
                          Icons.folder_open_outlined,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        title: Text(isPt ? 'Arquivos e mídia' : 'Files'),
                        onTap: () => _navigate(
                          () => context.go('/rooms/${_room.id}/search'),
                        ),
                      ),
                      ListTile(
                        dense: true,
                        leading: Icon(
                          isMuted
                              ? Icons.notifications_off_outlined
                              : Icons.notifications_outlined,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        title: Text(isPt ? 'Notificações' : l10n.notifications),
                        trailing: Text(
                          isMuted
                              ? (isPt ? 'Silenciada' : 'Muted')
                              : (isPt ? 'Ativas' : 'On'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        onTap: _togglingMute ? null : _toggleMute,
                      ),
                      Divider(height: 12, color: theme.dividerColor),

                      // Utilities: Copy link, Full Settings, Leave
                      ListTile(
                        dense: true,
                        leading: Icon(
                          Icons.link_rounded,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        title: Text(isPt ? 'Copiar link' : 'Copy link'),
                        onTap: () => _copyRoomLink(context, isPt),
                      ),
                      ListTile(
                        dense: true,
                        leading: Icon(
                          Icons.settings_outlined,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        title: Text(l10n.settings),
                        onTap: () => _navigate(
                          () => context.go('/rooms/${_room.id}/details'),
                        ),
                      ),
                      ListTile(
                        dense: true,
                        leading: Icon(
                          Icons.logout_rounded,
                          color: theme.colorScheme.error,
                        ),
                        title: Text(
                          l10n.leave,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                        onTap: () => _leaveRoom(context),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
