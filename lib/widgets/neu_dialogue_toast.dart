// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';

import 'package:fluffychat/config/neurama_palette.dart';
import 'package:fluffychat/widgets/neu_bot.dart';
import 'package:fluffychat/widgets/neurama_brand_mark.dart';
import 'package:material_ui/material_ui.dart';

/// Âncora do Neu fixo no topo esquerdo da barra lateral (desktop/web).
/// Quando ele está visível, o balão de fala sai diretamente dele em vez de
/// duplicar um segundo Neu no rodapé.
class NeuRailAnchor {
  static final GlobalKey anchorKey = GlobalKey();
  static final ValueNotifier<NeuBotState> activeState =
      ValueNotifier<NeuBotState>(NeuBotState.neutro);
}

OverlayEntry? _activeOverlayEntry;
Timer? _activeOverlayTimer;

void _dismissRailToast() {
  _activeOverlayTimer?.cancel();
  _activeOverlayTimer = null;
  _activeOverlayEntry?.remove();
  _activeOverlayEntry = null;
  NeuRailAnchor.activeState.value = NeuBotState.neutro;
}

Rect? _resolveRailAnchorRect() {
  final ctx = NeuRailAnchor.anchorKey.currentContext;
  if (ctx == null) return null;
  final renderObject = ctx.findRenderObject();
  if (renderObject is! RenderBox || !renderObject.hasSize) return null;
  final offset = renderObject.localToGlobal(Offset.zero);
  return offset & renderObject.size;
}

/// Notificação estilo diálogo RPG do Neu:
/// - No desktop/web (com barra lateral visível): o balão sai diretamente do
///   Neu fixo no topo esquerdo e muda a expressão dele ao vivo!
/// - No mobile: exibe o cartão flutuante no rodapé com o Neu à esquerda.
void showNeuDialogueToast({
  required BuildContext context,
  required String message,
  String? actionLabel,
  VoidCallback? onAction,
  NeuBotState neuState = NeuBotState.ouvindo,
  Duration duration = const Duration(seconds: 15),
}) {
  final anchorRect = _resolveRailAnchorRect();
  final overlay = Overlay.maybeOf(context, rootOverlay: true);

  if (anchorRect != null && overlay != null) {
    _dismissRailToast();
    NeuRailAnchor.activeState.value = neuState;

    final screenWidth = MediaQuery.sizeOf(context).width;
    final bubbleLeft = anchorRect.right + 6;
    final maxBubbleWidth = (screenWidth - bubbleLeft - 16).clamp(240.0, 360.0);

    _activeOverlayEntry = OverlayEntry(
      builder: (overlayContext) => Positioned(
        left: bubbleLeft,
        top: (anchorRect.top - 2).clamp(8.0, double.infinity),
        width: maxBubbleWidth,
        child: Material(
          type: MaterialType.transparency,
          child: _NeuDialogueCard(
            message: message,
            neuState: neuState,
            actionLabel: actionLabel,
            showMascot: false,
            onClose: _dismissRailToast,
            onAction: onAction == null
                ? null
                : () {
                    _dismissRailToast();
                    onAction();
                  },
          ),
        ),
      ),
    );
    overlay.insert(_activeOverlayEntry!);
    _activeOverlayTimer = Timer(duration, _dismissRailToast);
    return;
  }

  late final ScaffoldFeatureController<SnackBar, SnackBarClosedReason>
      controller;
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  controller = messenger.showSnackBar(
    SnackBar(
      duration: duration,
      behavior: SnackBarBehavior.floating,
      showCloseIcon: false,
      backgroundColor: Colors.transparent,
      elevation: 0,
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 14),
      content: _NeuDialogueCard(
        message: message,
        neuState: neuState,
        actionLabel: actionLabel,
        showMascot: true,
        onClose: () => controller.close(),
        onAction: onAction == null
            ? null
            : () {
                controller.close();
                onAction();
              },
      ),
    ),
  );
}

class _NeuDialogueCard extends StatefulWidget {
  final String message;
  final NeuBotState neuState;
  final String? actionLabel;
  final bool showMascot;
  final VoidCallback onClose;
  final VoidCallback? onAction;

  const _NeuDialogueCard({
    required this.message,
    required this.neuState,
    required this.onClose,
    this.showMascot = true,
    this.actionLabel,
    this.onAction,
  });

