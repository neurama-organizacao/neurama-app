// SPDX-FileCopyrightText: 2019-Present Christian Kußowski
// SPDX-FileCopyrightText: 2019-Present Contributors to FluffyChat
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/config/neurama_palette.dart';
import 'package:fluffychat/config/themes.dart';
import 'package:material_ui/material_ui.dart';

class TwoColumnLayout extends StatefulWidget {
  final Widget mainView;
  final Widget sideView;
  final bool hasNavigationRail;

  const TwoColumnLayout({
    super.key,
    required this.mainView,
    required this.sideView,
    this.hasNavigationRail = true,
  });

  @override
  State<TwoColumnLayout> createState() => _TwoColumnLayoutState();
}

class _TwoColumnLayoutState extends State<TwoColumnLayout> {
  static double _savedColumnWidth = FluffyThemes.columnWidth;
  bool _hoveringDivider = false;
  bool _draggingDivider = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final railWidth = widget.hasNavigationRail
        ? FluffyThemes.navRailWidth
        : 0.0;
    const minColWidth = 240.0;
    final maxColWidth = (screenWidth - railWidth - 360.0).clamp(
      minColWidth,
      560.0,
    );
    final effectiveColWidth = _savedColumnWidth.clamp(minColWidth, maxColWidth);
    final activeHandle = _hoveringDivider || _draggingDivider;

    return ScaffoldMessenger(
      child: Scaffold(
        body: Row(
          children: [
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: const BoxDecoration(),
              width: effectiveColWidth + railWidth,
              child: widget.mainView,
            ),
            MouseRegion(
              cursor: SystemMouseCursors.resizeColumn,
              onEnter: (_) => setState(() => _hoveringDivider = true),
              onExit: (_) => setState(() => _hoveringDivider = false),
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragStart: (_) =>
                    setState(() => _draggingDivider = true),
                onHorizontalDragEnd: (_) =>
                    setState(() => _draggingDivider = false),
                onHorizontalDragCancel: () =>
                    setState(() => _draggingDivider = false),
                onHorizontalDragUpdate: (details) {
                  setState(() {
                    _savedColumnWidth = (_savedColumnWidth + details.delta.dx)
                        .clamp(minColWidth, maxColWidth);
                  });
                },
                onDoubleTap: () {
                  setState(() {
                    _savedColumnWidth = FluffyThemes.columnWidth;
                  });
                },
                child: SizedBox(
                  width: 7,
                  child: Center(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      width: activeHandle ? 2.5 : 1.0,
                      color: activeHandle
                          ? NeuramaPalette.violet
                          : theme.dividerColor,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(child: ClipRRect(child: widget.sideView)),
          ],
        ),
      ),
    );
  }
}
