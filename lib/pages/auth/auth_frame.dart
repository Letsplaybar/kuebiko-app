import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../theme/brand.dart';
import '../../widget/cover/cover.dart';
import '../../widget/cover/cover_pattern.dart';

/// The frame of the pages before the login: a wall of covers next to a form.
class AuthFrame extends StatelessWidget {
  const AuthFrame({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final form = Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!wide) ...[
                Text('Kuebiko', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 28),
              ],
              Text(title, style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 24),
              ...children,
            ],
          ),
        ),
      ),
    );
    return Scaffold(
      body: SafeArea(
        child: wide
            ? Row(
                children: [
                  const Expanded(flex: 5, child: _CoverWall()),
                  Expanded(flex: 4, child: form),
                ],
              )
            : form,
      ),
    );
  }
}

/// Decoration only: nothing is known about books before the login.
class _CoverWall extends StatelessWidget {
  const _CoverWall();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: ClipRect(
        child: ColoredBox(
          color: Brand.font,
          child: LayoutBuilder(
            builder: (context, box) {
              const gap = 16.0;
              final width = (box.maxWidth - gap * 2) / 3.4;
              final rows = (box.maxHeight * 1.4 / (width * 1.5 + gap)).ceil() + 1;
              return Stack(
                fit: StackFit.expand,
                children: [
                  OverflowBox(
                    maxWidth: double.infinity,
                    maxHeight: double.infinity,
                    child: Transform.rotate(
                      angle: -.12,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var row = 0; row < rows; row++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: gap),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  for (var column = 0; column < 5; column++)
                                    Padding(
                                      padding: const EdgeInsets.only(right: gap),
                                      child: SizedBox(
                                        width: width,
                                        child: _DrawnCover(row * 11 + column * 7),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  ColoredBox(color: Brand.font.withValues(alpha: .35)),
                  const Positioned(
                    left: 36,
                    bottom: 32,
                    child: Text(
                      'Kuebiko',
                      style: TextStyle(
                        fontFamily: 'Roboto Condensed',
                        fontWeight: FontWeight.w700,
                        fontSize: 48,
                        color: Brand.background,
                        shadows: [Shadow(color: Brand.font, blurRadius: 24)],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _DrawnCover extends StatelessWidget {
  const _DrawnCover(this.seed);

  final int seed;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: Cover.aspectRatio,
    child: ClipRRect(borderRadius: BorderRadius.circular(6), child: CoverPattern(seed: seed % 23, volume: seed % 5)),
  );
}
