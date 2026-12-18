/// Runs [work] for every item, at most [limit] at the same time, and starts them in the order of [items].
/// A failing item does not stop the others; [work] reports its own errors.
Future<void> runLimited<T>(List<T> items, int limit, Future<void> Function(T item) work) async {
  var next = 0;
  Future<void> lane() async {
    while (next < items.length) {
      final item = items[next++];
      try {
        await work(item);
      } catch (_) {
        // reported by work itself
      }
    }
  }

  await Future.wait([for (var i = 0; i < limit.clamp(1, items.isEmpty ? 1 : items.length); i++) lane()]);
}
