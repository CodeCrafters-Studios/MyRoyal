import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:MyRoyal/base/design/colors.dart';
import 'package:MyRoyal/base/festive/festive_config.dart';

/// Home header backdrop: the normal gradient, then the holiday image under a
/// dark scrim (so header text stays readable), then a one-shot Lottie, with
/// [child] always on top. Anything that fails to load just disappears.
class FestiveHeaderBackground extends StatelessWidget {
  const FestiveHeaderBackground({super.key, this.theme, required this.child});

  static const scrimKey = Key('festive-header-scrim');
  static const scrimOpacity = 0.35;

  final FestiveTheme? theme;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final imageUrl = theme?.headerImageUrl;
    final lottieUrl = theme?.headerLottieUrl;
    return Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [primary, primary2],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
            ),
          ),
        ),
        if (imageUrl != null) ...[
          Positioned.fill(
            child: CachedNetworkImage(
              imageUrl: imageUrl,
              fit: BoxFit.cover,
              fadeInDuration: const Duration(milliseconds: 300),
              placeholder: (_, __) => const SizedBox.shrink(),
              errorWidget: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
          Positioned.fill(
            child: ColoredBox(
              key: scrimKey,
              color: Colors.black.withValues(alpha: scrimOpacity),
            ),
          ),
        ],
        if (lottieUrl != null)
          Positioned.fill(
            child: IgnorePointer(
              child: Lottie.network(
                lottieUrl,
                repeat: false,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ),
        child,
      ],
    );
  }
}
