import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kuebiko_web_client/data/app_state.dart';
import 'package:kuebiko_web_client/enum/page_side.dart';
import 'package:kuebiko_web_client/services/ebook/page_sides.dart';
import 'package:kuebiko_web_client/services/reader/fullscreen.dart';
import 'package:kuebiko_web_client/services/reader/next_volume.dart';
import 'package:kuebiko_web_client/data/models/book.dart';
import 'package:kuebiko_web_client/services/reader/reading_progress.dart';
import 'package:kuebiko_web_client/services/storage/storage.dart';
import 'package:kuebiko_web_client/widget/reader/page_turner.dart';
import 'package:kuebiko_web_client/widget/reader/scroll_reader.dart';

import 'fakes.dart';

/// Reads a real EPUB (test/assets/novel.epub: 6 chapters with 22 paragraphs and a heading each).
void main() {
  late FakeServer server;
  late AppState state;

  Future<void> read(
    WidgetTester tester, {
    int page = 0,
    Size size = const Size(375, 760),
    String file = 'novel',
    int id = 2,
  }) async {
    server = FakeServer();
    server.books[id - 1].page = page;
    state = await openApp(tester, '/', server: server, size: size);
    // unpacking the file is real work, outside of the time of the test
    await tester.runAsync(() async {
      await StorageService.service.files.write('home-$id.epub', File('test/assets/$file.epub').openRead());
    });
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(appFor(state, '/read/$id'));
    for (var i = 0; i < 40 && find.byType(PageTurner).evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 60));
    }
    expect(find.byType(PageTurner), findsOneWidget);
    await settle(tester);
  }

  PageTurner turner(WidgetTester tester) => tester.widget(find.byType(PageTurner));

  /// To the last page and one tap further.
  Future<void> pastTheEnd(WidgetTester tester) async {
    await tester.drag(find.byType(Slider), const Offset(500, 0));
    await settle(tester);
    expect(find.text('Ende des Bandes'), findsNothing);
    await tester.tapAt(const Offset(350, 380));
    await settle(tester);
  }

  testWidgets('after the last page the next volume is offered; read on saves this one and opens it (#40)', (
    tester,
  ) async {
    await read(tester);
    await tester.runAsync(() async {
      await StorageService.service.files.write('home-3.epub', File('test/assets/novel.epub').openRead());
    });
    await pastTheEnd(tester);
    expect(find.text('Ende des Bandes'), findsOneWidget);
    expect(find.text('Laternen 3'), findsOneWidget);
    expect(find.text('Band 3'), findsOneWidget);
    expect(find.textContaining('nicht da'), findsNothing);
    // back to the last page, and never on without a tap on "Read on"
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await settle(tester);
    expect(find.text('Ende des Bandes'), findsNothing);
    expect(turner(tester).page, turner(tester).pageCount);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await settle(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await settle(tester);
    expect(find.text('Ende des Bandes'), findsOneWidget);

    await tap(tester, find.text('Weiterlesen'));
    for (var i = 0; i < 40 && find.text('Ende des Bandes').evaluate().isNotEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    for (var i = 0; i < 40 && find.byType(PageTurner).evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 60));
    }
    await settle(tester);
    // at its own place: the server has it at 42 %
    expect(turner(tester).page / turner(tester).pageCount, closeTo(.42, .05));
    expect(find.text('Laternen 3'), findsOneWidget);
    expect(state.book(2)!.isFinished, isTrue);
    // closing leads to the volume read last, not back through the ones before
    await tap(tester, find.byTooltip('Buch schließen'));
    expect(find.byType(PageTurner), findsNothing);
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
    expect(router.routerDelegate.currentConfiguration.uri.path, '/book/3');
  });

  testWidgets('after the last volume there is no "Read on", only the way to the series (#40)', (tester) async {
    await read(tester, id: 4);
    await pastTheEnd(tester);
    expect(find.text('Das war der letzte Band dieser Serie.'), findsOneWidget);
    expect(find.text('Weiterlesen'), findsNothing);
    expect(find.text('Zur Serie'), findsOneWidget);
    expect(find.text('Zurück zur letzten Seite'), findsOneWidget);
  });

  testWidgets('the next volume follows the numbers and tells of a gap (#40)', (tester) async {
    final server = FakeServer();
    Book volume(int id, num? number) =>
        Book(id: id, libraryId: 1, source: server.books[0])..number = number;
    Future<void> none(Book _) async {}
    final four = volume(1, 4);
    var next = await findNextVolume(four, [volume(9, 3), four, volume(2, 4), volume(3, 4.5), volume(4, 6)], none);
    expect((next.book?.id, next.missing), (3, null), reason: 'another edition of 4 is skipped, 4,5 follows');
    next = await findNextVolume(four, [four, volume(4, 6)], none);
    expect((next.book?.id, next.missing), (4, 5));
    next = await findNextVolume(four, [volume(9, 1), four], none);
    expect(next.book, isNull);
    next = await findNextVolume(volume(5, null), [volume(5, null), volume(6, null)], none);
    expect(next.book?.id, 6, reason: 'without numbers the order of the server');
    expect(volumeNumber(4.5, 'de'), '4,5');
    expect(volumeNumber(4.0, 'en'), '4');
  });

  testWidgets('a book opens where it was left on the server', (tester) async {
    await read(tester, page: 50);
    final opened = turner(tester);
    expect(opened.page / opened.pageCount, closeTo(.5, .05));
  });

  testWidgets('turning a page is sent in pages of the server and not finished at once', (tester) async {
    await read(tester);
    expect(turner(tester).page, 1);
    await tester.tapAt(const Offset(350, 380));
    await settle(tester);
    expect(turner(tester).page, 2);
    expect(server.calls.last, startsWith('progress 2 '));
    expect(server.books[1].page, inInclusiveRange(1, 15));
    expect(state.book(2)!.isReading, isTrue);
    expect(state.continueReading().first.id, 2);
    await settle(tester);
  });

  testWidgets('the last page finishes the book, then it starts again', (tester) async {
    await read(tester);
    await tester.drag(find.byType(Slider), const Offset(500, 0));
    await settle(tester);
    expect(turner(tester).page, turner(tester).pageCount);
    expect(server.books[1].page, 100);
    expect(state.book(2)!.isFinished, isTrue);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(appFor(state, '/read/2'));
    for (var i = 0; i < 40 && find.byType(PageTurner).evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 60));
    }
    expect(turner(tester).page, 1);
  });

  testWidgets('no page has more text than fits', (tester) async {
    for (final size in const [Size(375, 760), Size(1200, 800)]) {
      await read(tester, size: size);
      final pages = turner(tester).pageCount;
      for (var page = 1; page < min(pages, 12); page++) {
        for (final view in tester.widgetList<SingleChildScrollView>(
          find.descendant(of: find.byType(PageTurner), matching: find.byType(SingleChildScrollView)),
        )) {
          final state = tester.state<ScrollableState>(
            find.descendant(of: find.byWidget(view), matching: find.byType(Scrollable)).first,
          );
          expect(state.position.maxScrollExtent, lessThanOrEqualTo(.5), reason: 'page $page of $pages, $size');
        }
        await tester.tapAt(Offset(size.width - 20, size.height / 2));
        await settle(tester);
      }
      await settle(tester);
    }
  });

  testWidgets('chapters have their names and lead to their first page', (tester) async {
    await read(tester);
    await tap(tester, find.byTooltip('Kapitel'));
    expect(find.text('Kapitel 3'), findsOneWidget);
    await tap(tester, find.text('Kapitel 3'));
    expect(find.descendant(of: find.byType(PageTurner), matching: find.text('Kapitel 3')), findsOneWidget);
  });

  testWidgets('a larger font gives more pages and stays at the place', (tester) async {
    await read(tester, page: 50);
    final before = turner(tester);
    await tap(tester, find.byTooltip('Darstellung'));
    await tester.drag(find.byType(Slider).at(1), const Offset(80, 0));
    await settle(tester);
    await tester.tapAt(const Offset(180, 40));
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 60));
    }
    final after = turner(tester);
    expect(after.pageCount, greaterThan(before.pageCount));
    expect(after.page / after.pageCount, closeTo(before.page / before.pageCount, .08));
  });

  testWidgets('without a connection the progress is sent later', (tester) async {
    await read(tester);
    server.failure = Exception('offline');
    await tester.tapAt(const Offset(350, 380));
    await settle(tester);
    expect(server.books[1].page, 0);
    server.failure = null;
    await state.load();
    await settle(tester);
    expect(server.books[1].page, greaterThan(0));
  });

  testWidgets('the bar of a manga runs from right to left', (tester) async {
    await read(tester, file: 'manga');
    expect(turner(tester).rightToLeft, isTrue);
    final next = find.byTooltip('Nächste Seite'), previous = find.byTooltip('Vorige Seite');
    expect(tester.getCenter(next).dx, lessThan(tester.getCenter(previous).dx));
    await tap(tester, next);
    expect(turner(tester).page, 2);
    expect(find.text('2 / 12'), findsOneWidget);
    await tap(tester, previous);
    expect(turner(tester).page, 1);
    // the slider grows to the left, too
    await tester.drag(find.byType(Slider), const Offset(-500, 0));
    await settle(tester);
    expect(turner(tester).page, 12);
  });

  testWidgets('only the picture of a manga turns, not what is around it', (tester) async {
    await read(tester, file: 'manga');
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tester.tapAt(const Offset(20, 380));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    final leaf = find.descendant(of: find.byType(PageTurner), matching: find.byType(ClipPath)).first;
    final size = tester.getSize(leaf);
    expect(size.width / size.height, closeTo(420 / 600, .01));
    expect(size.height, lessThan(tester.getSize(find.byType(PageTurner)).height));
    await settle(tester);
  });

  testWidgets('a manga on a computer lies as its metadata tell', (tester) async {
    await read(tester, file: 'manga', size: const Size(1200, 800));
    // cover in the center, then pairs that start on the right
    for (final (page, pictures) in const [(1, 1), (2, 2), (4, 2), (6, 2), (8, 2), (10, 2), (12, 1)]) {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 60));
      }
      expect(turner(tester).page, page);
      expect(find.descendant(of: find.byType(PageTurner), matching: find.byType(Image)), findsNWidgets(pictures));
      await tester.tapAt(const Offset(30, 380));
      await settle(tester);
    }
  });

  for (final (size, pictures) in const [(Size(1024, 1366), 1), (Size(1366, 1024), 2)]) {
    final across = size.width > size.height;
    testWidgets('a tablet ${across ? 'across' : 'upright'} shows $pictures picture(s) of a manga', (tester) async {
      await read(tester, file: 'manga', size: size);
      await tester.tapAt(Offset(30, size.height / 2));
      await settle(tester);
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 60));
      }
      expect(turner(tester).spread, across);
      expect(turner(tester).page, 2);
      expect(find.descendant(of: find.byType(PageTurner), matching: find.byType(Image)), findsNWidgets(pictures));
    });
  }

  testWidgets('without the menu a handy reads in full screen, the menu leaves it, the X closes the book', (tester) async {
    final calls = <bool>[];
    setFullscreen = (on) async => calls.add(on);
    addTearDown(() => setFullscreen = (_) async {});
    await read(tester);
    final close = find.byTooltip('Buch schließen');
    await tester.tapAt(const Offset(187, 380));
    await settle(tester);
    expect(calls, [true]);
    // the menu leaves the full screen: there a browser may lay its own X over ours (#62)
    await tester.tapAt(const Offset(187, 380));
    await settle(tester);
    expect(calls, [true, false]);
    expect(close.hitTestable(), findsOneWidget);
    await tester.tap(close);
    await settle(tester);
    expect(calls, [true, false]);
    expect(find.byType(PageTurner), findsNothing);
  });

  testWidgets('Escape in full screen leaves full screen and book in one step', (tester) async {
    final calls = <bool>[];
    setFullscreen = (on) async => calls.add(on);
    addTearDown(() => setFullscreen = (_) async {});
    await read(tester);
    await tester.tapAt(const Offset(187, 380));
    await settle(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(tester);
    expect(calls, [true, false]);
    expect(find.byType(PageTurner), findsNothing);
  });

  testWidgets('when the browser leaves the full screen by itself, the menu comes back', (tester) async {
    final calls = <bool>[];
    final left = StreamController<void>.broadcast();
    setFullscreen = (on) async => calls.add(on);
    fullscreenLeft = () => left.stream;
    addTearDown(() {
      setFullscreen = (_) async {};
      fullscreenLeft = () => const Stream.empty();
      left.close();
    });
    await read(tester);
    final close = find.byTooltip('Buch schließen');
    await tester.tapAt(const Offset(187, 380));
    await settle(tester);
    expect(close.hitTestable(), findsNothing);
    left.add(null);
    await settle(tester);
    expect(close.hitTestable(), findsOneWidget);
    // the reader knows it is out: the X does not ask a second time, the next tap hides the menu again
    await tester.tap(close);
    await settle(tester);
    expect(calls, [true]);
    expect(find.byType(PageTurner), findsNothing);
  });

  testWidgets('a book closed in another way leaves the full screen, too', (tester) async {
    final calls = <bool>[];
    setFullscreen = (on) async => calls.add(on);
    addTearDown(() => setFullscreen = (_) async {});
    await read(tester);
    await tester.tapAt(const Offset(187, 380));
    await settle(tester);
    await tester.pumpWidget(const SizedBox());
    expect(calls, [true, false]);
  });

  testWidgets('on a computer the bars of the system stay', (tester) async {
    final calls = <bool>[];
    setFullscreen = (on) async => calls.add(on);
    addTearDown(() => setFullscreen = (_) async {});
    await read(tester, size: const Size(1200, 800));
    await tester.tapAt(const Offset(600, 400));
    await settle(tester);
    expect(calls, isEmpty);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('the mouse wheel turns one page per notch, a touchpad once per swipe', (tester) async {
    // one page on the screen, so a notch is one page
    await read(tester, size: const Size(800, 900));
    final mouse = TestPointer(1, PointerDeviceKind.mouse)..hover(const Offset(400, 450));
    var time = const Duration(seconds: 1);
    PointerScrollEvent step(double dy, int ms) {
      time += Duration(milliseconds: ms);
      return mouse.scroll(Offset(0, dy), timeStamp: time);
    }

    Future<void> wheel(double dy) async {
      await tester.sendEventToBinding(step(dy, 500));
      await tester.pump(const Duration(milliseconds: 150));
      await settle(tester);
    }

    await wheel(100);
    expect(turner(tester).page, 2);
    await wheel(-100);
    expect(turner(tester).page, 1);
    // a swipe on a touchpad: many small steps
    for (var i = 0; i < 20; i++) {
      await tester.sendEventToBinding(step(8, 16));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await settle(tester);
    expect(turner(tester).page, 2);
    // with Ctrl the browser zooms
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await wheel(100);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(turner(tester).page, 2);
    // a fast spin turns page by page, two notches at once only one
    await tester.sendEventToBinding(step(100, 500));
    await tester.sendEventToBinding(step(100, 30));
    await settle(tester);
    expect(turner(tester).page, 3);
    await tester.pump(const Duration(seconds: 5)); // the progress is sent after a while
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  Future<void> load(WidgetTester tester) async {
    for (var i = 0; i < 15; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> scrollMode(WidgetTester tester) async {
    await tap(tester, find.byTooltip('Darstellung'));
    await tap(tester, find.text('Scrollen'));
    await tester.tapAt(const Offset(180, 40));
    await load(tester);
    expect(find.byType(PageTurner), findsNothing);
    expect(find.byType(ScrollReader), findsOneWidget);
  }

  Future<void> drag(WidgetTester tester, double distance) async {
    await tester.drag(find.byType(ScrollReader), Offset(0, distance));
    await load(tester);
  }

  final column = find.byType(ScrollReader);

  for (final size in const [Size(375, 760), Size(1200, 800)]) {
    testWidgets('a novel scrolls as flowing text at ${size.width.toInt()} px', (tester) async {
      await read(tester, size: size);
      await scrollMode(tester);
      final text = find.descendant(of: column, matching: find.byType(RichText));
      expect(text.evaluate().length, greaterThanOrEqualTo(3), reason: 'paragraphs below each other');
      expect(tester.getSize(text.first).width, lessThanOrEqualTo(720));
      await drag(tester, -2500);
      expect(tester.takeException(), isNull);
      final read1 = server.books[1].page;
      expect(read1, greaterThan(0));
      // back over paragraphs that were not built before
      await drag(tester, 6000);
      expect(server.books[1].page, lessThan(read1));
      // to the end
      for (var i = 0; i < 40 && server.books[1].page < 100; i++) {
        await tester.drag(column, const Offset(0, -5000));
        await settle(tester);
      }
      expect(server.books[1].page, 100);
      expect(state.book(2)!.isFinished, isTrue);
      // the offer of the next volume stands at the end of the text (#40)
      expect(find.text('Ende des Bandes'), findsOneWidget);
      expect(find.text('Weiterlesen'), findsOneWidget);
      expect(find.text('Zurück zur letzten Seite'), findsNothing);
    });
  }

  testWidgets('a scrolled novel jumps to chapters and opens at the same paragraph', (tester) async {
    await read(tester);
    await scrollMode(tester);
    await tap(tester, find.byTooltip('Kapitel'));
    await tap(tester, find.text('Kapitel 3'));
    await load(tester);
    final heading = find.descendant(of: column, matching: find.text('Kapitel 3'));
    expect(tester.getTopLeft(heading).dy - tester.getTopLeft(column).dy, inInclusiveRange(0, 200));
    await drag(tester, -900);
    final page = server.books[1].page;

    // the mode is remembered
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(appFor(state, '/read/2'));
    await load(tester);
    expect(column, findsOneWidget);
    await drag(tester, -30);
    expect(server.books[1].page, closeTo(page, 1));
  });

  for (final size in const [Size(375, 760), Size(1200, 800)]) {
    testWidgets('a manga scrolls with one picture per row in the middle at ${size.width.toInt()} px', (tester) async {
      await read(tester, file: 'manga', size: size);
      await scrollMode(tester);
      await drag(tester, size.width > 900 ? -900 : -300);
      final pictures = find.descendant(of: column, matching: find.byType(Image));
      expect(pictures, findsAtLeastNWidgets(2));
      final boxes = [for (var i = 0; i < pictures.evaluate().length; i++) tester.getRect(pictures.at(i))]
        ..sort((a, b) => a.top.compareTo(b.top));
      for (final (i, box) in boxes.indexed) {
        expect(box.center.dx, closeTo(size.width / 2, 1));
        expect(box.width / box.height, closeTo(420 / 600, .01));
        if (i > 0) expect(box.top, closeTo(boxes[i - 1].bottom, 1), reason: 'without a gap');
      }
      // the bar is not from right to left here
      final next = find.byTooltip('Nächste Seite'), previous = find.byTooltip('Vorige Seite');
      expect(tester.getCenter(next).dx, greaterThan(tester.getCenter(previous).dx));
      for (var i = 0; i < 40 && server.books[1].page < 100; i++) {
        await tap(tester, next);
      }
      expect(server.books[1].page, 100);
      expect(find.text('12 / 12'), findsOneWidget);
    });
  }

  testWidgets('switching between turning and scrolling keeps the place', (tester) async {
    await read(tester, page: 50);
    final before = turner(tester);
    await scrollMode(tester);
    await drag(tester, -30);
    expect(server.books[1].page, closeTo(50, 6));
    await tap(tester, find.byTooltip('Darstellung'));
    await tap(tester, find.text('Blättern'));
    await tester.tapAt(const Offset(180, 40));
    await load(tester);
    expect(turner(tester).page, closeTo(before.page, 1));
  });

  test('the arrangement in a package file', () {
    String book(String meta, List<String> rules) =>
        '<package xmlns="http://www.idpf.org/2007/opf"><metadata>$meta</metadata><manifest>'
        '${[for (final (i, _) in rules.indexed) '<item id="p$i" href="$i.xhtml"/>'].join()}</manifest><spine>'
        '${[for (final (i, rule) in rules.indexed) '<itemref idref="p$i" properties="$rule"/>'].join()}</spine></package>';
    expect(readPageSides(book('', ['rendition:page-spread-center', 'page-spread-right', 'x rendition:page-spread-left', ''])), {
      '0.xhtml': PageSide.center,
      '1.xhtml': PageSide.right,
      '2.xhtml': PageSide.left,
    });
    expect(
      readPageSides(book('<meta property="rendition:spread">none</meta>', ['page-spread-left', ''])).values,
      everyElement(PageSide.center),
    );
  });

  test('positions and pages of the server', () {
    int to(int position, int max) => ReadingProgressService.toServerPage(position, 1000, max);
    expect(to(0, 31), 0);
    expect(to(1, 31), 1, reason: 'opened counts as being read');
    expect(to(999, 31), 30, reason: 'only the end is the end');
    expect(to(1000, 31), 31);
    expect(to(500, 1000), 500);
    expect(to(500, 0), 500, reason: 'the server does not know the number of pages');
    expect(ReadingProgressService.fromServerPage(31, 1000, 31), 1000);
    for (var page = 0; page <= 31; page++) {
      expect(to(ReadingProgressService.fromServerPage(page, 1000, 31), 31), page);
    }
  });
}
