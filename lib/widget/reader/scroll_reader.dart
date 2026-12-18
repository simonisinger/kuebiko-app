import 'package:flutter/material.dart';

/// Content in one long column that scrolls up. It opens at any item without knowing the height of the
/// ones before: they grow upwards from there.
class ScrollReader extends StatefulWidget {
  const ScrollReader({
    super.key,
    required this.start,
    required this.count,
    required this.builder,
    required this.onItem,
    required this.onTap,
    this.maxWidth = double.infinity,
    this.line = 0,
  });

  final int start;
  final int count;
  final IndexedWidgetBuilder builder;

  /// The item that is read, whether the end is visible and whether scrolling has stopped.
  final void Function(int item, {required bool atEnd, required bool settled}) onItem;
  final VoidCallback onTap;
  final double maxWidth;

  /// Where the item that is read lies, as part of the height: 0 is the upper edge.
  final double line;

  @override
  State<ScrollReader> createState() => ScrollReaderState();
}

class ScrollReaderState extends State<ScrollReader> {
  static const _after = ValueKey('after');

  late int _anchor = widget.start;
  var _controller = ScrollController();
  final Map<int, BuildContext> _items = {};

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Shows [item] at the upper edge.
  void jump(int item) {
    final old = _controller;
    setState(() {
      _anchor = item.clamp(0, widget.count - 1);
      _controller = ScrollController();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  /// One screen further; a little of the old one stays visible.
  void step(bool forward) => move((forward ? .88 : -.88) * _controller.position.viewportDimension);

  void move(double distance) {
    final position = _controller.position;
    final target = (position.pixels + distance).clamp(position.minScrollExtent, position.maxScrollExtent);
    if (target == position.pixels) return _report(settled: true);
    if (MediaQuery.disableAnimationsOf(context)) return _controller.jumpTo(target);
    _controller.animateTo(target, duration: const Duration(milliseconds: 260), curve: Curves.easeOut);
  }

  bool _waiting = false;
  bool _settled = false;

  /// Looks after the next frame, when the items lie where they were scrolled to.
  void _report({required bool settled}) {
    _settled = settled;
    if (_waiting) return;
    _waiting = true;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        _waiting = false;
        if (mounted) _look(settled: _settled);
      })
      ..ensureVisualUpdate();
  }

  void _look({required bool settled}) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !_controller.hasClients) return;
    final line = box.size.height * widget.line + 1;
    int? item;
    for (final MapEntry(key: index, value: context) in _items.entries) {
      final rendered = context.findRenderObject();
      if (rendered is! RenderBox || !rendered.attached || !rendered.hasSize) continue;
      final bottom = rendered.localToGlobal(Offset(0, rendered.size.height), ancestor: box).dy;
      if (bottom > line && (item == null || index < item)) item = index;
    }
    final atEnd = _controller.position.extentAfter <= 1;
    widget.onItem(item ?? widget.count - 1, atEnd: atEnd, settled: settled);
  }

  bool _scrolled(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    if (notification is ScrollUpdateNotification) _report(settled: false);
    if (notification is ScrollEndNotification) _report(settled: true);
    return false;
  }

  Widget _item(int index) => Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: widget.maxWidth),
      child: _Item(
        key: ValueKey(index),
        index: index,
        items: _items,
        child: SizedBox(width: double.infinity, child: Builder(builder: (context) => widget.builder(context, index))),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      child: NotificationListener<ScrollNotification>(
        onNotification: _scrolled,
        child: ScrollConfiguration(
          // its size would change all the time; the slider below shows the place
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          child: CustomScrollView(
            key: ObjectKey(_controller),
            controller: _controller,
            center: _after,
            slivers: [
              SliverList.builder(itemCount: _anchor, itemBuilder: (_, index) => _item(_anchor - 1 - index)),
              SliverList.builder(
                key: _after,
                itemCount: widget.count - _anchor,
                itemBuilder: (_, index) => _item(_anchor + index),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tells where an item is while it is on the screen or near it.
class _Item extends StatefulWidget {
  const _Item({super.key, required this.index, required this.items, required this.child});

  final int index;
  final Map<int, BuildContext> items;
  final Widget child;

  @override
  State<_Item> createState() => _ItemState();
}

class _ItemState extends State<_Item> {
  @override
  void initState() {
    super.initState();
    widget.items[widget.index] = context;
  }

  @override
  void dispose() {
    if (widget.items[widget.index] == context) widget.items.remove(widget.index);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
