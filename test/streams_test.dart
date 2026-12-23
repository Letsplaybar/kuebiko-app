import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show Formats;
import 'package:kuebiko_web_client/services/ebook/ebook.dart';
import 'package:kuebiko_web_client/services/ebook/open_epub.dart';
import 'package:kuebiko_web_client/data/app_state.dart';

import 'fakes.dart';

/// Saves like a phone or a computer: piece by piece, never as one block of bytes (#68).
class StreamingPicker extends FilePickerPlatform {
  final List<int> chunkSizes = [];
  String? fileName;

  @override
  bool get supportsSaveFileFromStream => true;

  @override
  Future<Uri?> saveFileFromStream({
    required String fileName,
    required Stream<Uint8List> data,
    required String mimeType,
    String? dialogTitle,
    String? initialDirectory,
    Function(FilePickerStatus)? onFileSaving,
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    this.fileName = fileName;
    await for (final chunk in data) {
      chunkSizes.add(chunk.length);
    }
    return Uri.file('/downloads/$fileName');
  }

  // saveFile, which takes the whole file, is left to the base, which does not implement it
}

void main() {
  test('an EPUB is read from its file like from memory (#68)', () async {
    const path = 'test/assets/novel.epub';
    final inMemory = await openEpub(File(path).openRead(), File(path).lengthSync());
    final fromFile = await openEpubAt(path);
    expect(fromFile.Title, inMemory.Title);
    expect(fromFile.Schema!.Package!.Spine!.Items!.length, inMemory.Schema!.Package!.Spine!.Items!.length);
    expect(fromFile.Content!.Html!.keys, inMemory.Content!.Html!.keys);
  });

  test('the hints of an upload are read from the file, too (#68)', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await resetServices();
    const path = 'test/assets/novel.epub';
    final length = File(path).lengthSync();
    final inMemory = await EbookService.parseEpubMeta('novel.epub', File(path).openRead(), length);
    final fromFile = await EbookService.parseEpubMeta('novel.epub', const Stream.empty(), length, path: path);
    expect(fromFile, isNotNull);
    expect(fromFile!.hints.toMap(), inMemory!.hints.toMap());
  });

  testWidgets('saving a book writes it piece by piece (#68)', (tester) async {
    final server = FakeServer();
    final state = await openApp(tester, '/', server: server);
    final picker = StreamingPicker();
    FilePickerPlatform.instance = picker;
    final saved = await tester.runAsync(() => state.download(state.book(1)!, Formats.epub));
    expect(saved, isTrue);
    expect(picker.chunkSizes.length, greaterThan(1), reason: 'not as one block');
    expect(picker.chunkSizes.fold<int>(0, (a, b) => a + b), File('test/assets/novel.epub').lengthSync());
    expect(picker.fileName, endsWith('.epub'));
    expect(find.byType(Scaffold), findsWidgets);
  });
}
