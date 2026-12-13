import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../l10n.dart';
import '../theme/kuebiko_theme.dart';

/// A book cover in portrait format with the reading state on it.
class Cover extends StatelessWidget {
  const Cover({super.key, required this.book, this.showState = true, this.radius = 6});

  static const aspectRatio = 2 / 3;

  final Book book;
  final bool showState;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CoverImage(book: book),
            if (showState && book.isReading && book.maxPage > 0)
              Align(
                alignment: Alignment.bottomCenter,
                child: ReadingBar(value: book.progress),
              ),
            if (showState && book.isFinished) const Positioned(right: 6, bottom: 6, child: FinishedMark()),
          ],
        ),
      ),
    );
  }
}

class ReadingBar extends StatelessWidget {
  const ReadingBar({super.key, required this.value, this.height = 5, this.track = Brand.background});

  final double value;
  final double height;
  final Color track;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.percentRead((value * 100).round()),
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: ColoredBox(
          color: track,
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: value,
            child: const ColoredBox(color: Brand.highlight),
          ),
        ),
      ),
    );
  }
}

class FinishedMark extends StatelessWidget {
  const FinishedMark({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.finished,
      child: const DecoratedBox(
        decoration: BoxDecoration(
          color: Brand.finished,
          shape: BoxShape.circle,
          border: Border.fromBorderSide(BorderSide(color: Brand.background, width: 2)),
        ),
        child: Padding(
          padding: EdgeInsets.all(3),
          child: Icon(Icons.check, size: 16, color: Colors.white),
        ),
      ),
    );
  }
}

/// The picture of the provider; until it is there, and for books without one, a drawn cover.
class CoverImage extends StatelessWidget {
  const CoverImage({super.key, required this.book, this.withText = true});

  final Book book;
  final bool withText;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: AppScope.read(context).coverOf(book),
      builder: (context, snapshot) {
        final drawn = CoverArt(book: book, withText: withText);
        final bytes = snapshot.data;
        if (bytes == null || bytes.isEmpty) return drawn;
        return Image.memory(
          bytes,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          gaplessPlayback: true,
          excludeFromSemantics: true,
          frameBuilder: (_, image, frame, atOnce) => atOnce || frame != null ? image : drawn,
          errorBuilder: (_, _, _) => drawn,
        );
      },
    );
  }
}

/// Volumes of a series share their pattern.
class CoverArt extends StatelessWidget {
  const CoverArt({super.key, required this.book, this.withText = true});

  final Book book;
  final bool withText;

  static const _pairs = CoverPattern._pairs;

  @override
  Widget build(BuildContext context) {
    final seed = book.seriesId ?? book.id * 5 + 3;
    final (_, ink) = _pairs[seed % _pairs.length];
    final title = book.number == null ? book.name : book.name.replaceFirst(RegExp(r' [\d.]+$'), '');
    // long words get smaller instead of breaking
    final longest = title.split(' ').fold(0, (length, word) => word.length > length ? word.length : length);
    final titleSize = longest > 13 ? 11.5 * 13 / longest : 11.5;
    TextStyle style(double size, double height) => TextStyle(
      fontFamily: 'Roboto Condensed',
      fontWeight: FontWeight.w700,
      fontSize: size,
      height: height,
      color: ink,
    );

    return CoverPattern(
      seed: seed,
      volume: (book.number ?? 1).toInt(),
      child: !withText
          ? null
          : LayoutBuilder(
              builder: (context, box) {
                final unit = box.maxWidth / 100;
                return Padding(
                  padding: EdgeInsets.all(8 * unit),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        textScaler: TextScaler.noScaling,
                        style: style(titleSize * unit, 1.05),
                      ),
                      if (book.number != null)
                        Text('${book.number}', textScaler: TextScaler.noScaling, style: style(26 * unit, 1.2)),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class CoverPattern extends StatelessWidget {
  const CoverPattern({super.key, required this.seed, this.volume = 1, this.child});

  static const _pairs = [
    (Brand.shadow, Brand.shadow2),
    (Brand.highlight, Brand.background),
    (Brand.font, Brand.shadow2),
    (Brand.shadow2, Brand.font),
    (Brand.background, Brand.highlight),
    (Brand.shadow, Brand.background),
  ];

  final int seed;
  final int volume;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final (ground, ink) = _pairs[seed % _pairs.length];
    return CustomPaint(
      painter: _Pattern(seed: seed, volume: volume, ground: ground, ink: ink),
      child: child,
    );
  }
}

class _Pattern extends CustomPainter {
  const _Pattern({required this.seed, required this.volume, required this.ground, required this.ink});

  final int seed;
  final int volume;
  final Color ground;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, Paint()..color = ground);
    final fill = Paint()..color = ink.withValues(alpha: .34);
    final line = Paint()
      ..color = ink.withValues(alpha: .55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * .02;
    final shift = volume * .07;
    switch (seed % 4) {
      case 0: // rising circles
        for (var i = 0; i < 5; i++) {
          final center = Offset(w * (.2 + shift + i * .12), h * (.98 - i * .07));
          canvas.drawCircle(center, w * (.5 - i * .08), i.isEven ? fill : line);
        }
      case 1: // hills
        for (var i = 0; i < 3; i++) {
          final top = h * (.6 + i * .13);
          final path = Path()
            ..moveTo(0, top + h * .06)
            ..quadraticBezierTo(w * (.25 + shift), top - h * .14, w * .6, top + h * .04)
            ..quadraticBezierTo(w * .85, top + h * .12, w, top - h * .03)
            ..lineTo(w, h)
            ..lineTo(0, h)
            ..close();
          canvas.drawPath(path, fill);
        }
        canvas.drawCircle(Offset(w * (.72 - shift * .6), h * .5), w * .11, line);
      case 2: // stripes
        for (var i = 0; i < 7; i++) {
          final x = w * (i * .22 - .3 + shift);
          final path = Path()
            ..moveTo(x, h)
            ..lineTo(x + w * .5, h * .5)
            ..lineTo(x + w * .6, h * .5)
            ..lineTo(x + w * .1, h)
            ..close();
          canvas.drawPath(path, fill);
        }
      default: // windows
        for (var row = 0; row < 4; row++) {
          for (var column = 0; column < 4; column++) {
            final box = Rect.fromLTWH(w * (.09 + column * .215), h * (.52 + row * .115), w * .17, h * .085);
            canvas.drawRect(box, (row * 4 + column + volume) % 3 == 0 ? fill : line);
          }
        }
    }
  }

  @override
  bool shouldRepaint(_Pattern old) =>
      old.seed != seed || old.volume != volume || old.ground != ground || old.ink != ink;
}
