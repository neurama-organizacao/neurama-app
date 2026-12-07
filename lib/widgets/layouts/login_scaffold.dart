// SPDX-FileCopyrightText: 2019-Present Christian Kußowski
// SPDX-FileCopyrightText: 2019-Present Contributors to FluffyChat
// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/config/app_config.dart';
import 'package:fluffychat/config/neurama_palette.dart';
import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/platform_infos.dart';
import 'package:fluffychat/widgets/neurama_brand_mark.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher_string.dart';

class LoginScaffold extends StatelessWidget {
  final Widget body;
  final AppBar? appBar;
  final Widget? bottomNavigationBar;

  const LoginScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.bottomNavigationBar,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobileMode = !FluffyThemes.isColumnModeByWidth(
          constraints.maxWidth,
        );
        final canvasColor = isDark
            ? NeuramaPalette.jacarandaDeep
            : NeuramaPalette.canvasBg;
        if (isMobileMode) {
          return Scaffold(
            key: const Key('LoginScaffold'),
            backgroundColor: canvasColor,
            extendBodyBehindAppBar: true,
            appBar: appBar,
            body: Stack(
              children: [
                const Positioned.fill(child: NeuramaPixelDecor()),
                SafeArea(child: body),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: NeuramaGradientBar(),
                ),
              ],
            ),
            bottomNavigationBar: bottomNavigationBar,
          );
        }
        return ColoredBox(
          color: canvasColor,
          child: Stack(
            children: [
              const Positioned.fill(child: NeuramaPixelDecor()),
              Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 16),
                    Expanded(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                AppConfig.borderRadius,
                              ),
                              border: Border.all(
                                color: theme.colorScheme.outlineVariant,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: isDark
                                      ? Colors.black.withValues(alpha: 0.35)
                                      : NeuramaPalette.jacaranda.withValues(
                                          alpha: 0.08,
                                        ),
                                  blurRadius: 32,
                                  offset: const Offset(0, 12),
                                ),
                              ],
                            ),
                            child: Material(
                              color: isDark
                                  ? NeuramaPalette.jacarandaSurface
                                  : NeuramaPalette.pureWhite,
                              borderRadius: BorderRadius.circular(
                                AppConfig.borderRadius,
                              ),
                              clipBehavior: Clip.hardEdge,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 460,
                                  maxHeight: 660,
                                ),
                                child: Scaffold(
                                  key: const Key('LoginScaffold'),
                                  backgroundColor: isDark
                                      ? NeuramaPalette.jacarandaSurface
                                      : NeuramaPalette.pureWhite,
                                  resizeToAvoidBottomInset: false,
                                  appBar: appBar,
                                  body: SafeArea(child: body),
                                  bottomNavigationBar: bottomNavigationBar,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const _PrivacyButtons(
                      mainAxisAlignment: MainAxisAlignment.center,
                    ),
                    const NeuramaGradientBar(),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PrivacyButtons extends StatelessWidget {
  final MainAxisAlignment mainAxisAlignment;
  const _PrivacyButtons({required this.mainAxisAlignment});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labelStyle = TextStyle(color: theme.colorScheme.onSurfaceVariant);
    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Row(
          mainAxisAlignment: mainAxisAlignment,
          children: [
            TextButton(
              onPressed: () => launchUrlString(AppSettings.website.value),
              child: Text(L10n.of(context).website, style: labelStyle),
            ),
            TextButton(
              onPressed: () => launchUrlString(AppConfig.supportUrl),
              child: Text(L10n.of(context).help, style: labelStyle),
            ),
            TextButton(
              onPressed: () => launchUrlString(AppSettings.privacyPolicy.value),
              child: Text(L10n.of(context).privacy, style: labelStyle),
            ),
            TextButton(
              onPressed: () => PlatformInfos.showDialog(context),
              child: Text(L10n.of(context).about, style: labelStyle),
            ),
          ],
        ),
      ),
    );
  }
}
