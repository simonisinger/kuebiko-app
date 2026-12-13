import 'dart:math';

import 'package:flutter/material.dart';

/// Shows pages like a book: the paper curls, follows the finger and shows its back. With [spread]
/// two pages lie side by side and a leaf turns over the spine.
///
/// Everything is calculated for a book that reads from left to right. With [rightToLeft] the whole
/// picture is mirrored and each page is mirrored back.
class PageTurner extends StatefulWidget {
  const PageTurner({
    super.key,
    required this.page,
    required this.pageCount,
    required this.onPage,
    required this.onTapMiddle,
    required this.builder,
    required this.paper,
    this.spread = false,
    this.rightToLeft = false,
    this.pageAspect,
  });

  final int page;
  final int pageCount;
  final ValueChanged<int> onPage;

  /// The edges turn the page, the middle is free for the surface around.
  final VoidCallback onTapMiddle;

  /// The content of a page; it gets the size of one page.
  final Widget Function(BuildContext context, int page) builder;
  final Color paper;
  final bool spread;
  final bool rightToLeft;

  /// Width by height of a page; without it a page takes all the room.
  final double? pageAspect;

  @override
  State<PageTurner> createState() => PageTurnerState();
}

class PageTurnerState extends State<PageTurner> with SingleTickerProviderStateMixin {
  /// 0: the leaf lies flat, 1: it is turned over.
  late final _turn = AnimationController(vsync: this);

  /// `null` while no leaf moves.
  bool? _forward;
  bool _fromTop = false;
  bool _dragging = false;
  double _dragged = 0;
  double _leafWidth = 1;

  /// Ahead of `widget.page` until the next build, which matters for fast taps.
  late int _page = widget.page;

  @override
  void didUpdateWidget(PageTurner old) {
    super.didUpdateWidget(old);
    _page = widget.page;
  }

  int get _step => widget.spread ? 2 : 1;

  /// The first visible page. A spread always starts with an odd one, like in a printed book.
  int get _first => widget.spread ? (_page - 1) ~/ 2 * 2 + 1 : _page;

  bool _possible(bool forward) => forward ? _first + _step <= widget.pageCount : _first > 1;

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  void next() => _start(true);
  void previous() => _start(false);

  void _start(bool forward) {
    _settle();
    if (!_possible(forward)) return;
    if (MediaQuery.disableAnimationsOf(context)) return _arrive(forward);
    setState(() {
      _forward = forward;
      _fromTop = false;
    });
    _turn.value = forward ? 0 : 1;
    _release(complete: true);
  }

  /// Ends a running turn at once, so that fast taps are not lost.
  void _settle() {
    final forward = _forward;
    if (forward == null) return;
    _turn.stop();
    _forward = null;
    if (_completing) _arrive(forward);
    _completing = false;
  }

  bool _completing = false;

  void _arrive(bool forward) {
    final first = _first + (forward ? _step : -_step);
    // the last spread counts as read to the end
    _page = first + _step - 1 >= widget.pageCount ? widget.pageCount : max(1, first);
    widget.onPage(_page);
  }

  Future<void> _release({required bool complete}) async {
    final forward = _forward!;
    _completing = complete;
    final target = forward == complete ? 1.0 : 0.0;
    final rest = (target - _turn.value).abs();
    try {
      await _turn
          .animateTo(
            target,
            duration: Duration(milliseconds: 180 + (420 * rest).round()),
            curve: rest > .8 ? Curves.easeInOutSine : Curves.easeOutSine,
          )
          .orCancel;
    } on TickerCanceled {
      return; // another turn took over
    }
    if (!mounted) return;
    setState(() => _forward = null);
    _completing = false;
    if (complete) _arrive(forward);
  }

  void _dragStart(DragStartDetails details, double height) {
    _settle();
    _dragging = true;
    _dragged = 0;
    _fromTop = details.localPosition.dy < height / 3;
  }

  void _dragUpdate(DragUpdateDetails details) {
    // distance towards the next page
    _dragged += widget.rightToLeft ? details.delta.dx : -details.delta.dx;
    if (_forward == null) {
      if (_dragged == 0 || !_possible(_dragged > 0)) return;
      setState(() => _forward = _dragged > 0);
    }
    // the corner of the paper stays at the finger
    final corner = _forward!
        ? _leafWidth - max(0, _dragged)
        : -_leafWidth + max(0, -_dragged) * (widget.spread ? 1 : 1.6);
    _turn.value = acos((corner / _leafWidth).clamp(-1, 1)) / pi;
  }

