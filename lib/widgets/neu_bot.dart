// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:math' as math;

import 'package:fluffychat/config/neurama_palette.dart';
import 'package:material_ui/material_ui.dart';

enum NeuBotState {
  neutro,
  ouvindo,
  pensando,
  concluido,
  erro,
  privado,
  espiando,
  oculto,
}

/// Mascote oficial Neu em CustomPainter nativo (60fps, respeita reduce-motion).
class NeuBot extends StatefulWidget {
  final NeuBotState state;
  final double size;
  final Color? bodyColor;
  final Color? eyeColor;

  const NeuBot({
    this.state = NeuBotState.neutro,
    this.size = 96,
    this.bodyColor,
    this.eyeColor,
    super.key,
  });

  @override
  State<NeuBot> createState() => _NeuBotState();
}

class _NeuBotState extends State<NeuBot> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Com reduce-motion o ticker fica parado, senão o app nunca "assenta"
    // (pumpAndSettle dos testes de integração estoura o tempo).
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final body = widget.bodyColor ?? NeuramaPalette.violet;
    final eye = widget.eyeColor ?? NeuramaPalette.paperWhite;

    if (disableAnimations) {
      return SizedBox.square(
        dimension: widget.size,
        child: CustomPaint(
          painter: _NeuBotPainter(
            phase: 0,
            state: widget.state,
            bodyColor: body,
            eyeColor: eye,
          ),
        ),
      );
    }

    return SizedBox.square(
      dimension: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, _) => CustomPaint(
          painter: _NeuBotPainter(
            phase: _controller.value,
            state: widget.state,
            bodyColor: body,
            eyeColor: eye,
          ),
        ),
      ),
    );
  }
}

class _NeuBotPainter extends CustomPainter {
  final double phase;
  final NeuBotState state;
  final Color bodyColor;
  final Color eyeColor;

  const _NeuBotPainter({
    required this.phase,
    required this.state,
    required this.bodyColor,
    required this.eyeColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) / 112.0;
    final floatY = state == NeuBotState.pensando
        ? math.sin(phase * math.pi * 4) * 3.0
        : math.sin(phase * math.pi * 2) * 2.2;

    canvas.save();
    canvas.translate(
      (size.width - 112.0 * scale) / 2 + 8.09 * scale,
      (size.height - 112.0 * scale) / 2 + (8.0 + floatY) * scale,
    );
    canvas.scale(scale, scale);

    // Geometria vetorial oficial do Neu (mesmo contorno do HUB e do Element).
    final bodyPath = Path()
      ..moveTo(63.6, 100)
      ..lineTo(13.59, 100)
      ..cubicTo(6.09, 100, 0, 93.65, 0, 85.82)
      ..lineTo(0, 44.29)
      ..cubicTo(0, 32.28, 4.27, 20.69, 11.98, 11.77)
      ..cubicTo(18.46, 4.28, 27.68, 0, 37.35, 0)
      ..lineTo(62.73, 0)
      ..cubicTo(81.01, 0, 95.82, 15.46, 95.82, 34.54)
      ..lineTo(95.82, 66.38)
      ..cubicTo(95.82, 74.74, 92.83, 82.81, 87.44, 89)
      ..cubicTo(81.33, 96.01, 72.68, 100, 63.6, 100)
      ..close();

    final bodyPaint = Paint()
      ..color = bodyColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawPath(bodyPath, bodyPaint);

    final eyePaint = Paint()
      ..color = eyeColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    if (state == NeuBotState.privado || state == NeuBotState.espiando) {
      final lidPaint = Paint()
        ..color = eyeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.2
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true;
      final leftLid = Path()
        ..moveTo(26, 48)
        ..quadraticBezierTo(34, 57, 42, 48);
      canvas.drawPath(leftLid, lidPaint);
      if (state == NeuBotState.privado) {
        final rightLid = Path()
          ..moveTo(54, 48)
          ..quadraticBezierTo(62, 57, 70, 48);
        canvas.drawPath(rightLid, lidPaint);
      } else {
        final peekEye = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: const Offset(62.5, 50.0),
            width: 9.6,
            height: 15.0,
          ),
          const Radius.circular(4.8),
        );
        canvas.drawRRect(peekEye, eyePaint);
      }
      canvas.restore();
      return;
    }

    if (state == NeuBotState.concluido) {
      final arcPaint = Paint()
        ..color = eyeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7.2
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true;
      final leftArc = Path()
        ..moveTo(26, 52)
        ..quadraticBezierTo(34, 38, 42, 52);
      final rightArc = Path()
        ..moveTo(54, 52)
        ..quadraticBezierTo(62, 38, 70, 52);
      canvas.drawPath(leftArc, arcPaint);
      canvas.drawPath(rightArc, arcPaint);
      canvas.restore();
      return;
    }

    // Piscada natural breve no final do ciclo.
    final isBlinking = phase > 0.92 && phase < 0.97;
    var eyeHeight = 20.5;
    var eyeDx = 0.0;
    var eyeDy = 0.0;

    switch (state) {
      case NeuBotState.neutro:
        eyeDx = math.sin(phase * math.pi * 2) * 1.4;
      case NeuBotState.ouvindo:
        eyeDx = 2.6;
        eyeDy = 3.2;
        eyeHeight = 19.0;
      case NeuBotState.pensando:
        eyeDx = math.sin(phase * math.pi * 4) * 4.5;
        eyeDy = -5.5;
        eyeHeight = 15.5;
      case NeuBotState.oculto:
        eyeDy = 2.0;
        eyeHeight = 5.5;
      case NeuBotState.erro:
        eyeHeight = 11.0;
        eyeDy = 1.5;
      case NeuBotState.concluido:
      case NeuBotState.privado:
      case NeuBotState.espiando:
        break;
    }

    if (isBlinking && state != NeuBotState.oculto) {
      eyeHeight = 3.2;
    }

    const eyeW = 9.6;
    const centerY = 49.0;
    final leftRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(34.5 + eyeDx, centerY + eyeDy),
        width: eyeW,
        height: eyeHeight,
      ),
      const Radius.circular(eyeW / 2),
    );
    final rightRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(61.5 + eyeDx, centerY + eyeDy),
        width: eyeW,
        height: eyeHeight,
      ),
      const Radius.circular(eyeW / 2),
    );
    canvas.drawRRect(leftRect, eyePaint);
    canvas.drawRRect(rightRect, eyePaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(_NeuBotPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.state != state ||
      oldDelegate.bodyColor != bodyColor ||
      oldDelegate.eyeColor != eyeColor;
}
