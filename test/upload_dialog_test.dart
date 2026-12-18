import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kuebiko_web_client/dialogs/upload_dialog.dart';

import 'fakes.dart';

const mb = 1024 * 1024;

/// A picked file of which the dialog only asks name and size.
final class SizedFile extends PlatformFile {
  SizedFile(this.name, this.size);

  @override
  final String name;
  final int size;

  @override
  Uri get uri => Uri.parse('blob:$name');

  @override
  int? lengthSync() => size;

  @override
  Future<int?> length() async => size;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class Picker extends FilePickerPlatform {
  Picker(this.files);

  final List<PlatformFile> files;

  @override
  Future<List<PlatformFile>> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => files;
}

void main() {
  Future<void> pick(
    WidgetTester tester,
    List<PlatformFile> files, {
    required bool inBrowser,
  }) async {
    final state = await openApp(tester, '/', server: FakeServer());
    FilePickerPlatform.instance = Picker(files);
    showDialog<void>(
      context: tester.element(find.byType(Scaffold).first),
      builder: (_) =>
          UploadDialog(library: state.libraries.first, inBrowser: inBrowser),
    );
    await settle(tester);
    await tap(tester, find.byIcon(Icons.upload_file_outlined));
    for (final file in files) {
      expect(find.text(file.name), findsOneWidget);
    }
  }

  testWidgets('the browser warns of very large files and still uploads them', (
    tester,
  ) async {
    await pick(tester, [
      SizedFile('big.cbz', 1700 * mb),
      SizedFile('small.cbz', 27 * mb),
    ], inBrowser: true);

    expect(
      find.textContaining('Eine Datei ist sehr groß (bis zu 1.7 GB)'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.warning_amber_outlined), findsOneWidget);
    expect(find.text('27 MB'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Hochladen'))
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('no warning below the limit', (tester) async {
    await pick(tester, [SizedFile('small.cbz', 499 * mb)], inBrowser: true);

    expect(find.textContaining('sehr groß'), findsNothing);
  });

  testWidgets('no warning outside a browser', (tester) async {
    await pick(tester, [SizedFile('big.cbz', 1700 * mb)], inBrowser: false);

    expect(find.textContaining('sehr groß'), findsNothing);
    expect(find.byIcon(Icons.warning_amber_outlined), findsNothing);
  });
}
