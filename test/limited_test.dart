import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kuebiko_web_client/services/storage/limited.dart';

void main() {
  test('uploads run side by side, but never more than the limit', () async {
    final started = <int>[];
    var running = 0, most = 0;
    final waiting = <Completer<void>>[];
    final done = runLimited(List.generate(7, (i) => i), 3, (i) async {
      started.add(i);
      running++;
      most = most > running ? most : running;
      final finish = Completer<void>();
      waiting.add(finish);
      await finish.future;
      running--;
      if (i == 4) throw StateError('one fails'); // the others go on
    });
    await pumpEventQueue();
    expect(started, [0, 1, 2]);
    while (waiting.isNotEmpty) {
      waiting.removeAt(0).complete();
      await pumpEventQueue();
    }
    await done;
    expect(started, [0, 1, 2, 3, 4, 5, 6]);
    expect(most, 3);
  });

  test('fewer files than the limit and no files at all', () async {
    final seen = <String>[];
    await runLimited(['a'], 3, (s) async => seen.add(s));
    await runLimited(<String>[], 3, (s) async => seen.add(s));
    expect(seen, ['a']);
  });
}