  @override
  State<_NeuDialogueCard> createState() => _NeuDialogueCardState();
}

class _NeuDialogueCardState extends State<_NeuDialogueCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  late final Animation<double> _scale;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    final curved = CurvedAnimation(parent: _anim, curve: Curves.easeOutBack);
    _scale = Tween<double>(begin: 0.92, end: 1.0).animate(curved);
    _slide = Tween<Offset>(
      begin: widget.showMascot
          ? const Offset(0, 0.24)
          : const Offset(-0.08, 0),
      end: Offset.zero,
    ).animate(curved);
    _anim.forward();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bubbleBg = isDark
        ? NeuramaPalette.jacarandaCard
        : NeuramaPalette.pureWhite;
    final borderColor = isDark
        ? NeuramaPalette.violetDarkBorder
        : NeuramaPalette.violetBorder;
    final textColor = isDark
        ? NeuramaPalette.paperWhite
        : NeuramaPalette.jacaranda;
    final mutedColor = isDark
        ? NeuramaPalette.mutedDark
        : NeuramaPalette.mutedLight;

    return SlideTransition(
      position: _slide,
      child: ScaleTransition(
        scale: _scale,
        alignment: widget.showMascot
            ? Alignment.bottomLeft
            : Alignment.topLeft,
        child: Row(
          crossAxisAlignment: widget.showMascot
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            if (widget.showMascot) ...[
              // Personagem Neu à esquerda estilo diálogo de jogo (mobile)
              Container(
                margin: const EdgeInsets.only(bottom: 4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: NeuramaPalette.violet.withValues(alpha: 0.28),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: NeuBot(state: widget.neuState, size: 46),
              ),
              const SizedBox(width: 2),
            ],
            // Cauda do balão apontando para o Neu
            Padding(
              padding: EdgeInsets.only(
                top: widget.showMascot ? 0 : 16,
                bottom: widget.showMascot ? 16 : 0,
              ),
              child: CustomPaint(
                size: const Size(10, 14),
                painter: _BubbleTailPainter(
                  fillColor: bubbleBg,
                  borderColor: borderColor,
                ),
              ),
            ),
            // Balão de fala oficial Neurama
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: bubbleBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor, width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: isDark
                          ? Colors.black.withValues(alpha: 0.45)
                          : NeuramaPalette.jacaranda.withValues(alpha: 0.14),
                      blurRadius: 22,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const NeuramaGradientBar(height: 3),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 8, 12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? NeuramaPalette.violet.withValues(
                                          alpha: 0.28,
                                        )
                                      : NeuramaPalette.violetSoft,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  'NEU',
                                  style: TextStyle(
                                    fontFamily: NeuramaPalette.monoFont,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.2,
                                    color: isDark
                                        ? NeuramaPalette.violetLight
                                        : NeuramaPalette.violet,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: widget.onClose,
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 16,
                                    color: mutedColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Text(
                              widget.message,
                              style: TextStyle(
                                fontFamily: NeuramaPalette.bodyFont,
                                fontSize: 13.5,
                                height: 1.4,
                                fontWeight: FontWeight.w500,
                                color: textColor,
                              ),
                            ),
                          ),
                          if (widget.actionLabel != null &&
                              widget.onAction != null) ...[
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerRight,
                              child: Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: FilledButton(
                                  onPressed: widget.onAction,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: NeuramaPalette.violet,
                                    foregroundColor: NeuramaPalette.paperWhite,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 7,
                                    ),
                                    minimumSize: const Size(0, 32),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    textStyle: const TextStyle(
                                      fontFamily: NeuramaPalette.bodyFont,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  child: Text(widget.actionLabel!),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BubbleTailPainter extends CustomPainter {
  final Color fillColor;
  final Color borderColor;

  const _BubbleTailPainter({
    required this.fillColor,
    required this.borderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width, 0)
      ..lineTo(0, size.height * 0.58)
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );

    final borderPath = Path()
      ..moveTo(size.width, 0)
      ..lineTo(0, size.height * 0.58)
      ..lineTo(size.width, size.height);
    canvas.drawPath(
      borderPath,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(_BubbleTailPainter oldDelegate) =>
      oldDelegate.fillColor != fillColor ||
      oldDelegate.borderColor != borderColor;
}
