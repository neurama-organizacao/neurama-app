// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:math' as math;

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/pages/chat/typing_indicators.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Até esta distância do fim, a conversa conta como "no fim".
const double chatEndThreshold = 24;

/// Sliver no fim da conversa, com a altura do balão "digitando". No fim, a
/// última mensagem sobe junto com o balão. Mais acima, o texto não se mexe.
class TypingSpacer extends StatelessWidget {
  /// Chamado depois do layout do último quadro de cada animação.
  final VoidCallback onSettled;

  const TypingSpacer({required this.onSettled, super.key});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: TypingScope.heightOf(context)),
    duration: FluffyThemes.animationDuration,
    curve: FluffyThemes.animationCurve,
    // onEnd roda antes do layout, com o offset ainda sem a última correção.
    onEnd: () =>
        WidgetsBinding.instance.addPostFrameCallback((_) => onSettled()),
    builder: (_, extent, _) => _SliverTypingSpacer(extent: extent),
  );
}

class _SliverTypingSpacer extends LeafRenderObjectWidget {
  final double extent;

  const _SliverTypingSpacer({required this.extent});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSliverTypingSpacer(extent);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSliverTypingSpacer renderObject,
  ) => renderObject.extent = extent;
}

class _RenderSliverTypingSpacer extends RenderSliver {
  _RenderSliverTypingSpacer(this._extent);

  double _extent;
  double? _laidOutExtent;

  set extent(double value) {
    if (value == _extent) return;
    _extent = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final delta = _extent - (_laidOutExtent ?? _extent);
    // Antes do return: a correção refaz o layout, que tem que ver delta 0.
    _laidOutExtent = _extent;
    final offset = constraints.scrollOffset;
    final correction = delta > 0
        ? (offset > chatEndThreshold ? delta : 0.0)
        : math.max(delta, -offset);
    if (correction.abs() > precisionErrorTolerance) {
      geometry = SliverGeometry(scrollOffsetCorrection: correction);
      return;
    }
    geometry = SliverGeometry(
      scrollExtent: _extent,
      paintExtent: calculatePaintOffset(constraints, from: 0, to: _extent),
      maxPaintExtent: _extent,
      cacheExtent: calculateCacheOffset(constraints, from: 0, to: _extent),
    );
  }
}
