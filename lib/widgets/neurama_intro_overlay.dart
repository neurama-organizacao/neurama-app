// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:math' as math;

import 'package:fluffychat/config/neurama_palette.dart';
import 'package:fluffychat/main.dart' show isIntegrationTest;
import 'package:fluffychat/widgets/neu_bot.dart';
import 'package:fluffychat/widgets/neurama_brand_mark.dart';
import 'package:material_ui/material_ui.dart';

/// Intro animada oficial Neurama (idêntica ao HUB):
/// Neu pensando -> sorriso (^ ^) -> pousa no ponto violeta sob o `n` ->
/// surgem as letras `neurama` + tagline -> wordmark voa e pousa pixel-a-pixel
/// na posição real do cabeçalho (tela inicial ou lista de conversas).
class NeuramaIntroOverlay extends StatefulWidget {
  final Widget child;
  final bool enabled;

  const NeuramaIntroOverlay({
    required this.child,
    this.enabled = true,
    super.key,
  });

  @override
  State<NeuramaIntroOverlay> createState() => _NeuramaIntroOverlayState();
}

class _NeuramaIntroOverlayState extends State<NeuramaIntroOverlay>
    with SingleTickerProviderStateMixin {
  static bool _playedThisLaunch = false;

  late final AnimationController _controller;
  bool _visible = false;
  Rect? _morphTargetRect;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3350),
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        NeuramaWordmarkRegistry.introMorphing.value = false;
        setState(() => _visible = false);
      }
    });

    if (widget.enabled && !isIntegrationTest && !_playedThisLaunch) {
      _playedThisLaunch = true;
      _visible = true;
      NeuramaWordmarkRegistry.introMorphing.value = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (MediaQuery.disableAnimationsOf(context)) {
          NeuramaWordmarkRegistry.introMorphing.value = false;
          setState(() => _visible = false);
          return;
        }
        _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    NeuramaWordmarkRegistry.introMorphing.value = false;
    _controller.dispose();
    super.dispose();
  }

  void _skip() {
    if (!_visible) return;
    _controller.stop();
    NeuramaWordmarkRegistry.introMorphing.value = false;
    setState(() => _visible = false);
  }

  double _interval(
    double t,
    double start,
    double end, [
    Curve curve = Curves.easeOutCubic,
  ]) {
    if (t <= start) return 0.0;
    if (t >= end) return 1.0;
    return curve.transform((t - start) / (end - start));
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return widget.child;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvasColor = isDark
        ? NeuramaPalette.jacarandaDeep
        : NeuramaPalette.canvasBg;
    final inkColor = isDark
        ? NeuramaPalette.paperWhite
        : NeuramaPalette.jacaranda;
    final mutedColor = isDark
        ? NeuramaPalette.mutedDark
        : NeuramaPalette.mutedLight;

    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value;

              // Captura a posição real do wordmark do cabeçalho logo antes do voo de pouso
              if (t >= 0.74 && _morphTargetRect == null) {
                _morphTargetRect =
                    NeuramaWordmarkRegistry.findVisibleTargetRect();
              }

              final flyP = _interval(t, 0.78, 0.98, Curves.easeInOutCubic);
              final bgFadeOut = _interval(t, 0.78, 0.93, Curves.easeOutCubic);
              final skipFadeOut = _interval(t, 0.68, 0.76, Curves.easeOut);
              final bgOpacity = (1.0 - bgFadeOut).clamp(0.0, 1.0);
              final skipOpacity = (1.0 - skipFadeOut).clamp(0.0, 1.0);
              const logoOpacity = 1.0;

              return IgnorePointer(
                ignoring: flyP > 0.2,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final vw = constraints.maxWidth;
                    final vh = constraints.maxHeight;
                    final isMobile = vw <= 640;

                    final logoW = math.min(vw * 0.76, 380.0);
                    final logoH = logoW / NeuramaLogoGeometry.aspectRatio;
                    final logoLeft = (vw - logoW) / 2;
                    final logoTop = (vh - logoH) / 2 - 14;

                    // Destino exato: wordmark real no cabeçalho (ou topo central como fallback)
                    final target = _morphTargetRect;
                    final endLeft = target?.left ?? (vw - 118.0) / 2;
                    final endTop = target?.top ?? 18.0;
                    final endW = target?.width ?? 118.0;

                    final curLogoLeft = logoLeft + (endLeft - logoLeft) * flyP;
                    final curLogoTop = logoTop + (endTop - logoTop) * flyP;
                    final curLogoW = logoW + (endW - logoW) * flyP;

                    // Posição exata do ponto violeta sob o `n` dentro do wordmark centralizado
                    final ls = logoW / NeuramaLogoGeometry.viewBoxWidth;
                    final dotSize = 112.0 * NeuramaLogoGeometry.isc * ls;
                    final dotLeft =
                        logoLeft +
                        (42.49 - 8.09) * NeuramaLogoGeometry.isc * ls;
                    final dotTop =
                        logoTop + (200.53 - 8.0) * NeuramaLogoGeometry.isc * ls;

                    // Posição inicial do Neu centralizado
                    final startSize = math.max(
                      96.0,
                      math.min(148.0, math.min(vw * 0.28, vh * 0.20)),
                    );
                    final startLeft = (vw - startSize) / 2;
                    final startTop = (vh - startSize) / 2 - 18;

                    // Fases de animação (idênticas ao HUB)
                    final glideP = _interval(
                      t,
                      0.30,
                      0.50,
                      Curves.easeInOutCubic,
                    );
                    final neuLeft = startLeft + (dotLeft - startLeft) * glideP;
                    final neuTop = startTop + (dotTop - startTop) * glideP;
                    final neuSize = startSize + (dotSize - startSize) * glideP;

                    final showWordmarkDot = t >= 0.49;
                    final neuOpacity = t >= 0.50 ? 0.0 : 1.0;

                    final NeuBotState neuState;
                    if (t < 0.20) {
                      neuState = NeuBotState.pensando;
                    } else if (t < 0.32) {
                      neuState = NeuBotState.concluido;
                    } else {
                      neuState = NeuBotState.oculto;
                    }

                    // Letra `n` + letras `e u r a m a` em cascata
                    final nP = _interval(t, 0.44, 0.57, Curves.easeOutCubic);
                    final letterOps = List<double>.generate(6, (idx) {
                      final s = 0.48 + idx * 0.020;
                      return _interval(t, s, s + 0.11, Curves.easeOutCubic);
                    });
                    final letterYs = List<double>.generate(6, (idx) {
                      return (1.0 - letterOps[idx]) * 38.0;
                    });

                    // Texto de status inicial (some antes do glide)
                    final statusOpacity =
                        (1.0 - _interval(t, 0.28, 0.35, Curves.easeOut)) *
                        bgOpacity;
                    // Tagline oficial abaixo do wordmark (some quando o wordmark decola pro cabeçalho)
                    final tagIn = _interval(t, 0.58, 0.70, Curves.easeOutCubic);
                    final tagOut = _interval(t, 0.75, 0.84, Curves.easeOut);
                    final tagOpacity = (tagIn * (1.0 - tagOut)).clamp(0.0, 1.0);

                    return Stack(
                      children: [
                        // Fundo oficial Neurama (dissolve revelando a tela real por baixo)
                        if (bgOpacity > 0.005)
                          Positioned.fill(
                            child: Opacity(
                              opacity: bgOpacity,
                              child: Material(
                                color: canvasColor,
                                child: const Stack(
                                  children: [
                                    Positioned.fill(child: NeuramaPixelDecor()),
                                    Positioned(
                                      left: 0,
                                      right: 0,
                                      bottom: 0,
                                      child: NeuramaGradientBar(),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                        // Wordmark oficial `neurama` revelando no centro e voando até o cabeçalho real
                        if (logoOpacity > 0.005)
                          Positioned(
                            left: curLogoLeft,
                            top: curLogoTop,
                            child: Opacity(
                              opacity: logoOpacity,
                              child: NeuramaWordmark(
                                width: curLogoW,
                                color: inkColor,
                                dotColor: NeuramaPalette.violet,
                                showDot: showWordmarkDot,
                                nOpacity: nP,
                                nYOffset: (1.0 - nP) * 44.0,
                                letterOpacities: letterOps,
                                letterYOffsets: letterYs,
                              ),
                            ),
                          ),

                        // Neu roxinho que desliza e pousa exatamente no ponto do `n`
                        if (neuOpacity > 0.01)
                          Positioned(
                            left: neuLeft,
                            top: neuTop,
                            width: neuSize,
                            height: neuSize,
                            child: Opacity(
                              opacity: neuOpacity,
                              child: NeuBot(state: neuState, size: neuSize),
                            ),
                          ),

                        // Status inicial enquanto o Neu pensa
                        if (statusOpacity > 0.01)
                          Positioned(
                            left: 24,
                            right: 24,
                            top: startTop + startSize + 20,
                            child: Opacity(
                              opacity: statusOpacity,
                              child: Text(
                                t < 0.20
                                    ? 'Preparando seu espaço…'
                                    : 'Tudo pronto!',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: NeuramaPalette.bodyFont,
                                  fontSize: isMobile ? 13.5 : 14.5,
                                  fontWeight: FontWeight.w500,
                                  decoration: TextDecoration.none,
                                  color: t < 0.20
                                      ? mutedColor
                                      : NeuramaPalette.violet,
                                ),
                              ),
                            ),
                          ),

                        // Tagline oficial Neurama
                        if (tagOpacity > 0.01)
                          Positioned(
                            left: 24,
                            right: 24,
                            top: logoTop + logoH + 18,
                            child: Opacity(
                              opacity: tagOpacity,
                              child: Transform.translate(
                                offset: Offset(0, (1.0 - tagIn) * 10),
                                child: Text(
                                  NeuramaLogoGeometry.tagline,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: NeuramaPalette.bodyFont,
                                    fontSize: isMobile ? 13 : 14.5,
                                    fontWeight: FontWeight.w400,
                                    decoration: TextDecoration.none,
                                    color: mutedColor,
                                  ),
                                ),
                              ),
                            ),
                          ),

                        // Botão discreto "Pular" (some antes do voo para não encostar no avatar do topo)
                        if (skipOpacity > 0.02)
                          Positioned(
                            top: MediaQuery.paddingOf(context).top + 12,
                            right: 14,
                            child: Opacity(
                              opacity: skipOpacity,
                              child: Material(
                                color: Colors.transparent,
                                child: TextButton(
                                  onPressed: _skip,
                                  style: TextButton.styleFrom(
                                    foregroundColor: mutedColor,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                  ),
                                  child: const Text(
                                    'Pular',
                                    style: TextStyle(
                                      fontFamily: NeuramaPalette.bodyFont,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
