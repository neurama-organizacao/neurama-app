// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/config/neurama_palette.dart';
import 'package:material_ui/material_ui.dart';

/// Geometria vetorial oficial do wordmark `neurama` (idêntica ao HUB Neurama).
abstract final class NeuramaLogoGeometry {
  static const double viewBoxWidth = 1687.41;
  static const double viewBoxHeight = 206.41;
  static const double aspectRatio = viewBoxWidth / viewBoxHeight;
  static const double isc = 235.87 / 350.9;
  static const String tagline = 'Tecnologia que amplia o potencial humano.';

  static const String pathL =
      'M350.76,206.41c-21.07,0-39.37-4.1-54.9-12.29-15.54-8.19-27.5-19.79-35.91-34.79-8.41-15-12.61-32.71-12.61-53.14s4.09-38.03,12.29-52.82c8.19-14.79,19.89-26.17,35.11-34.15,15.21-7.98,33.14-11.97,53.78-11.97s37.98,3.88,52.66,11.65c14.68,7.77,25.9,18.89,33.67,33.35,7.77,14.47,11.65,31.81,11.65,52.02v18.83h-142.67c2.34,12.34,7.45,21.65,15.32,27.93,7.87,6.28,18.3,9.41,31.28,9.41,10.42,0,18.56-1.64,24.42-4.95,5.85-3.3,10.05-8.56,12.61-15.8h58.73c-4.04,20.85-14.47,37.18-31.28,48.99-16.81,11.81-38.2,17.71-64.15,17.71ZM304.8,84.81h85.54c-1.92-10.64-6.33-18.56-13.25-23.78-6.92-5.21-16.33-7.82-28.25-7.82s-21.28,2.66-28.73,7.98c-7.45,5.32-12.56,13.2-15.32,23.62ZM557.26,206.09c-27.45,0-48.3-7.07-62.56-21.22-14.26-14.15-21.38-33.46-21.38-57.93V11.08h58.73v104.37c0,12.98,3.24,22.61,9.73,28.89,6.49,6.28,16.33,9.41,29.52,9.41s24.36-3.46,31.6-10.37c7.23-6.91,10.85-16.86,10.85-29.84V11.08h58.73v134.05h28.73v57.45h-58.73v-31.92h-13.41c-7.88,11.49-17.24,20.27-28.09,26.33-10.85,6.06-25.43,9.1-43.73,9.1ZM738.87,202.58V68.53h-28.72V11.08h58.73v38.3h13.41c4.89-13.83,12.87-24.1,23.94-30.8,11.06-6.7,23.4-10.05,37.02-10.05h16.28v51.07h-18.83c-15.75,0-27.08,4.36-33.99,13.09-6.92,8.73-10.37,20.11-10.37,34.15v95.75h-57.45ZM944.09,206.09c-22.98,0-40.91-5.47-53.78-16.44-12.88-10.96-19.31-25.58-19.31-43.88s6.75-33.56,20.27-43.89c13.51-10.32,32.82-15.48,57.93-15.48h51.39v-7.02c0-17.44-11.07-26.17-33.19-26.17-19.58,0-31.49,6.6-35.75,19.79h-58.09c4.47-21.7,14.57-38.08,30.32-49.15,15.74-11.06,36.81-16.6,63.2-16.6,29.15,0,51.39,6.44,66.71,19.31,15.32,12.88,22.98,31.65,22.98,56.33v62.24h27.45v57.45h-58.73v-31.92h-13.41c-6.6,11.49-15.32,20.27-26.17,26.33-10.85,6.06-24.79,9.1-41.81,9.1ZM953.02,162.05c9.36,0,17.6-1.6,24.74-4.79,7.13-3.19,12.71-7.55,16.76-13.09,4.04-5.53,6.06-11.7,6.06-18.51v-.96h-48.83c-16.39,0-24.58,6.06-24.58,18.19,0,6.17,2.28,10.91,6.86,14.2,4.57,3.3,10.9,4.95,18.99,4.95ZM1119.31,202.58V68.53h-28.73V11.08h58.73v31.92h13.41c7.23-11.27,16.33-20,27.29-26.17,10.95-6.17,24.63-9.26,41.01-9.26,15.53,0,28.77,2.61,39.74,7.82,10.96,5.22,19.84,12.82,26.65,22.82h1.28c15.1-20.43,36.81-30.64,65.11-30.64,25.32,0,45.37,7.34,60.16,22.02,14.79,14.68,22.18,34.37,22.18,59.05v113.94h-58.73v-102.45c0-26.81-12.56-40.21-37.66-40.21s-37.66,13.41-37.66,40.21v102.45h-58.73v-102.45c0-26.81-12.77-40.21-38.3-40.21-12.34,0-21.6,3.3-27.77,9.89-6.17,6.6-9.26,16.71-9.26,30.32v102.45h-58.73ZM1547.3,206.09c-22.98,0-40.91-5.47-53.78-16.44-12.88-10.96-19.31-25.58-19.31-43.88s6.75-33.56,20.27-43.89c13.51-10.32,32.82-15.48,57.93-15.48h51.39v-7.02c0-17.44-11.07-26.17-33.19-26.17-19.58,0-31.49,6.6-35.75,19.79h-58.09c4.47-21.7,14.57-38.08,30.32-49.15,15.74-11.06,36.81-16.6,63.2-16.6,29.15,0,51.39,6.44,66.71,19.31,15.32,12.88,22.98,31.65,22.98,56.33v62.24h27.45v57.45h-58.73v-31.92h-13.41c-6.6,11.49-15.32,20.27-26.17,26.33-10.85,6.06-24.79,9.1-41.81,9.1ZM1556.24,162.05c9.36,0,17.6-1.6,24.74-4.79,7.13-3.19,12.71-7.55,16.76-13.09,4.04-5.53,6.06-11.7,6.06-18.51v-.96h-48.83c-16.39,0-24.58,6.06-24.58,18.19,0,6.17,2.28,10.91,6.86,14.2,4.57,3.3,10.9,4.95,18.99,4.95Z';