  void _dragEnd(double velocity) {
    // a tap also cancels a drag, which must not stop the turn it started
    if (!_dragging) return;
    _dragging = false;
    final forward = _forward;
    if (forward == null) return;
    final speed = (widget.rightToLeft ? velocity : -velocity) * (forward ? 1 : -1);
    final turned = forward ? _turn.value : 1 - _turn.value;
    _release(complete: speed > 250 || (turned > .3 && speed > -250));
  }

  void _tap(TapUpDetails details, double width) {
    final part = details.localPosition.dx / width;
    if (part >= .28 && part <= .72) return widget.onTapMiddle();
    _start((part > .72) != widget.rightToLeft);
  }

  Widget _paperOf(int page) {
    final empty = page < 1 || page > widget.pageCount;
    Widget content = ColoredBox(
      color: widget.paper,
      child: empty ? const SizedBox.expand() : widget.builder(context, page),
    );
    if (widget.rightToLeft) content = Transform.flip(flipX: true, child: content);
    return RepaintBoundary(child: content);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        final pages = widget.spread ? 2 : 1;
        var leaf = Size(size.width / pages, size.height);
        if (widget.pageAspect case final aspect?) {
          final width = min(leaf.width, leaf.height * aspect);
          leaf = Size(width, width / aspect);
        }
        _leafWidth = leaf.width;
        Widget book = ClipRect(
          child: AnimatedBuilder(animation: _turn, builder: (context, _) => _book(leaf)),
        );
        if (widget.rightToLeft) book = Transform.flip(flipX: true, child: book);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) => _tap(details, size.width),
          onHorizontalDragStart: (details) => _dragStart(details, size.height),
          onHorizontalDragUpdate: _dragUpdate,
          onHorizontalDragEnd: (details) => _dragEnd(details.primaryVelocity ?? 0),
          onHorizontalDragCancel: () => _dragEnd(0),
          child: Center(
            child: SizedBox(width: leaf.width * pages, height: leaf.height, child: book),
          ),
        );
      },
    );
  }

  Widget _book(Size leaf) {
    final forward = _forward;
    // the first page on the left (or only) side before the leaf turns
    final first = forward == false ? _first - _step : _first;
    final spread = widget.spread;
    final left = spread ? leaf.width : 0.0;

    Widget at(double x, Widget child) =>
        Positioned(left: x, top: 0, width: leaf.width, height: leaf.height, child: child);

    // below the moving leaf, which covers the middle of the book
    final spine = Positioned.fill(
      child: IgnorePointer(
        child: CustomPaint(painter: _Spine(dark: widget.paper.computeLuminance() < .2)),
      ),
    );
    final layers = <Widget>[if (spread) at(0, _paperOf(first))];
    if (forward == null) {
      layers.add(at(left, _paperOf(spread ? first + 1 : first)));
      if (spread) layers.add(spine);
    } else {
      final fold = PageFold(leaf, _turn.value, fromTop: _fromTop);
      final front = _paperOf(spread ? first + 1 : first);
      final back = spread
          ? Transform.flip(flipX: true, child: _paperOf(first + 2))
          // thin paper: the print shines through
          : Stack(
              fit: StackFit.expand,
              children: [
                front,
                ColoredBox(color: widget.paper.withValues(alpha: .86)),
              ],
            );
      layers.addAll([
        at(left, _paperOf(spread ? first + 3 : first + 1)),
        at(left, ClipPath(clipper: _Clip(fold.flat), child: front)),
        if (spread) spine,
        at(left, IgnorePointer(child: CustomPaint(painter: _Shadows(fold)))),
        at(
          left,
          Transform(
            transform: fold.mirror,
            child: ClipPath(clipper: _Clip(fold.lifted), child: back),
          ),
        ),
        at(left, IgnorePointer(child: CustomPaint(painter: _Curl(fold, widget.paper)))),
      ]);
    }
    return Stack(clipBehavior: Clip.none, children: layers);
  }
}

/// The geometry of a leaf whose corner is pulled over. The fold is the line in the middle between
/// the corner and where it is now; the part beyond it lies mirrored on the rest.
class PageFold {
  PageFold(this.size, double progress, {bool fromTop = false}) {
    final w = size.width, h = size.height;
    final t = progress.clamp(.0001, 1.0);
    final corner = Offset(w, fromTop ? 0 : h);
    // the corner moves on a flat arc around the spine, so the paper never tears off there
    final lift = w * .28 * sin(pi * t) * (fromTop ? 1 : -1);
    final pulled = Offset(w * cos(pi * t), corner.dy + lift);

    middle = (corner + pulled) / 2;
    final way = corner - pulled;
    normal = way / way.distance;

    final page = [Offset.zero, Offset(w, 0), Offset(w, h), Offset(0, h)];
    flat = _path(_cut(page, keepLifted: false));
    final liftedPoints = _cut(page, keepLifted: true);
    lifted = _path(liftedPoints);
    flap = _path([for (final point in liftedPoints) reflect(point)]);

    // p - 2 ((p - m) n) n
    final nx = normal.dx, ny = normal.dy;
    final d = middle.dx * nx + middle.dy * ny;
    mirror = Matrix4.identity()
      ..setEntry(0, 0, 1 - 2 * nx * nx)
      ..setEntry(0, 1, -2 * nx * ny)
      ..setEntry(1, 0, -2 * nx * ny)
      ..setEntry(1, 1, 1 - 2 * ny * ny)
      ..setEntry(0, 3, 2 * d * nx)
      ..setEntry(1, 3, 2 * d * ny);
  }

