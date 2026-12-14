// SPDX-FileCopyrightText: 2019-Present Christian Kußowski
// SPDX-FileCopyrightText: 2019-Present Contributors to FluffyChat
// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/date_time_extension.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';

class SeenByRow extends StatelessWidget {
  final Event event;
  const SeenByRow({super.key, required this.event});

  String _formatReceiptTime(BuildContext context, DateTime time) {
    final local = time.toLocal();
    if (local.millisecondsSinceEpoch <= 0) return '';
    return local.localizedTime(context);
  }

  String _headerText(BuildContext context, int count) {
    final isPt = Localizations.localeOf(context).languageCode == 'pt';
    if (isPt) {
      return count == 1 ? 'Visto por 1 pessoa' : 'Visto por $count pessoas';
    }
    return count == 1 ? 'Seen by 1 person' : 'Seen by $count people';
  }

  void _showSeenByDialog(BuildContext context, List<Receipt> receipts) {
    final theme = Theme.of(context);
    final l10n = L10n.of(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340, maxHeight: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.done_all_rounded,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _headerText(dialogContext, receipts.length),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.close,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () => Navigator.of(dialogContext).pop(),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: theme.dividerColor),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  itemCount: receipts.length,
                  itemBuilder: (context, index) {
                    final receipt = receipts[index];
                    final name = receipt.user.calcDisplayname();
                    final timeText = _formatReceiptTime(context, receipt.time);
                    return ListTile(
                      dense: true,
                      leading: Avatar(
                        mxContent: receipt.user.avatarUrl,
                        name: name,
                        size: 32,
                      ),
                      title: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                      subtitle: timeText.isNotEmpty
                          ? Text(
                              timeText,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            )
                          : null,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    const maxAvatars = 7;
    return StreamBuilder(
      stream: event.room.client.onSync.stream.where(
        (syncUpdate) =>
            syncUpdate.rooms?.join?[event.room.id]?.ephemeral?.any(
              (ephemeral) => ephemeral.type == 'm.receipt',
            ) ??
            false,
      ),
      builder: (context, asyncSnapshot) {
        final receipts =
            event.receipts
                .where(
                  (r) =>
                      r.user.id != event.room.client.userID &&
                      r.user.id != event.senderId,
                )
                .toList()
              ..sort((a, b) => b.time.compareTo(a.time));

        if (receipts.isEmpty) {
          return const SizedBox.shrink();
        }

        final tooltipLines = receipts
            .take(5)
            .map((r) {
              final timeText = _formatReceiptTime(context, r.time);
              final name = r.user.calcDisplayname();
              return timeText.isNotEmpty ? '$name · $timeText' : name;
            })
            .join('\n');
        final tooltipMessage =
            '${_headerText(context, receipts.length)}\n$tooltipLines'
            '${receipts.length > 5 ? '\n+${receipts.length - 5}' : ''}';

        return Container(
          width: double.infinity,
          alignment: Alignment.center,
          child: Container(
            constraints: const BoxConstraints(
              maxWidth: FluffyThemes.maxTimelineWidth,
            ),
            alignment: event.senderId == Matrix.of(context).client.userID
                ? Alignment.topRight
                : Alignment.topLeft,
            padding: const EdgeInsets.only(
              bottom: 4,
              top: 1,
              left: 12,
              right: 12,
            ),
            child: Tooltip(
              message: tooltipMessage,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _showSeenByDialog(context, receipts),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  child: Wrap(
                    spacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ...(receipts.length > maxAvatars
                              ? receipts.sublist(0, maxAvatars)
                              : receipts)
                          .map(
                            (r) => Avatar(
                              mxContent: r.user.avatarUrl,
                              name: r.user.calcDisplayname(),
                              size: 16,
                            ),
                          ),
                      if (receipts.length > maxAvatars)
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: Material(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(32),
                            child: Center(
                              child: Text(
                                '+${receipts.length - maxAvatars}',
                                style: const TextStyle(fontSize: 9),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