  static const String pathP =
      'M106.09,300.53h-50.01c-7.5,0-13.59-6.35-13.59-14.18v-41.53c0-12.01,4.27-23.6,11.98-32.52h0c6.48-7.49,15.7-11.77,25.37-11.77h25.38c18.28,0,33.09,15.46,33.09,34.54v31.84c0,8.36-2.99,16.43-8.38,22.62h0c-6.11,7.01-14.76,11.01-23.84,11.01Z';

  static const String pathN =
      'M44.23,171.26v-77.39H0V5.41h90.43v49.14h20.64c11.79-17.03,26.29-30.39,43.49-40.05C171.76,4.84,193.79,0,220.66,0c41.94,0,74.12,11.3,96.57,33.91,22.44,22.61,33.66,52.92,33.66,90.92v175.45h-90.43v-157.76c0-20.31-5.33-35.71-15.97-46.19-10.65-10.48-26.29-15.73-46.93-15.73s-36.29,5.24-46.93,15.73c-10.65,10.49-15.97,43.84-15.97,64.15l-90.43,10.79Z';

  static final Path compiledN = parseSvgPath(pathN);
  static final Path compiledP = parseSvgPath(pathP);
  static final List<Path> compiledLetters = _splitLetterPaths();

  static List<Path> _splitLetterPaths() {
    final subs = pathL.split(RegExp(r'(?=M)')).where((s) => s.isNotEmpty);
    const bounds = [247.0, 460.0, 700.0, 868.0, 1085.0, 1420.0, 1700.0];
    final buckets = List<StringBuffer>.generate(
      bounds.length - 1,
      (_) => StringBuffer(),
    );
    for (final sp in subs) {
      final match = RegExp(r'^M\s*([+-]?\d*\.?\d+)').firstMatch(sp);
      final x = double.tryParse(match?.group(1) ?? '') ?? 0;
      for (var j = 0; j < bounds.length - 1; j++) {
        if (x >= bounds[j] && x < bounds[j + 1]) {
          buckets[j].write(sp);
          break;
        }
      }
    }
    return buckets.map((b) => parseSvgPath(b.toString())).toList(growable: false);
  }
}

