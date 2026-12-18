// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:math' as math;

import 'package:fluffychat/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

class ChatAttachmentAction<T> {
  final T value;
  final IconData icon;
  final String label;

  const ChatAttachmentAction({
    required this.value,
    required this.icon,
    required this.label,
  });
}

class ChatAttachmentButton<T> extends StatefulWidget {
  final List<ChatAttachmentAction<T>> actions;
  final ValueChanged<T> onSelected;

  const ChatAttachmentButton({
    required this.actions,
    required this.onSelected,
    super.key,
  });

  @override
  State<ChatAttachmentButton<T>> createState() =>
      _ChatAttachmentButtonState<T>();
}

class _ChatAttachmentButtonState<T> extends State<ChatAttachmentButton<T>> {
  bool _isOpen = false;

  Future<void> _open() async {
    if (_isOpen) return;
    final button = context.findRenderObject()! as RenderBox;
    final overlay =
        Overlay.of(context, rootOverlay: true).context.findRenderObject()!
            as RenderBox;
    final anchor =
        button.localToGlobal(Offset.zero, ancestor: overlay) & button.size;
    final isCompact = MediaQuery.sizeOf(context).width < 600;
    final direction = Directionality.of(context);
    if (isCompact) FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _isOpen = true);
    try {
      final T? selection;
      if (isCompact) {
        selection = await showModalBottomSheet<T>(
          context: context,
          useRootNavigator: true,
          useSafeArea: true,
          isScrollControlled: true,
          showDragHandle: true,
          backgroundColor: Theme.of(context).colorScheme.surface,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          clipBehavior: Clip.antiAlias,
          builder: (context) => SafeArea(
            top: false,
            child: _AttachmentPanel(actions: widget.actions),
          ),
        );
      } else {
        selection = await showDialog<T>(
          context: context,
          useRootNavigator: true,
          useSafeArea: false,
          barrierColor: Colors.transparent,
          builder: (context) => CustomSingleChildLayout(
            delegate: _AttachmentPositionDelegate(
              anchor: anchor,
              direction: direction,
              safePadding: MediaQuery.paddingOf(context),
            ),
            child: Material(
              color: Theme.of(context).colorScheme.surface,
              elevation: 8,
              shadowColor: Theme.of(
                context,
              ).colorScheme.shadow.withValues(alpha: 0.14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: _AttachmentPanel(actions: widget.actions),
            ),
          ),
        );
      }
      if (mounted && selection != null) widget.onSelected(selection);
    } finally {
      if (mounted) setState(() => _isOpen = false);
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: L10n.of(context).attachmentMenuTitle,
    color: Theme.of(context).colorScheme.primary,
    onPressed: _open,
    icon: AnimatedRotation(
      turns: _isOpen ? 0.125 : 0,
      duration: const Duration(milliseconds: 180),
      child: const Icon(Icons.add_circle_outline),
    ),
  );
}

class _AttachmentPanel<T> extends StatelessWidget {
  final List<ChatAttachmentAction<T>> actions;

  const _AttachmentPanel({required this.actions});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final labelHeight = MediaQuery.textScalerOf(context).scale(13);
    return SingleChildScrollView(
      key: const ValueKey('chat-attachment-panel'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      L10n.of(context).attachmentMenuTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: L10n.of(context).close,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, size: 20),
                  color: colors.onSurfaceVariant,
                ),
              ],
            ),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              primary: false,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: labelHeight > 19.5 ? 2 : 3,
                mainAxisExtent: 82 + labelHeight * 2.6,
                crossAxisSpacing: 8,
                mainAxisSpacing: 6,
              ),
              itemCount: actions.length,
              itemBuilder: (context, index) =>
                  _AttachmentTile(action: actions[index]),
            ),
          ],
        ),
      ),
    );
  }
}

class _AttachmentTile<T> extends StatelessWidget {
  final ChatAttachmentAction<T> action;

  const _AttachmentTile({required this.action});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.of(context).pop(action.value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(action.icon, color: colors.primary, size: 25),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: Text(
                  action.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 13,
                    height: 1.25,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AttachmentPositionDelegate extends SingleChildLayoutDelegate {
  final Rect anchor;
  final TextDirection direction;
  final EdgeInsets safePadding;

  _AttachmentPositionDelegate({
    required this.anchor,
    required this.direction,
    required this.safePadding,
  });

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
        minWidth: math.min(348, math.max(0, constraints.maxWidth - 32)),
        maxWidth: math.min(348, math.max(0, constraints.maxWidth - 32)),
        maxHeight: math.max(
          0,
          constraints.maxHeight - safePadding.vertical - 32,
        ),
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final minX = safePadding.left + 16;
    final maxX = math.max(
      minX,
      size.width - childSize.width - safePadding.right - 16,
    );
    final minY = safePadding.top + 16;
    final maxY = math.max(
      minY,
      size.height - childSize.height - safePadding.bottom - 16,
    );
    final x = direction == TextDirection.rtl
        ? anchor.right - childSize.width
        : anchor.left;
    final above = anchor.top - childSize.height - 12;
    final y = above >= minY ? above : anchor.bottom + 12;
    return Offset(x.clamp(minX, maxX), y.clamp(minY, maxY));
  }

  @override
  bool shouldRelayout(_AttachmentPositionDelegate oldDelegate) =>
      oldDelegate.anchor != anchor ||
      oldDelegate.direction != direction ||
      oldDelegate.safePadding != safePadding;
}