  final Size size;

  /// A point of the fold and the direction towards the pulled corner.
  late final Offset middle;
  late final Offset normal;

  /// What still lies flat, what is lifted, and where the lifted part is now.
  late final Path flat;
  late final Path lifted;
  late final Path flap;
  late final Matrix4 mirror;

  double _side(Offset p) => (p.dx - middle.dx) * normal.dx + (p.dy - middle.dy) * normal.dy;

  Offset reflect(Offset p) => p - normal * (2 * _side(p));

  List<Offset> _cut(List<Offset> polygon, {required bool keepLifted}) {
    double inside(Offset p) => keepLifted ? _side(p) : -_side(p);
    final result = <Offset>[];
    for (var i = 0; i < polygon.length; i++) {
      final a = polygon[i], b = polygon[(i + 1) % polygon.length];
      final da = inside(a), db = inside(b);
      if (da >= 0) result.add(a);
      if ((da > 0 && db < 0) || (da < 0 && db > 0)) result.add(a + (b - a) * (da / (da - db)));
    }
    return result;
  }

  static Path _path(List<Offset> points) => points.length < 3 ? Path() : (Path()..addPolygon(points, true));
}

class _Clip extends CustomClipper<Path> {
  const _Clip(this.path);

  final Path path;

  @override
  Path getClip(Size size) => path;

  @override
  bool shouldReclip(_Clip old) => old.path != path;
}

/// What the lifted paper darkens: the page below it and the page it lies on.
class _Shadows extends CustomPainter {
  const _Shadows(this.fold);

  final PageFold fold;

  @override
  void paint(Canvas canvas, Size size) {
    final reach = size.width * .12;
    canvas.save();
    canvas.clipPath(fold.lifted);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = _along(fold.middle, fold.middle + fold.normal * reach, [
          Colors.black.withValues(alpha: .34),
          Colors.transparent,
        ]),
    );
    canvas.restore();
    canvas.drawPath(
      fold.flap,
      Paint()
        ..color = Colors.black.withValues(alpha: .38)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, size.width * .025),
    );
  }

  @override
  bool shouldRepaint(_Shadows old) => old.fold != fold;
}

/// Light and shade on the back of the lifted paper, which make it look round at the fold.
class _Curl extends CustomPainter {
  const _Curl(this.fold, this.paper);

  final PageFold fold;
  final Color paper;

  @override
  void paint(Canvas canvas, Size size) {
    final dark = paper.computeLuminance() < .2;
    final reach = size.width * .22;
    canvas.save();
    canvas.clipPath(fold.flap);
    canvas.drawPaint(
      Paint()
        ..shader = _along(
          fold.middle,
          fold.middle - fold.normal * reach,
          [
            Colors.black.withValues(alpha: .26),
            Colors.white.withValues(alpha: dark ? .10 : .42),
            Colors.black.withValues(alpha: .07),
            Colors.black.withValues(alpha: .03),
          ],
          const [0, .28, .7, 1],
        ),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Curl old) => old.fold != fold || old.paper != paper;
}

/// The valley in the middle of an open book.
class _Spine extends CustomPainter {
  const _Spine({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.width / 2, reach = size.width * .05;
    final shade = Colors.black.withValues(alpha: dark ? .45 : .20);
    canvas.drawRect(
      Rect.fromLTRB(middle - reach, 0, middle + reach, size.height),
      Paint()
        ..shader = _along(
          Offset(middle - reach, 0),
          Offset(middle + reach, 0),
          [Colors.transparent, shade, Colors.transparent],
          const [0, .5, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(_Spine old) => old.dark != dark;
}

Shader _along(Offset from, Offset to, List<Color> colors, [List<double>? stops]) {
  // an alignment gradient needs a box; this one runs exactly between two points
  final box = Rect.fromPoints(from, to).inflate(1);
  Alignment at(Offset p) =>
      Alignment((p.dx - box.center.dx) / (box.width / 2), (p.dy - box.center.dy) / (box.height / 2));
  return LinearGradient(begin: at(from), end: at(to), colors: colors, stops: stops).createShader(box);
}