/// Parser leve de SVG Path (M/m, L/l, H/h, V/v, C/c, S/s, Z/z) sem dependências externas.
Path parseSvgPath(String d) {
  final path = Path()..fillType = PathFillType.evenOdd;
  final tokens = RegExp(r'[a-zA-Z]|[+-]?(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?')
      .allMatches(d)
      .map((m) => m.group(0)!)
      .toList(growable: false);

  var i = 0;
  var cx = 0.0;
  var cy = 0.0;
  var sx = 0.0;
  var sy = 0.0;
  var lastCtrlX = 0.0;
  var lastCtrlY = 0.0;
  var prevCmd = '';
  var cmd = '';

  double nextNum() => double.parse(tokens[i++]);
  bool hasNum() => i < tokens.length && !RegExp(r'^[a-zA-Z]$').hasMatch(tokens[i]);

  while (i < tokens.length) {
    if (RegExp(r'^[a-zA-Z]$').hasMatch(tokens[i])) {
      cmd = tokens[i++];
    } else if (cmd.isEmpty) {
      break;
    }

    switch (cmd) {
      case 'M':
      case 'm':
        final rel = cmd == 'm';
        var first = true;
        while (hasNum()) {
          final x = nextNum() + (rel ? cx : 0);
          final y = nextNum() + (rel ? cy : 0);
          if (first) {
            path.moveTo(x, y);
            sx = x;
            sy = y;
            first = false;
          } else {
            path.lineTo(x, y);
          }
          cx = x;
          cy = y;
        }
        lastCtrlX = cx;
        lastCtrlY = cy;
        prevCmd = cmd;
        break;
      case 'L':
      case 'l':
        final rel = cmd == 'l';
        while (hasNum()) {
          final x = nextNum() + (rel ? cx : 0);
          final y = nextNum() + (rel ? cy : 0);
          path.lineTo(x, y);
          cx = x;
          cy = y;
        }
        lastCtrlX = cx;
        lastCtrlY = cy;
        prevCmd = cmd;
        break;
      case 'H':
      case 'h':
        final rel = cmd == 'h';
        while (hasNum()) {
          final x = nextNum() + (rel ? cx : 0);
          path.lineTo(x, cy);
          cx = x;
        }
        lastCtrlX = cx;
        lastCtrlY = cy;
        prevCmd = cmd;
        break;
      case 'V':
      case 'v':
        final rel = cmd == 'v';
        while (hasNum()) {
          final y = nextNum() + (rel ? cy : 0);
          path.lineTo(cx, y);
          cy = y;
        }
        lastCtrlX = cx;
        lastCtrlY = cy;
        prevCmd = cmd;
        break;
      case 'C':
      case 'c':
        final rel = cmd == 'c';
        while (hasNum()) {
          final x1 = nextNum() + (rel ? cx : 0);
          final y1 = nextNum() + (rel ? cy : 0);
          final x2 = nextNum() + (rel ? cx : 0);
          final y2 = nextNum() + (rel ? cy : 0);
          final x = nextNum() + (rel ? cx : 0);
          final y = nextNum() + (rel ? cy : 0);
          path.cubicTo(x1, y1, x2, y2, x, y);
          lastCtrlX = x2;
          lastCtrlY = y2;
          cx = x;
          cy = y;
        }
        prevCmd = cmd;
        break;
      case 'S':
      case 's':
        final rel = cmd == 's';
        while (hasNum()) {
          final hasCubicPrev =
              prevCmd == 'C' || prevCmd == 'c' || prevCmd == 'S' || prevCmd == 's';
          final x1 = hasCubicPrev ? 2 * cx - lastCtrlX : cx;
          final y1 = hasCubicPrev ? 2 * cy - lastCtrlY : cy;
          final x2 = nextNum() + (rel ? cx : 0);
          final y2 = nextNum() + (rel ? cy : 0);
          final x = nextNum() + (rel ? cx : 0);
          final y = nextNum() + (rel ? cy : 0);
          path.cubicTo(x1, y1, x2, y2, x, y);
          lastCtrlX = x2;
          lastCtrlY = y2;
          cx = x;
          cy = y;
          prevCmd = cmd;
        }
        break;
      case 'Z':
      case 'z':
        path.close();
        cx = sx;
        cy = sy;
        lastCtrlX = cx;
        lastCtrlY = cy;
        prevCmd = cmd;
        cmd = '';
        break;
      default:
        cmd = '';
        break;
    }
  }
  return path;
}

