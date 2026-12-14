// SPDX-FileCopyrightText: 2019-Present Christian Kußowski
// SPDX-FileCopyrightText: 2019-Present Contributors to FluffyChat
// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/config/neurama_palette.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/neu_bot.dart';
import 'package:fluffychat/widgets/neurama_brand_mark.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class EmptyPage extends StatelessWidget {
  final VoidCallback? onClose;

  const EmptyPage({this.onClose, super.key});

  static Future<void> showMobileMenu(BuildContext context) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Menu Neurama',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (dialogContext, _, _) =>
          EmptyPage(onClose: () => Navigator.of(dialogContext).pop()),
      transitionBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.08),
              end: Offset.zero,
            ).animate(curved),
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.97, end: 1.0).animate(curved),
              child: child,
            ),
          ),
        );
      },
    );
  }

  void _navigate(BuildContext context, String route) {
    onClose?.call();
    context.go(route);
  }

  String _firstName(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return '';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final mutedColor = isDark
        ? NeuramaPalette.mutedDark
        : NeuramaPalette.mutedLight;
    final client = Matrix.of(context).client;
    final userId = client.userID;

    return Scaffold(
      backgroundColor: isDark
          ? NeuramaPalette.jacarandaDeep
          : NeuramaPalette.canvasBg,
      // Add invisible appbar to make status bar on Android tablets bright.
      appBar: AppBar(
        automaticallyImplyLeading: false,
        elevation: 0,
        backgroundColor: Colors.transparent,
        actions: [
          if (onClose != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: IconButton(
                onPressed: onClose,
                tooltip: 'Fechar',
                style: IconButton.styleFrom(
                  backgroundColor: isDark
                      ? NeuramaPalette.jacarandaCard.withValues(alpha: 0.85)
                      : NeuramaPalette.pureWhite.withValues(alpha: 0.9),
                  foregroundColor: isDark
                      ? NeuramaPalette.paperWhite
                      : NeuramaPalette.jacaranda,
                ),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
        ],
      ),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          const Positioned.fill(child: NeuramaPixelDecor()),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const NeuBot(state: NeuBotState.neutro, size: 92),
                    const SizedBox(height: 16),
                    const NeuramaWordmark(width: 132),
                    const SizedBox(height: 10),
                    FutureBuilder(
                      future: userId == null
                          ? null
                          : client.getProfileFromUserId(userId),
                      builder: (context, snapshot) {
                        final firstName = _firstName(
                          snapshot.data?.displayName,
                        );
                        final greeting = firstName.isNotEmpty
                            ? 'Olá, $firstName! O que vamos fazer agora?'
                            : 'O que vamos fazer agora?';
                        return Text(
                          greeting,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: NeuramaPalette.bodyFont,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w400,
                            color: mutedColor,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 28),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final twoCols = constraints.maxWidth >= 300;
                        final cardWidth = twoCols
                            ? (constraints.maxWidth - 14) / 2
                            : constraints.maxWidth;
                        return Wrap(
                          spacing: 14,
                          runSpacing: 14,
                          children: [
                            _QuickActionCard(
                              width: cardWidth,
                              icon: Icons.chat_bubble_outline_rounded,
                              title: 'Nova conversa',
                              subtitle:
                                  'Iniciar chat privado ou chamar um agente',
                              onTap: () =>
                                  _navigate(context, '/rooms/newprivatechat'),
                            ),
                            _QuickActionCard(
                              width: cardWidth,
                              icon: Icons.group_add_outlined,
                              title: 'Novo grupo',
                              subtitle: 'Reunir equipe e agentes em uma sala',
                              onTap: () =>
                                  _navigate(context, '/rooms/newgroup'),
                            ),
                            _QuickActionCard(
                              width: cardWidth,
                              icon: Icons.workspaces_outline,
                              title: 'Novo espaço',
                              subtitle: 'Organizar projetos e salas por área',
                              onTap: () =>
                                  _navigate(context, '/rooms/newspace'),
                            ),
                            _QuickActionCard(
                              width: cardWidth,
                              icon: Icons.tune_rounded,
                              title: 'Configurações',
                              subtitle:
                                  'Perfil, tema, notificações e dispositivos',
                              onTap: () =>
                                  _navigate(context, '/rooms/settings'),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: NeuramaGradientBar(),
          ),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatefulWidget {
  final double width;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.width,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  State<_QuickActionCard> createState() => _QuickActionCardState();
}

class _QuickActionCardState extends State<_QuickActionCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark
        ? NeuramaPalette.jacarandaCard
        : NeuramaPalette.pureWhite;
    final borderColor = _hovered
        ? NeuramaPalette.violet
        : (isDark
              ? NeuramaPalette.violetDarkBorder
              : NeuramaPalette.violetBorder);
    final iconBg = isDark
        ? NeuramaPalette.violet.withValues(alpha: 0.24)
        : NeuramaPalette.violetSoft;
    final iconColor = isDark
        ? NeuramaPalette.violetLight
        : NeuramaPalette.violet;
    final titleColor = isDark
        ? NeuramaPalette.paperWhite
        : NeuramaPalette.jacaranda;
    final subtitleColor = isDark
        ? NeuramaPalette.mutedDark
        : NeuramaPalette.mutedLight;

    return SizedBox(
      width: widget.width,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: 1),
            boxShadow: [
              BoxShadow(
                color: _hovered
                    ? NeuramaPalette.violet.withValues(
                        alpha: isDark ? 0.25 : 0.14,
                      )
                    : Colors.black.withValues(alpha: isDark ? 0.28 : 0.05),
                blurRadius: _hovered ? 20 : 12,
                offset: Offset(0, _hovered ? 8 : 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onTap,
              splashColor: NeuramaPalette.violet.withValues(alpha: 0.10),
              hoverColor: Colors.transparent,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: iconBg,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(widget.icon, size: 20, color: iconColor),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      widget.title,
                      style: TextStyle(
                        fontFamily: NeuramaPalette.bodyFont,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: titleColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: NeuramaPalette.bodyFont,
                        fontSize: 12.5,
                        height: 1.35,
                        color: subtitleColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