/// Registro de alvos visíveis do wordmark `neurama` para o pouso exato da intro (igual ao HUB).
abstract final class NeuramaWordmarkRegistry {
  static final Set<GlobalKey> _keys = <GlobalKey>{};
  static final ValueNotifier<bool> introMorphing = ValueNotifier<bool>(false);

  static void register(GlobalKey key) => _keys.add(key);
  static void unregister(GlobalKey key) => _keys.remove(key);

  static Rect? findVisibleTargetRect() {
    for (final key in _keys) {
      final ctx = key.currentContext;
      if (ctx == null || !ctx.mounted) continue;
      final ro = ctx.findRenderObject();
      if (ro is! RenderBox || !ro.hasSize || !ro.attached) continue;
      final size = ro.size;
      if (size.width < 40 || size.height < 6) continue;
      final offset = ro.localToGlobal(Offset.zero);
      if (offset.dx.isNaN || offset.dy.isNaN) continue;
      if (offset.dy < -20 || offset.dy > 400) continue;
      return offset & size;
    }
    return null;
  }
}

/// Wordmark vetorial oficial `neurama` (idêntico ao HUB, com ponto violeta sob o `n`).
class NeuramaWordmark extends StatefulWidget {
  final double width;
  final Color? color;
  final Color dotColor;
  final bool showDot;
  final double nOpacity;
  final double nYOffset;
  final List<double>? letterOpacities;
  final List<double>? letterYOffsets;
  final bool isMorphTarget;

  const NeuramaWordmark({
    this.width = 118,
    this.color,
    this.dotColor = NeuramaPalette.violet,
    this.showDot = true,
    this.nOpacity = 1.0,
    this.nYOffset = 0.0,
    this.letterOpacities,
    this.letterYOffsets,
    this.isMorphTarget = false,
    super.key,
  });

  @override
  State<NeuramaWordmark> createState() => _NeuramaWordmarkState();
}

class _NeuramaWordmarkState extends State<NeuramaWordmark> {
  final GlobalKey _targetKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.isMorphTarget) {
      NeuramaWordmarkRegistry.register(_targetKey);
    }
  }

  @override
  void didUpdateWidget(NeuramaWordmark oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isMorphTarget != widget.isMorphTarget) {
      if (widget.isMorphTarget) {
        NeuramaWordmarkRegistry.register(_targetKey);
      } else {
        NeuramaWordmarkRegistry.unregister(_targetKey);
      }
    }
  }

  @override
  void dispose() {
    if (widget.isMorphTarget) {
      NeuramaWordmarkRegistry.unregister(_targetKey);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final resolvedColor =
        widget.color ??
        (isDark ? NeuramaPalette.paperWhite : NeuramaPalette.jacaranda);
    final height = widget.width / NeuramaLogoGeometry.aspectRatio;

    final paintWidget = Semantics(
      label: 'Neurama',
      child: SizedBox(
        key: widget.isMorphTarget ? _targetKey : null,
        width: widget.width,
        height: height,
        child: CustomPaint(
          size: Size(widget.width, height),
          painter: _NeuramaWordmarkPainter(
            color: resolvedColor,
            dotColor: widget.dotColor,
            showDot: widget.showDot,
            nOpacity: widget.nOpacity,
            nYOffset: widget.nYOffset,
            letterOpacities: widget.letterOpacities,
            letterYOffsets: widget.letterYOffsets,
          ),
        ),
      ),
    );

    if (!widget.isMorphTarget) return paintWidget;

    return ValueListenableBuilder<bool>(
      valueListenable: NeuramaWordmarkRegistry.introMorphing,
      builder: (context, morphing, child) => Opacity(
        opacity: morphing ? 0.0 : 1.0,
        child: child,
      ),
      child: paintWidget,
    );
  }
}

class _NeuramaWordmarkPainter extends CustomPainter {
  final Color color;
  final Color dotColor;
  final bool showDot;
  final double nOpacity;
  final double nYOffset;
  final List<double>? letterOpacities;
  final List<double>? letterYOffsets;

  const _NeuramaWordmarkPainter({
    required this.color,
    required this.dotColor,
    required this.showDot,
    required this.nOpacity,
    required this.nYOffset,
    this.letterOpacities,
    this.letterYOffsets,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / NeuramaLogoGeometry.viewBoxWidth;
    canvas.save();
    canvas.scale(scale, scale);

    final letters = NeuramaLogoGeometry.compiledLetters;
    for (var i = 0; i < letters.length; i++) {
      final op = letterOpacities != null && i < letterOpacities!.length
          ? letterOpacities![i].clamp(0.0, 1.0)
          : 1.0;
      if (op <= 0.001) continue;
      final dy = letterYOffsets != null && i < letterYOffsets!.length
          ? letterYOffsets![i]
          : 0.0;
      canvas.save();
      if (dy != 0) canvas.translate(0, dy);
      canvas.drawPath(
        letters[i],
        Paint()
          ..color = color.withValues(alpha: op)
          ..style = PaintingStyle.fill
          ..isAntiAlias = true,
      );
      canvas.restore();
    }

    canvas.save();
    canvas.scale(NeuramaLogoGeometry.isc, NeuramaLogoGeometry.isc);

    if (showDot) {
      canvas.drawPath(
        NeuramaLogoGeometry.compiledP,
        Paint()
          ..color = dotColor
          ..style = PaintingStyle.fill
          ..isAntiAlias = true,
      );
    }

    if (nOpacity > 0.001) {
      canvas.save();
      if (nYOffset != 0) canvas.translate(0, nYOffset);
      canvas.drawPath(
        NeuramaLogoGeometry.compiledN,
        Paint()
          ..color = color.withValues(alpha: nOpacity.clamp(0.0, 1.0))
          ..style = PaintingStyle.fill
          ..isAntiAlias = true,
      );
      canvas.restore();
    }

    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_NeuramaWordmarkPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.dotColor != dotColor ||
      oldDelegate.showDot != showDot ||
      oldDelegate.nOpacity != nOpacity ||
      oldDelegate.nYOffset != nYOffset ||
      oldDelegate.letterOpacities != letterOpacities ||
      oldDelegate.letterYOffsets != letterYOffsets;
}

/// Filete gradiente oficial Neurama (idêntico ao HUB: Violeta → Amarelo-lima).
class NeuramaGradientBar extends StatelessWidget {
  final double? height;

  const NeuramaGradientBar({this.height, super.key});

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width <= 640;
    return Container(
      height: height ?? (isMobile ? 4.5 : 6.0),
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF683AF2),
            Color(0xFF855EF4),
            Color(0xFFAA8FD4),
            Color(0xFFD7E56C),
            Color(0xFFF4F529),
          ],
          stops: [0.0, 0.33, 0.65, 0.85, 1.0],
        ),
      ),
    );
  }
}

/// Fundo oficial Neurama igual ao HUB: malha pontilhada (#C9D0D3) + mosaico arquitetônico
/// com micro-pixel amarelo-lima (#F3F43C) e bloco violeta (#7B54F1).
class NeuramaPixelDecor extends StatelessWidget {
  final bool showDotGrid;

  const NeuramaPixelDecor({this.showDotGrid = true, super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: _HubCanvasDecorPainter(
          isDark: isDark,
          showDotGrid: showDotGrid,
        ),
      ),
    );
  }
}

class _HubCanvasDecorPainter extends CustomPainter {
  final bool isDark;
  final bool showDotGrid;

  const _HubCanvasDecorPainter({
    required this.isDark,
    required this.showDotGrid,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final isMobile = size.width <= 640;

    // 1. Malha pontilhada oficial (28x28 mobile / 54x54 desktop)
    if (showDotGrid) {
      final step = isMobile ? 28.0 : 54.0;
      final dotPaint = Paint()
        ..color = isDark
            ? NeuramaPalette.canvasDotDark.withValues(alpha: 0.72)
            : NeuramaPalette.canvasDot
        ..style = PaintingStyle.fill;
      final radius = isMobile ? 1.15 : 1.45;
      for (var y = step * 0.5; y < size.height; y += step) {
        for (var x = step * 0.5; x < size.width; x += step) {
          canvas.drawCircle(Offset(x, y), radius, dotPaint);
        }
      }
    }

    // 2. Mosaico arquitetônico oficial de 4 regiões (igual ao HUB)
    final unit = isMobile ? 22.0 : 34.0;
    final paint = Paint()..style = PaintingStyle.fill;

    Color softGray(double alpha) => isDark
        ? NeuramaPalette.violetLight.withValues(alpha: alpha * 0.16)
        : Colors.white.withValues(alpha: alpha);

    Color coolGray(double alpha) => isDark
        ? NeuramaPalette.jacarandaElevated.withValues(alpha: alpha * 0.55)
        : const Color(0xFFD5DCDF).withValues(alpha: alpha);

    // Canto inferior esquerdo + micro-pixel amarelo-lima (#F3F43C)
    final blBottom = size.height - (isMobile ? 4.5 : 6.0);
    final blBlocks = <(int, int, Color)>[
      (0, 1, softGray(0.45)),
      (1, 1, coolGray(0.55)),
      (2, 1, softGray(0.32)),
      (0, 2, coolGray(0.60)),
      (1, 2, softGray(0.50)),
      (0, 3, softGray(0.35)),
    ];
    for (final (gx, gy, c) in blBlocks) {
      paint.color = c;
      canvas.drawRect(
        Rect.fromLTWH(gx * unit, blBottom - gy * unit, unit, unit),
        paint,
      );
    }
    paint.color = NeuramaPalette.decorLime;
    final limeSize = isMobile ? 9.0 : 12.0;
    canvas.drawRect(
      Rect.fromLTWH(
        unit * 3.1,
        blBottom - unit * 2.55,
        limeSize,
        limeSize,
      ),
      paint,
    );

    // Canto inferior direito + bloco violeta (#7B54F1)
    final brBlocks = <(int, int, Color)>[
      (1, 1, softGray(0.45)),
      (2, 1, NeuramaPalette.decorViolet),
      (3, 1, coolGray(0.55)),
      (1, 2, coolGray(0.52)),
      (2, 2, softGray(0.42)),
      (1, 3, softGray(0.30)),
    ];
    for (final (gx, gy, c) in brBlocks) {
      paint.color = c;
      canvas.drawRect(
        Rect.fromLTWH(size.width - gx * unit, blBottom - gy * unit, unit, unit),
        paint,
      );
    }

    // Blocos laterais médios discretos (esquerda e direita)
    final midY = size.height * 0.24;
    paint.color = coolGray(0.48);
    canvas.drawRect(Rect.fromLTWH(0, midY, unit, unit), paint);
    paint.color = softGray(0.55);
    canvas.drawRect(Rect.fromLTWH(0, midY + unit, unit, unit), paint);

    paint.color = coolGray(0.45);
    canvas.drawRect(
      Rect.fromLTWH(size.width - unit, midY + unit * 0.5, unit, unit),
      paint,
    );
    paint.color = softGray(0.55);
    canvas.drawRect(
      Rect.fromLTWH(size.width - unit * 2, midY + unit * 1.5, unit, unit),
      paint,
    );
  }

  @override
  bool shouldRepaint(_HubCanvasDecorPainter oldDelegate) =>
      oldDelegate.isDark != isDark || oldDelegate.showDotGrid != showDotGrid;
}
