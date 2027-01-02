import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show Library, BookSuggestion, KuebikoNotification, MissingVolume, Release, ReleaseVolume, SeriesFollow, AniListInfo, AniListTitle, AniSearchInfo, MangaBakaInfo, SeriesDetails, SeriesPerson, SeriesReview, SeriesSuggestions, SuggestedSeries;
import 'package:kuebiko_web_client/pages/reader/reader_page.dart';
import 'package:kuebiko_web_client/data/app_phase.dart';
import 'package:kuebiko_web_client/data/app_state.dart';
import 'package:kuebiko_web_client/data/models/book_sort.dart';
import 'package:kuebiko_web_client/data/models/book_field.dart';
import 'package:kuebiko_web_client/data/models/series.dart';
import 'package:kuebiko_web_client/data/models/book.dart';
import 'package:kuebiko_web_client/widget/book/book_card.dart';
import 'package:kuebiko_web_client/widget/cover/cover.dart';
import 'package:kuebiko_web_client/widget/cover/cover_image.dart';
import 'package:kuebiko_web_client/widget/cover/reading_bar.dart';
import 'package:kuebiko_web_client/widget/cover/finished_mark.dart';
import 'package:kuebiko_web_client/widget/library/sliver_poster_grid.dart';
import 'package:kuebiko_web_client/widget/library/sorted_books.dart';
import 'package:kuebiko_web_client/widget/library/letter_grid.dart';
import 'package:kuebiko_web_client/widget/library/letter_bar.dart';
import 'package:kuebiko_web_client/pages/library/library_page.dart';
import 'package:kuebiko_web_client/pages/author/author_page_utils.dart';
import 'package:kuebiko_web_client/pages/author/author_picture.dart';
import 'package:kuebiko_web_client/pages/author/work_tile.dart';
import 'package:kuebiko_web_client/pages/library/term_links.dart';
import 'package:kuebiko_web_client/pages/library/terms_page.dart';
import 'package:kuebiko_web_client/widget/series/series_card.dart';
import 'package:kuebiko_web_client/widget/library/shelf.dart';
import 'package:kuebiko_web_client/widget/series/section_row.dart';
import 'package:kuebiko_web_client/widget/series/loaded_picture.dart';
import 'package:kuebiko_web_client/widget/series/shop_colors.dart';
import 'package:kuebiko_web_client/services/client/client_service.dart';
import 'package:kuebiko_web_client/services/passkey/passkey.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'fakes.dart';

void main() {
  late FakeServer server;

  Future<AppState> open(
    WidgetTester tester,
    String path, {
    Size size = const Size(1440, 900),
    bool admin = true,
    Set<int> readOnly = const {},
  }) {
    server = FakeServer(admin: admin, readOnly: readOnly);
    return openApp(tester, path, server: server, size: size);
  }

  for (final size in const [Size(1440, 900), Size(360, 740)]) {
    for (final language in ['de', 'en']) {
      testWidgets('all pages fit ${size.width.toInt()} px, light and dark, $language', (tester) async {
        for (final path in [
          '/', '/libraries', '/library/1', '/library/2/all', '/library/1/series', '/series/1', '/book/1', '/book/3', //
          '/library/1/authors', '/library/1/genres?genre=fantasy', '/library/1/authors/mio%20hanabara?tab=elsewhere', //
          '/search?q=kupfer', '/search?q=xyz', '/tasks', '/users', '/settings', '/settings/reader', //
          '/settings/profile', '/settings/devices', '/settings/general', '/settings/metadata', '/settings/mail', //
          '/settings/connections', '/servers', '/servers/add/local', '/servers/add/jNovelClub', '/login', //
          '/book/999', '/library/999', '/nope',
        ]) {
          final state = await openApp(tester, path, server: FakeServer(), size: size, locale: Locale(language));
          expect(tester.takeException(), isNull, reason: path);
          state.setThemeMode(ThemeMode.dark);
          await settle(tester);
          expect(tester.takeException(), isNull, reason: '$path dark');
        }
      });
    }
  }

  testWidgets('the start page has the rows of all libraries', (tester) async {
    await open(tester, '/', size: const Size(1440, 4000));
    for (final title in [
      'Weiterlesen', 'Neu hinzugefügt in Light Novels', 'Neu erschienen in Manga', 'Vorschläge', 'Nochmal lesen', //
    ]) {
      expect(find.text(title), findsOneWidget, reason: title);
    }
  });

  testWidgets('the rows of the start page open the library sorted like the row (#61)', (tester) async {
    await open(tester, '/', size: const Size(1440, 4000));
    await tap(tester, find.text('Neu erschienen in Manga'));
    expect(find.text('Sortiert nach Erschienen'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_downward), findsOneWidget, reason: 'newest first');
    final router = GoRouter.of(tester.element(find.byType(SortedBooks)));
    expect(router.routerDelegate.currentConfiguration.uri.toString(), endsWith('/all?sort=published'));

    // another sorting is kept in the address, so back and reload show it
    await tap(tester, find.text('Sortiert nach Erschienen'));
    await tap(tester, find.text('Name').last);
    expect(router.routerDelegate.currentConfiguration.uri.toString(), endsWith('/all?sort=name'));
    expect(find.byIcon(Icons.arrow_upward), findsOneWidget);

    router.go('/');
    await settle(tester);
    await tap(tester, find.text('Neu hinzugefügt in Light Novels'));
    expect(find.text('Sortiert nach Hinzugefügt'), findsOneWidget);
  });

  testWidgets('a library opened by its address keeps the sorting', (tester) async {
    await open(tester, '/library/2/all?sort=upload');
    expect(find.text('Sortiert nach Hinzugefügt'), findsOneWidget);
    await open(tester, '/library/2/all?sort=unknown');
    expect(find.text('Sortiert nach Name'), findsOneWidget);
  });

  testWidgets('after a finished volume the next one is suggested', (tester) async {
    server = FakeServer();
    server.books[2].page = 0;
    await openApp(tester, '/', server: server, size: const Size(1440, 4000));
    expect(find.text('Als Nächstes'), findsOneWidget);
  });

  testWidgets('the next volume marked as read makes room for the one after it', (tester) async {
    server = FakeServer();
    // the first volume is read, the second and third not
    server.books[2].page = 0;
    await openApp(tester, '/', server: server, size: const Size(1440, 4000));
    final next = find.ancestor(of: find.text('Als Nächstes'), matching: find.byType(Shelf));
    expect(find.descendant(of: next, matching: find.text('Laternen 2')), findsOneWidget);
    await tester.tap(find.descendant(of: next, matching: find.byTooltip('Als gelesen markieren')).first, warnIfMissed: false);
    await settle(tester);
    expect(find.descendant(of: next, matching: find.text('Laternen 2')), findsNothing);
    expect(find.descendant(of: next, matching: find.text('Laternen 3')), findsOneWidget);
  });

  testWidgets('pointing at a book shows the dots, they open its menu', (tester) async {
    await open(tester, '/library/2/all');
    final card = find.byType(BookCard).first;
    final dots = find.descendant(of: card, matching: find.byIcon(Icons.more_vert));
    double opacity() =>
        tester.widget<AnimatedOpacity>(find.ancestor(of: dots, matching: find.byType(AnimatedOpacity)).first).opacity;
    expect(opacity(), 0);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(card));
    await settle(tester);
    expect(opacity(), 1);
    await tester.tap(dots);
    await settle(tester);
    for (final item in ['Herunterladen', 'Konvertieren', 'Metadaten bearbeiten', 'Auf dem Server löschen']) {
      expect(find.text(item), findsOneWidget, reason: item);
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('a right click opens the same menu', (tester) async {
    await open(tester, '/library/2/all');
    await tester.tap(find.byType(Cover).first, buttons: kSecondaryButton, kind: PointerDeviceKind.mouse);
    await settle(tester);
    expect(find.text('Konvertieren'), findsOneWidget);
  });

  testWidgets('series are followed from their page and listed under followed series (#31)', (tester) async {
    server = FakeServer();
    await openApp(tester, '/series/1', server: server, size: const Size(1440, 900));
    await tap(tester, find.widgetWithText(FilledButton, 'Folgen'));
    expect(server.followed.values, [const SeriesFollow()]);

    // what to hear about
    await tap(tester, find.widgetWithText(FilledButton, 'Gefolgt'));
    await tap(tester, find.text('Neuerscheinungen im Handel'));
    expect(server.followed.values, [const SeriesFollow(releases: false)]);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(tester);

    await tap(tester, find.text('Gefolgte Serien'));
    expect(find.descendant(of: find.byType(SliverPosterGrid), matching: find.byType(SeriesCard)), findsOneWidget);
    expect(find.text('Laternen'), findsWidgets);

    await tester.pumpWidget(appFor(GetIt.instance<AppState>(), '/series/1'));
    await settle(tester);
    await tap(tester, find.widgetWithText(FilledButton, 'Gefolgt'));
    await tap(tester, find.text('Nicht mehr folgen'));
    expect(server.followed, isEmpty);
    expect(find.widgetWithText(FilledButton, 'Folgen'), findsOneWidget);
  });

  testWidgets('following on reading can be switched off in the settings (#31)', (tester) async {
    server = FakeServer();
    await openApp(tester, '/settings', server: server, size: const Size(1440, 900));
    final toggle = find.widgetWithText(SwitchListTile, 'Beim Lesen folgen');
    expect(tester.widget<SwitchListTile>(toggle).value, true);
    await tap(tester, toggle);
    expect(server.followOnRead, false);
    expect(tester.widget<SwitchListTile>(toggle).value, false);
  });

  testWidgets('the bell shows unread notifications, marks and deletes them (#19)', (tester) async {
    server = FakeServer();
    server.notificationList.addAll(const [
      KuebikoNotification(id: 2, kind: 'new_volumes', seriesId: 2, seriesName: 'Nordlicht', title: 'Nordlicht 3', count: 3),
      KuebikoNotification(id: 1, kind: 'new_volumes', seriesId: 1, seriesName: 'Laternen', ebookId: 1, title: 'Laternen 1'),
    ]);
    await openApp(tester, '/', server: server, size: const Size(1440, 900));
    expect(find.descendant(of: find.byType(Badge), matching: find.text('2')), findsOneWidget, reason: 'two unread');

    await tap(tester, find.byTooltip('Benachrichtigungen'));
    expect(find.text('Nordlicht: 3 neue Bände, zuletzt Nordlicht 3'), findsOneWidget);
    expect(find.text('Laternen: neuer Band Laternen 1'), findsOneWidget);

    // one entry read by opening it, the other deleted
    await tap(tester, find.text('Laternen: neuer Band Laternen 1'));
    expect(server.notificationList.where((n) => !n.read).map((n) => n.id), [2]);
    await tap(tester, find.byTooltip('Benachrichtigungen'));
    await tap(tester, find.descendant(of: find.byKey(const ValueKey('notification-2')), matching: find.byTooltip('Löschen')));
    expect(server.notificationList.map((n) => n.id), [1]);
    expect(find.text('Nordlicht: 3 neue Bände, zuletzt Nordlicht 3'), findsNothing);

    await tap(tester, find.text('Alle löschen'));
    expect(server.notificationList, isEmpty);
    expect(find.text('Keine Benachrichtigungen'), findsOneWidget);
  });

  testWidgets('volumes in shops are told in the bell and listed with the series (#32)', (tester) async {
    server = FakeServer();
    const out = ReleaseVolume(number: 5, releaseDate: '2026-11-02', url: 'https://books.example/5', isbn: '9783770000000', publisher: 'Egmont', available: true);
    const coming = ReleaseVolume(number: 6, releaseDate: '2999-04-00');
    server.notificationList.addAll(const [
      KuebikoNotification(id: 2, kind: 'announcement', seriesId: 1, seriesName: 'Laternen', release: coming),
      KuebikoNotification(id: 1, kind: 'release', seriesId: 1, seriesName: 'Laternen', release: out),
    ]);
    server.releaseList.addAll(const [
      Release(id: 2, seriesId: 1, seriesName: 'Laternen', volume: coming),
      Release(
        id: 1,
        seriesId: 1,
        seriesName: 'Laternen',
        title: 'Das Ende',
        volume: out,
        onServer: true,
        bookId: 4,
        shop: MissingVolume(volume: out, title: 'Das Ende', koboUrl: 'https://www.kobo.com/de/de/search?query=9783770000000', priceAmount: 799, priceCurrency: 'USD'),
      ),
    ]);
    await openApp(tester, '/', server: server, size: const Size(1440, 900));
    await tap(tester, find.byTooltip('Benachrichtigungen'));
    expect(find.text('Laternen: Band 6 erscheint 04.2999'), findsOneWidget);
    expect(find.text('Laternen: Band 5 ist im Handel erschienen'), findsOneWidget);
    // an entry leads to the series
    await tap(tester, find.text('Laternen: Band 5 ist im Handel erschienen'));
    expect(find.text('Laternen'), findsWidgets);

    // above the followed series the volumes as cards like those not on the server (#77): series, number and date,
    // publisher and ISBN, the price and the shops
    await tap(tester, find.text('Gefolgte Serien'));
    expect(find.text('Neu im Handel'), findsOneWidget);
    final six = find.byKey(const ValueKey('release-2'));
    expect(find.descendant(of: six, matching: find.text('Laternen')), findsOneWidget);
    expect(find.descendant(of: six, matching: find.text('Band 6 · erscheint 04.2999')), findsOneWidget);
    expect(find.descendant(of: six, matching: find.text('angekündigt')), findsOneWidget, reason: 'on the cover');
    final five = find.byKey(const ValueKey('release-1'));
    expect(find.descendant(of: five, matching: find.text('Band 5 · Das Ende · erschienen 02.11.2026')), findsOneWidget);
    expect(find.descendant(of: five, matching: find.text('Egmont · ISBN 9783770000000')), findsOneWidget);
    expect(find.descendant(of: five, matching: find.text('schon auf dem Server')), findsOneWidget);
    expect(find.descendant(of: five, matching: find.textContaining('7,99')), findsOneWidget);
    expect(find.descendant(of: five, matching: find.widgetWithText(FilledButton, 'Kobo')), findsOneWidget);
    // the volume on the server has the cover of its book, which a tap opens (#79)
    expect(find.descendant(of: six, matching: find.byType(CoverImage)), findsNothing);
    final cover = find.descendant(of: five, matching: find.byType(CoverImage));
    expect(tester.widget<CoverImage>(cover).book.id, 4);
    await tap(tester, cover);
    expect(find.text('Laternen 4'), findsWidgets);
    expect(find.text('Neu im Handel'), findsNothing);
  });

  testWidgets('the page of a series lists the volumes that are not on the server, the next one marked (#69)', (tester) async {
    server = FakeServer();
    // Laternen: volume 1 finished, 2 being read; 5 and 6 missing
    server.missingVolumes[1] = const [
      MissingVolume(volume: ReleaseVolume(number: 5, available: true), source: 'series', koboUrl: 'https://www.kobo.com/de/de/search?query=Laternen+5'),
      MissingVolume(volume: ReleaseVolume(number: 6, releaseDate: '2999-04-00'), title: 'Das Ende', source: 'anisearch', koboUrl: 'https://www.kobo.com/de/de/search?query=Laternen+6', bookwalkerUrl: 'https://bookwalker.com/browse?search=Laternen', jncUrl: 'https://j-novel.club/series/laternen#volume-6', priceAmount: 799, priceCurrency: 'USD', fromBookwalker: true),
    ];
    await openApp(tester, '/series/1', server: server, size: const Size(1440, 2400));
    expect(find.text('Nicht auf dem Server'), findsOneWidget);
    // cards like the volumes: the title, below it number and date, the price and a button per shop
    expect(find.descendant(of: find.byKey(const ValueKey('missing-5')), matching: find.text('Band 5')), findsOneWidget);
    final six = find.byKey(const ValueKey('missing-6'));
    expect(find.descendant(of: six, matching: find.text('Das Ende')), findsOneWidget);
    expect(find.descendant(of: six, matching: find.text('Band 6 · erscheint 04.2999')), findsOneWidget);
    expect(find.descendant(of: six, matching: find.text('angekündigt')), findsOneWidget, reason: 'on the cover');
    expect(find.descendant(of: six, matching: find.textContaining('7,99')), findsOneWidget, reason: 'the price of BookWalker');
    expect(find.text('Daten von BookWalker: M12 Media LLC, CC BY-NC-SA 4.0'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Kobo'), findsNWidgets(2));
    expect(find.widgetWithText(FilledButton, 'BookWalker'), findsOneWidget, reason: 'only where the server sends one');
    expect(find.widgetWithText(FilledButton, 'J-Novel Club'), findsOneWidget);
    final bookwalker = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'BookWalker'));
    expect(bookwalker.style?.backgroundColor?.resolve({}), ShopColors.bookwalker, reason: 'in the colour of the shop');
    // after volume 3 (being read) comes 4 on the server, so nothing missing is next
    expect(find.text('Als Nächstes'), findsNothing);

    server = FakeServer();
    server.missingVolumes[1] = const [MissingVolume(volume: ReleaseVolume(number: 4, available: true), koboUrl: 'k')];
    server.books.firstWhere((b) => b.name == 'Laternen 4').details.remove('series');
    await openApp(tester, '/series/1', server: server, size: const Size(1440, 2400));
    expect(find.descendant(of: find.byKey(const ValueKey('missing-4')), matching: find.text('Als Nächstes')), findsOneWidget);

    // all there: no section
    server = FakeServer();
    await openApp(tester, '/series/2', server: server, size: const Size(1440, 2400));
    expect(find.text('Nicht auf dem Server'), findsNothing);
  });

  testWidgets('announcements are off and can be switched on (#32)', (tester) async {
    server = FakeServer();
    await openApp(tester, '/settings', server: server, size: const Size(1440, 900));
    final toggle = find.widgetWithText(SwitchListTile, 'Vorankündigungen');
    expect(tester.widget<SwitchListTile>(toggle).value, false);
    await tap(tester, toggle);
    expect(server.announcements, true);
  });

  testWidgets('notifications by e-mail are off, can be switched on, and are greyed out without mail (#19)', (tester) async {
    server = FakeServer();
    await openApp(tester, '/settings', server: server, size: const Size(1440, 900));
    final toggle = find.widgetWithText(SwitchListTile, 'Benachrichtigungen per E-Mail');
    expect(tester.widget<SwitchListTile>(toggle).value, false);
    await tap(tester, toggle);
    expect(server.emailNotifications, true);

    server = FakeServer()..mailAvailable = false;
    await openApp(tester, '/settings', server: server, size: const Size(1440, 900));
    expect(tester.widget<SwitchListTile>(toggle).onChanged, isNull);
    expect(find.text('Der Server kann keine Mails senden. Ein Admin richtet den Mailversand ein.'), findsOneWidget);
  });

  testWidgets('the settings show the linked AniList account and unlink it (#17)', (tester) async {
    server = FakeServer()..anilistAccount = 'holo-al';
    await openApp(tester, '/settings', server: server, size: const Size(1440, 900));
    expect(find.text('AniList-Konto'), findsOneWidget);
    expect(find.text('Verknüpft als holo-al.'), findsOneWidget);
    expect(find.text('1 Serie wartet darauf, gesendet zu werden.'), findsOneWidget);
    await tap(tester, find.widgetWithText(SwitchListTile, 'Lesefortschritt an AniList senden'));
    expect(server.accountCalls, ['sync false']);
    expect(server.anilistSync, false);
    expect(find.text('Es wird nichts an AniList gesendet.'), findsOneWidget);
    final tile = find.widgetWithText(ListTile, 'AniList-Konto');
    await tap(tester, find.descendant(of: tile, matching: find.byType(OutlinedButton)));
    expect(server.accountCalls, ['sync false', 'disconnect']);
    expect(server.anilistAccount, isNull);
    expect(find.descendant(of: tile, matching: find.widgetWithText(FilledButton, 'Verknüpfen')), findsOneWidget);
  });

  testWidgets('the settings show the linked aniSearch account and unlink it (#35)', (tester) async {
    server = FakeServer()..anisearchAccount = 'holo-as';
    final tile = find.widgetWithText(ListTile, 'aniSearch-Konto');
    await openApp(tester, '/settings', server: server, size: const Size(1440, 900));
    expect(tile, findsOneWidget);
    expect(find.text('Verknüpft als holo-as.'), findsOneWidget);
    expect(find.text('1 Serie wartet darauf, gesendet zu werden.'), findsOneWidget);
    expect(find.text('Zuletzt: 2 volumes of 1 series marked as read'), findsOneWidget);
    await tap(tester, find.widgetWithText(SwitchListTile, 'Lesefortschritt an aniSearch senden'));
    await tap(tester, find.widgetWithText(SwitchListTile, 'Übernehmen, was bei aniSearch gelesen ist'));
    expect(server.accountCalls, ['anisearch to=false from=null', 'anisearch to=null from=false']);
    expect(find.text('Es wird nichts an aniSearch gesendet.'), findsOneWidget);
    expect(find.text('Was du bei aniSearch gelesen hast, wird nicht übernommen.'), findsOneWidget);
    await tap(tester, find.descendant(of: tile, matching: find.byType(OutlinedButton)));
    expect(server.accountCalls.last, 'disconnect anisearch');
    expect(server.anisearchAccount, isNull);
    expect(find.descendant(of: tile, matching: find.byType(FilledButton)), findsOneWidget);
  });

  testWidgets('the settings show the linked MangaBaka account and unlink it (#76)', (tester) async {
    server = FakeServer()..mangabakaAccount = 'holo-mb';
    final tile = find.widgetWithText(ListTile, 'MangaBaka-Konto');
    await openApp(tester, '/settings', server: server, size: const Size(1440, 900));
    expect(tile, findsOneWidget);
    expect(find.text('Verknüpft als holo-mb.'), findsOneWidget);
    expect(find.descendant(of: tile, matching: find.text('Neu verknüpfen')), findsNothing);
    expect(find.text('1 Serie wartet darauf, gesendet zu werden.'), findsOneWidget);
    expect(find.text('Zuletzt: 2 volumes of 1 series marked as read'), findsOneWidget);
    await tap(tester, find.widgetWithText(SwitchListTile, 'Lesefortschritt an MangaBaka senden'));
    expect(server.accountCalls, ['mangabaka to=false from=null']);
    expect(find.text('Es wird nichts an MangaBaka gesendet.'), findsOneWidget);
    await tap(tester, find.descendant(of: tile, matching: find.byType(OutlinedButton)));
    expect(server.accountCalls.last, 'disconnect mangabaka');
    expect(find.descendant(of: tile, matching: find.widgetWithText(FilledButton, 'Verknüpfen')), findsOneWidget);
  });

  testWidgets('a MangaBaka link with a personal token is offered to be linked again with OAuth (#76)', (tester) async {
    server = FakeServer()
      ..mangabakaAccount = 'holo-mb'
      ..mangabakaPersonalToken = true;
    final tile = find.widgetWithText(ListTile, 'MangaBaka-Konto');
    await openApp(tester, '/settings', server: server, size: const Size(1440, 900));
    expect(find.textContaining('Mit einem persönlichen Token verknüpft.'), findsOneWidget);
    expect(find.descendant(of: tile, matching: find.widgetWithText(FilledButton, 'Neu verknüpfen')), findsOneWidget);
  });

  testWidgets('suggestions show a series once instead of its volumes, single books as themselves (#71)', (tester) async {
    server = FakeServer();
    // a single volume, and Nordlicht in a second library
    server.books.last.details.remove('series');
    final copy = FakeSeries(server, '4', 'Nordlicht', 'Jonna Falk', server.libraries[1]);
    server.allSeries.add(copy);
    server.books.add(
      FakeBook(server, server.books.length + 1, 'Nordlicht 1', server.libraries[1])
        ..details.addAll({'series': copy, 'number_of_volume': 1, 'type': 'Manga', 'language': 'de', 'locked': <String>[]}),
    );
    await openApp(tester, '/', server: server, size: const Size(1440, 900));
    final state = GetIt.instance<AppState>();
    String name(Object entry) => switch (entry) {
      final Series s => 'Serie ${s.name} ${s.libraryId}',
      final Book b => 'Band ${b.name}',
      _ => '?',
    };

    final home = state.suggestions().map(name).toList();
    expect(home.toSet().length, home.length, reason: 'each once');
    expect(home.toSet(), {'Serie Laternen 1', 'Serie Nordlicht 1', 'Serie Kupferkatze 2', 'Band Kupferkatze 3'},
        reason: 'Nordlicht of both libraries once on the start page');
    expect(state.suggestions(2).map(name).toSet(), {'Serie Kupferkatze 2', 'Band Kupferkatze 3', 'Serie Nordlicht 2'},
        reason: 'in a library only its own');

    // the row lies further down the start page
    for (var i = 0; i < 6 && find.text('Vorschläge').evaluate().isEmpty; i++) {
      // the longest list going down: the page, not a row or the menu
      final page = tester
          .stateList<ScrollableState>(find.byType(Scrollable))
          .where((scrollable) => scrollable.axisDirection == AxisDirection.down)
          .map((scrollable) => scrollable.position)
          .reduce((a, b) => a.maxScrollExtent >= b.maxScrollExtent ? a : b);
      page.jumpTo((page.pixels + 500).clamp(0, page.maxScrollExtent));
      await settle(tester);
    }
    final row = find.ancestor(of: find.text('Vorschläge'), matching: find.byType(Shelf));
    expect(find.descendant(of: row, matching: find.byType(SeriesCard)), findsNWidgets(3));
    expect(find.descendant(of: row, matching: find.byType(BookCard)), findsOneWidget);
  });

  testWidgets('the login asks for the code of the second factor, again while it is wrong (#20)', (tester) async {
    final state = await openApp(tester, '/login', web: true, onlyOwnInstance: true);
    final login = TwoFactorLogin(FakeServer());
    await login.ready;
    ClientService.service = login;
    await tester.enterText(find.widgetWithText(TextFormField, 'E-Mail'), 'holo@example.test');
    await tester.enterText(find.widgetWithText(TextFormField, 'Passwort'), 'password');
    await tap(tester, find.widgetWithText(FilledButton, 'Anmelden'));
    expect(find.text('Gib den Code aus deiner App ein oder einen Wiederherstellungscode.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '000000');
    await tap(tester, find.widgetWithText(FilledButton, 'Weiter'));
    expect(find.textContaining('Der Code stimmt nicht'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '123456');
    await tap(tester, find.widgetWithText(FilledButton, 'Weiter'));
    expect(login.codes, [null, '000000', '123456']);
    expect(state.phase, isNot(AppPhase.signedOut));
  });

  testWidgets('two-factor login is set up with the QR code and gives recovery codes (#20)', (tester) async {
    server = FakeServer();
    await openApp(tester, '/settings/two-factor', server: server, size: const Size(1440, 1400));
    await tap(tester, find.widgetWithText(FilledButton, 'Einrichten'));
    await tester.enterText(find.byType(TextField).last, 'password');
    await tap(tester, find.widgetWithText(FilledButton, 'Weiter'));
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is SelectableText && w.data == 'GEZDGNBVGY3TQOJQ'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Code'), '123456');
    await tap(tester, find.widgetWithText(FilledButton, 'Bestätigen und einschalten'));
    expect(find.byWidgetPredicate((w) => w is SelectableText && w.data == 'aaaa-bbbb\ncccc-dddd'), findsOneWidget,
        reason: 'the recovery codes, once');
    await tap(tester, find.widgetWithText(FilledButton, 'Gespeichert'));
    expect(server.totp, true);
    expect(find.text('Noch 10 Wiederherstellungscodes'), findsOneWidget);
  });

  testWidgets('passkeys are added and removed in the settings; the first brings recovery codes (#21)', (tester) async {
    server = FakeServer();
    final browser = FakePasskeyBrowser();
    PasskeyBrowser.instance = browser;
    addTearDown(() => PasskeyBrowser.instance = PasskeyBrowser());
    await openApp(tester, '/settings/two-factor', server: server, size: const Size(1440, 1400));
    await tap(tester, find.widgetWithText(OutlinedButton, 'Passkey hinzufügen'));
    await tester.enterText(find.byType(TextField).last, 'password');
    await tap(tester, find.widgetWithText(FilledButton, 'Weiter'));
    expect(browser.asked, [{'challenge': 'abc'}], reason: 'the options of the server go to the browser');
    await tester.enterText(find.byType(TextField).last, 'YubiKey');
    await tap(tester, find.widgetWithText(FilledButton, 'Weiter'));
    expect(server.registeredCredentials.single['id'], 'a2V5');
    expect(find.byWidgetPredicate((w) => w is SelectableText && w.data == 'aaaa-bbbb'), findsOneWidget);
    await tap(tester, find.widgetWithText(FilledButton, 'Gespeichert'));
    expect(find.text('YubiKey'), findsOneWidget);

    await tap(tester, find.byTooltip('Passkey entfernen'));
    await tap(tester, find.widgetWithText(FilledButton, 'Passkey entfernen'));
    expect(server.passkeyList, isEmpty);
    expect(find.text('YubiKey'), findsNothing);
  });

  testWidgets('the login page signs in with a passkey (#21)', (tester) async {
    PasskeyBrowser.instance = FakePasskeyBrowser();
    addTearDown(() => PasskeyBrowser.instance = PasskeyBrowser());
    final state = await openApp(tester, '/login', web: true);
    final login = TwoFactorLogin(FakeServer());
    await login.ready;
    ClientService.service = login;
    await tester.enterText(find.widgetWithText(TextFormField, 'E-Mail'), 'holo@example.test');
    await tap(tester, find.widgetWithText(OutlinedButton, 'Mit Passkey anmelden'));
    expect(login.passkeyLogins, ['holo@example.test']);
    expect(state.phase, isNot(AppPhase.signedOut));
  });

  testWidgets('an empty series can be deleted by an admin', (tester) async {
    server = FakeServer();
    for (final book in server.books) {
      if (book.details['series'] == server.allSeries.first) book.details.remove('series');
    }
    await openApp(tester, '/series/1', server: server, size: const Size(1440, 900));
    await tap(tester, find.text('Serie löschen'));
    expect(find.text('Die Serie hat keine Bücher. Sie wird für alle gelöscht.'), findsOneWidget);
    await tap(tester, find.widgetWithText(FilledButton, 'Auf dem Server löschen'));
    expect(server.allSeries.map((s) => s.id), isNot(contains('1')));
  });

  testWidgets('a series is deleted with its volumes, after saying how many (#43)', (tester) async {
    final state = await open(tester, '/series/1');
    await tap(tester, find.widgetWithText(OutlinedButton, 'Auf dem Server löschen'));
    expect(find.textContaining('ihre 4 Bände werden auf dem Server'), findsOneWidget);
    await tap(tester, find.widgetWithText(FilledButton, 'Auf dem Server löschen'));
    expect(server.calls, contains('deleteSeries 1'));
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
    expect(router.routerDelegate.currentConfiguration.uri.path, '/library/1/series');
    expect(state.book(1), isNull, reason: 'its volumes are gone, too');
  });

  testWidgets('admins have the details of a series loaded again; "." is no description (#74)', (tester) async {
    server = FakeServer();
    final laternen = server.allSeries.first..description = '.';
    laternen.detailsData = SeriesDetails(
      volumes: 4,
      libraryName: 'Light Novels',
      anilist: null,
      anilistLocked: false,
      anisearch: AniSearchInfo(id: 724, url: 'https://www.anisearch.com/manga/724', synopsis: 'Eine Stadt voller Laternen.', synopsisSource: 'anisearch'),
      staff: const [],
      characters: const [],
    );
    await openApp(tester, '/series/1', server: server, size: const Size(1440, 1400));
    expect(find.text('Eine Stadt voller Laternen.'), findsOneWidget, reason: 'the German one of aniSearch instead of "."');

    await tap(tester, find.widgetWithText(OutlinedButton, 'Metadaten neu laden'));
    expect(server.calls, contains('refresh series 1'));
    expect(find.text('Laternen: Daten von AniList, MangaBaka und aniSearch werden neu geladen'), findsOneWidget);
  });

  testWidgets('admins edit a series with locks, also from the menu of its card (#43)', (tester) async {
    await open(tester, '/series/1');
    await tap(tester, find.widgetWithText(OutlinedButton, 'Metadaten bearbeiten'));
    expect(find.widgetWithText(TextFormField, 'Bände'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'ISBN'), findsNothing, reason: 'only fields of a series');
    await tester.enterText(find.widgetWithText(TextFormField, 'Titel'), 'Laternen der Nacht');
    await settle(tester);
    await tap(tester, find.text('Speichern'));
    expect(server.calls, contains('updateSeries 1 Laternen der Nacht [name]'));

    await open(tester, '/library/1/series');
    await tap(tester, find.byTooltip('Menü zu Nordlicht'));
    expect(find.text('Metadaten bearbeiten'), findsOneWidget);
    expect(find.text('Auf dem Server löschen'), findsOneWidget);
    await open(tester, '/library/1/series', admin: false);
    expect(find.byTooltip('Menü zu Nordlicht'), findsNothing);
  });

  testWidgets('users without admin rights see no administration', (tester) async {
    await open(tester, '/book/1', admin: false);
    expect(find.text('Bearbeiten'), findsNothing);
    expect(find.byTooltip('Auf dem Server löschen'), findsNothing);
    expect(find.text('Benutzer'), findsNothing);
    expect(find.text('Herunterladen'), findsOneWidget);
    await open(tester, '/users', admin: false);
    expect(find.text('Nur für Admins'), findsOneWidget);
  });

  testWidgets('the page of a book ends with titles that fit it (#48)', (tester) async {
    server = FakeServer();
    // a volume of a series: the similar series of the server
    final laternen = server.allSeries.first;
    laternen.suggestionsData = SeriesSuggestions(
      here: [SuggestedSeries(id: '2', name: 'Nordlicht', hasCover: false, reason: 'genres')],
      elsewhere: const [],
    );
    // a single volume: series and books of the collection
    final single = server.books[8]..details.remove('series');
    single.suggestionsData = const [
      BookSuggestion(isSeries: true, id: 1, name: 'Laternen'),
      BookSuggestion(isSeries: false, id: 5, name: 'Nordlicht 1'),
      BookSuggestion(isSeries: false, id: 999, name: 'not loaded'),
    ];
    // the page builds its end only when it is scrolled to
    Future<void> toTheEnd() async {
      for (var i = 0; i < 4; i++) {
        // the longest list going down: the page, not a row or the menu
        final page = tester
            .stateList<ScrollableState>(find.byType(Scrollable))
            .where((scrollable) => scrollable.axisDirection == AxisDirection.down)
            .map((scrollable) => scrollable.position)
            .reduce((a, b) => a.maxScrollExtent >= b.maxScrollExtent ? a : b);
        page.jumpTo(page.maxScrollExtent);
        await settle(tester);
      }
    }

    await openApp(tester, '/book/1', server: server, size: const Size(1440, 900));
    await toTheEnd();
    final row = find.ancestor(of: find.text('Das könnte auch passen'), matching: find.byType(SectionRow));
    expect(row, findsOneWidget);
    expect(find.descendant(of: row, matching: find.byType(SeriesCard)), findsOneWidget);

    await tester.pumpWidget(appFor(GetIt.instance<AppState>(), '/book/${single.id}'));
    await settle(tester);
    await toTheEnd();
    final names = tester
        .widgetList<SeriesCard>(find.descendant(of: find.byType(SectionRow), matching: find.byType(SeriesCard)))
        .map((card) => card.series.name);
    expect(names, ['Laternen']);
    expect(find.descendant(of: find.byType(SectionRow), matching: find.byType(BookCard)), findsOneWidget);

    // nothing that fits: no row
    await tester.pumpWidget(appFor(GetIt.instance<AppState>(), '/book/6'));
    await settle(tester);
    await toTheEnd();
    expect(find.text('Das könnte auch passen'), findsNothing);
  });

  testWidgets('a converted format can be downloaded afterwards', (tester) async {
    final state = await open(tester, '/book/3');
    await tap(tester, find.text('Konvertieren'));
    expect(find.text('Nach EPUB konvertieren'), findsNothing);
    await tap(tester, find.text('Nach PDF konvertieren'));
    expect(server.calls, contains('convert 3 pdf'));
    expect(state.book(3)!.formats.map((f) => f.name), containsAll(['epub', 'pdf']));
    expect(state.book(2)!.formats.map((f) => f.name), contains('pdf'), reason: 'a finished task of the server');
  });

  testWidgets('admins set the ISBN, which locks it against the metadata (#63)', (tester) async {
    await open(tester, '/book/1');
    await tap(tester, find.text('Bearbeiten'));
    final field = find.widgetWithText(TextFormField, 'ISBN');
    await tester.ensureVisible(field);
    expect(tester.widget<TextFormField>(field).controller!.text, '978-3-7704-4308-7');
    await tester.enterText(field, '9780000000002');
    await settle(tester);
    expect(find.byTooltip('ISBN: gesperrt'), findsOneWidget);
    await tap(tester, find.text('Speichern'));
    expect(server.calls.where((call) => call.startsWith('update 1 ')).single, endsWith('[isbn] isbn 9780000000002'));
    expect(find.widgetWithText(SelectableText, '9780000000002'), findsOneWidget);
  });

  testWidgets('editing a field locks it, the lock can be opened again', (tester) async {
    await open(tester, '/book/3');
    await tap(tester, find.text('Bearbeiten'));
    await tester.enterText(find.widgetWithText(TextFormField, 'Titel'), 'Neuer Titel');
    await tester.enterText(find.widgetWithText(TextFormField, 'Autor'), 'Neuer Autor');
    await settle(tester);
    await tap(tester, find.byTooltip('Autor: gesperrt'));
    await tap(tester, find.text('Speichern'));
    expect(server.calls, contains('update 3 Neuer Titel [name]'));
    expect(find.text('Neuer Titel'), findsWidgets);
  });

  testWidgets('every field has its lock', (tester) async {
    await open(tester, '/book/3');
    await tap(tester, find.text('Bearbeiten'));
    expect(find.byIcon(Icons.lock_open), findsNWidgets(BookField.values.length));
    expect(find.byTooltip('Serie: nicht gesperrt'), findsOneWidget);
    expect(find.byTooltip('Typ: nicht gesperrt'), findsOneWidget);
  });

  testWidgets('an error of the server is shown and nothing is lost', (tester) async {
    await open(tester, '/book/3');
    await tap(tester, find.text('Bearbeiten'));
    server.failure = Exception('x');
    await tester.enterText(find.widgetWithText(TextFormField, 'Titel'), 'Neuer Titel');
    await tap(tester, find.text('Speichern'));
    expect(find.textContaining('Das hat nicht geklappt'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Neuer Titel'), findsOneWidget);
  });

  testWidgets('a book is deleted on the server after a question', (tester) async {
    final state = await open(tester, '/library/1/all');
    await tester.tap(find.byType(Cover).first, buttons: kSecondaryButton, kind: PointerDeviceKind.mouse);
    await settle(tester);
    await tap(tester, find.text('Auf dem Server löschen'));
    expect(server.calls.where((c) => c.startsWith('delete')), isEmpty);
    await tap(tester, find.widgetWithText(FilledButton, 'Auf dem Server löschen'));
    expect(server.calls.where((c) => c.startsWith('delete')), ['delete 1']);
    expect(state.books.length, 8);
  });

  testWidgets('series with a cover show the one of the server, the others their first volume', (tester) async {
    server = FakeServer();
    server.allSeries.first.hasCover = true;
    await openApp(tester, '/library/1/series', server: server);
    expect(server.calls.where((c) => c.startsWith('seriesCover')), ['seriesCover ${server.allSeries.first.id}']);
  });

  testWidgets('a series shows only its books, in their order', (tester) async {
    await open(tester, '/library/1/series');
    await tap(tester, find.text('Nordlicht').last);
    final cards = tester.widgetList<BookCard>(find.byType(BookCard)).map((c) => c.book.name);
    expect(cards, ['Nordlicht 1', 'Nordlicht 2']);
  });

  testWidgets('the large cover of a book page reads it like the button', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester, '/book/1', size: const Size(1440, 1400));
    // named like the button for screen readers
    expect(find.bySemanticsLabel(RegExp(r'[Ll]esen$')), findsWidgets);
    semantics.dispose();
    await tester.tapAt(tester.getCenter(find.descendant(of: find.byType(InkWell), matching: find.byType(AnimatedScale)).first));
    await settle(tester);
    expect(find.byType(ReaderPage), findsOneWidget);
  });

  testWidgets('the page of a book leads to the other volumes', (tester) async {
    await open(tester, '/book/1', size: const Size(1440, 1400));
    expect(find.text('Mehr aus Laternen'), findsOneWidget);
    expect(find.text('Laternen 2'), findsWidgets);
  });

  testWidgets('the series page shows what AniList, MangaBaka and aniSearch know (#29)', (tester) async {
    server = FakeServer();
    final laternen = server.allSeries.first;
    laternen.detailsData = SeriesDetails(
      volumes: 4,
      libraryName: 'Light Novels',
      anilist: AniListInfo(id: 21, url: 'https://anilist.co/manga/21', status: 'RELEASING', averageScore: 89),
      anilistLocked: true,
      mangabaka: MangaBakaInfo(id: 377, url: 'https://mangabaka.org/manga/377', rating: 84),
      anisearch: AniSearchInfo(id: 724, url: 'https://www.anisearch.com/manga/724', score: 90, rank: 3,
          synopsis: 'Eine Stadt voller Laternen.', synopsisSource: 'anisearch'),
      staff: [SeriesPerson(anilistId: 1, name: 'Mio Hanabara', role: 'Story', url: 'https://anilist.co/staff/1')],
      characters: [
        SeriesPerson(name: 'Nebenfigur', role: 'SUPPORTING', source: 'anisearch'),
        SeriesPerson(name: 'Hauptfigur', role: 'MAIN', source: 'anisearch'),
      ],
    );
    laternen.suggestionsData = SeriesSuggestions(
      here: [SuggestedSeries(id: '2', name: 'Nordlicht', hasCover: false, reason: 'genres')],
      elsewhere: [AniListTitle(anilistId: 40, title: 'Somali', url: 'https://anilist.co/manga/40')],
    );
    laternen.reviewsData = [
      for (var i = 1; i <= 6; i++)
        SeriesReview(anilistId: i, summary: 'Review $i', score: 80, rating: 4, ratingAmount: 5, author: 'Holo', url: 'u'),
    ];
    await openApp(tester, '/series/1', server: server, size: const Size(1440, 4000));

    expect(find.text('AniList  89 · läuft'), findsOneWidget);
    expect(find.text('aniSearch  90 · Rang 3'), findsOneWidget);
    expect(find.text('Eine Stadt voller Laternen.'), findsOneWidget);
    expect(find.text('Beschreibung von aniSearch'), findsOneWidget, reason: 'its link stands next to it');
    expect(find.text('Autoren und Zeichner'), findsOneWidget);
    expect(find.text('Story'), findsOneWidget, reason: 'the role of Mio Hanabara');
    expect(tester.getTopLeft(find.text('Hauptfigur')).dx, lessThan(tester.getTopLeft(find.text('Nebenfigur')).dx),
        reason: 'main characters first');
    expect(find.text('Laternen 1'), findsWidgets, reason: 'the volumes stay on the page');
    expect(tester.getTopLeft(find.text('Laternen 1').first).dy, lessThan(tester.getTopLeft(find.text('Reviews')).dy),
        reason: 'the volumes come before the sections');
    expect(find.text('Review 5'), findsOneWidget);
    expect(find.text('Review 6'), findsNothing);
    await tap(tester, find.text('Weitere Reviews'));
    expect(find.text('Review 6'), findsOneWidget);
    expect(find.text('Weitere Reviews'), findsNothing);
    expect(find.text('Ähnliche Serien'), findsOneWidget);
    expect(find.text('Nordlicht'), findsWidgets);
    expect(find.text('Nicht auf diesem Server'), findsOneWidget);
    expect(find.text('Somali'), findsWidgets);
    expect(find.text('Daten von AniList, aniSearch, MangaBaka (CC BY-NC-SA 4.0)'), findsOneWidget);

    // admins match the sources by hand
    await tap(tester, find.text('Quellen zuordnen'));
    expect(find.byIcon(Icons.lock), findsOneWidget, reason: 'the AniList id was set by hand');
    await tester.enterText(find.widgetWithText(TextFormField, 'MangaBaka'), '');
    await tap(tester, find.text('Speichern'));
    expect(server.calls.last, 'sourceIds 1 {"mangabaka_id":null}');
  });

  testWidgets('the series page fits on a phone, in dark mode too', (tester) async {
    server = FakeServer();
    server.allSeries.first
      ..detailsData = SeriesDetails(
        volumes: 4,
        libraryName: 'Light Novels',
        anilist: AniListInfo(id: 21, url: 'u', status: 'FINISHED', averageScore: 70),
        anilistLocked: false,
        staff: [for (var i = 0; i < 8; i++) SeriesPerson(name: 'Person mit einem sehr langen Namen $i', role: 'Story & Art')],
        characters: const [],
      )
      ..reviewsData = [SeriesReview(anilistId: 1, summary: 'Lang ' * 200, rating: 1, ratingAmount: 2, author: 'A', url: 'u')];
    final state = await openApp(tester, '/series/1', server: server, size: const Size(390, 3000));
    state.setThemeMode(ThemeMode.dark);
    await settle(tester);
    expect(find.text('AniList  70 · abgeschlossen'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the design is switched in the settings, following the system too', (tester) async {
    final state = await open(tester, '/settings');
    ThemeMode shown() => tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode!;
    SegmentedButton<ThemeMode> buttons() => tester.widget(find.byType(SegmentedButton<ThemeMode>));
    expect(shown(), ThemeMode.system);
    await tap(tester, find.text('Dunkel'));
    expect(shown(), ThemeMode.dark);
    expect(buttons().selected, {ThemeMode.dark});
    await tap(tester, find.text('System'));
    expect(shown(), ThemeMode.system);
    expect(state.themeMode, ThemeMode.system);
    // the top bar switches away from what is shown
    state.setThemeMode(ThemeMode.light);
    await settle(tester);
    expect(shown(), ThemeMode.light);
    expect(buttons().selected, {ThemeMode.light});
  });

  testWidgets('a series without data from the sources shows its volumes only', (tester) async {
    await open(tester, '/series/2');
    expect(find.text('Nordlicht 1'), findsWidgets);
    for (final title in ['Autoren und Zeichner', 'Charaktere', 'Reviews', 'Ähnliche Serien', 'Quellen zuordnen']) {
      expect(find.text(title), findsNothing, reason: title);
    }
  });

  testWidgets('a book page shows its series and leads there (#29)', (tester) async {
    await open(tester, '/book/1', size: const Size(1440, 1400));
    await tap(tester, find.textContaining('Bände: 4'));
    expect(find.text('Serien in Light Novels'), findsOneWidget);
  });

  testWidgets('covers show a bar while reading and a check mark when finished', (tester) async {
    await open(tester, '/series/1');
    expect(find.byType(FinishedMark), findsOneWidget);
    expect(find.byType(ReadingBar), findsOneWidget);
  });

  testWidgets('the start page shows the rows of pinned libraries only, in their order (#60)', (tester) async {
    final state = await open(tester, '/', size: const Size(1440, 4000));
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('Neu hinzugefügt in Light Novels'), lessThan(top('Neu hinzugefügt in Manga')));

    state.movePinned(state.library(2)!, 0);
    await settle(tester);
    expect(top('Neu hinzugefügt in Manga'), lessThan(top('Neu hinzugefügt in Light Novels')), reason: 'order of the pins');

    state.togglePin(state.library(1)!);
    await settle(tester);
    expect(find.text('Neu hinzugefügt in Light Novels'), findsNothing);
    expect(find.text('Neu hinzugefügt in Manga'), findsOneWidget);
    expect(find.text('Weiterlesen'), findsOneWidget, reason: 'reading goes on across all libraries');

    state.togglePin(state.library(2)!);
    await settle(tester);
    expect(find.text('Hefte Bibliotheken an, damit ihre neuen Bücher hier erscheinen.'), findsOneWidget);
  });

  testWidgets('pinned libraries keep their order after a restart', (tester) async {
    final state = await open(tester, '/libraries');
    expect(state.pinned.map((l) => l.name), ['Light Novels', 'Manga']);
    state.movePinned(state.library(2)!, 0);
    await settle(tester);
    expect(state.pinned.map((l) => l.name), ['Manga', 'Light Novels']);
    final again = AppState(web: false);
    await again.select('home');
    expect(again.pinned.map((l) => l.name), ['Manga', 'Light Novels']);
    await settle(tester);
  });

  testWidgets('pinned libraries can be moved with the mouse', (tester) async {
    final state = await open(tester, '/');
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.text('Light Novels').first));
    await settle(tester);
    await mouse.down(tester.getCenter(find.byIcon(Icons.drag_indicator)));
    for (var i = 0; i < 8; i++) {
      await mouse.moveBy(const Offset(0, 8));
      await tester.pump(const Duration(milliseconds: 40));
    }
    await mouse.up();
    await settle(tester);
    expect(state.pinned.map((l) => l.name), ['Manga', 'Light Novels']);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('"+" is only inside a library', (tester) async {
    for (final path in ['/', '/libraries', '/settings', '/users', '/tasks']) {
      await open(tester, path);
      expect(find.byIcon(Icons.add), findsNothing, reason: path);
    }
    for (final path in ['/library/2', '/library/2/all', '/library/2/series', '/series/3']) {
      await open(tester, path);
      expect(find.byTooltip('In „Manga“ hochladen'), findsOneWidget, reason: path);
    }
    // only where the user may upload (#30)
    for (final path in ['/library/2', '/series/3']) {
      await open(tester, path, admin: false, readOnly: {2});
      expect(find.byIcon(Icons.add), findsNothing, reason: path);
    }
    await open(tester, '/library/1', admin: false, readOnly: {2});
    expect(find.byTooltip('In „Light Novels“ hochladen'), findsOneWidget);
  });

  test('titles stand under their first letter, others under # (#46)', () {
    expect(['Ärger', 'kupfer', ' Nordlicht', '7 Seeds', 'ワンピース', '', '¡Hola!'].map(letterOf),
        ['A', 'K', 'N', '#', '#', '#', '#']);
  });

  testWidgets('the letter bar jumps to the titles of a letter and follows the place (#46)', (tester) async {
    final state = await open(tester, '/library/1/all', size: const Size(360, 740));
    Finder letter(String text) => find.descendant(of: find.byType(LetterBar), matching: find.text(text));
    expect(letter('N'), findsOneWidget);
    final scroll = tester.state<ScrollableState>(
      find.descendant(of: find.byType(LetterGrid), matching: find.byType(Scrollable)).first,
    );
    expect(scroll.position.pixels, 0);
    // a letter without titles leads nowhere
    await tester.tap(letter('Q'));
    await settle(tester);
    expect(scroll.position.pixels, 0);
    await tester.tap(letter('N'));
    await settle(tester);
    expect(scroll.position.pixels, greaterThan(0));
    final place = tester.getTopLeft(find.text('Nordlicht 1')).dy;
    expect(place, lessThan(700), reason: 'on the screen');
    expect(tester.widget<Text>(letter('N')).style?.fontWeight, FontWeight.w800, reason: 'the place is marked');

    // a reload leads back to the same title
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpWidget(appFor(state, '/library/1/all'));
    await settle(tester);
    await settle(tester);
    expect(tester.getTopLeft(find.text('Nordlicht 1')).dy, closeTo(place, 1));

    // dates have no letters
    await tester.pumpWidget(appFor(state, '/library/1/all?sort=upload'));
    await settle(tester);
    expect(find.byType(LetterBar), findsNothing);
    // series have their bar, too
    await tester.pumpWidget(appFor(state, '/library/1/series'));
    await settle(tester);
    expect(letter('L'), findsOneWidget);
  });

  testWidgets('the direction of the list is kept in the address (#46)', (tester) async {
    await open(tester, '/library/1/all');
    await tap(tester, find.byTooltip('Aufsteigend'));
    final router = GoRouter.of(tester.element(find.byType(LetterGrid)));
    expect(router.routerDelegate.currentConfiguration.uri.toString(), '/library/1/all?sort=name&order=desc');
    expect(LibraryPage.allBooks(1, BookSort.upload), '/library/1/all?sort=upload');
    expect(LibraryPage.allBooks(1, BookSort.upload, false), '/library/1/all?sort=upload&order=asc');
  });

  testWidgets('a library lists its authors, an author their series and single volumes (#54)', (tester) async {
    await open(tester, '/library/1');
    await tap(tester, find.text('Autoren'));
    expect(find.text('Jonna Falk'), findsOneWidget);
    expect(find.text('1 Serie · 2 Bücher'), findsOneWidget);
    expect(find.text('Mio Hanabara'), findsOneWidget);
    expect(find.text('1 Serie · 4 Bücher'), findsOneWidget);
    expect(find.text('JF'), findsOneWidget, reason: 'initials without a picture');
    expect(
      find.descendant(of: find.byType(AuthorPicture).at(1), matching: find.byType(LoadedPicture)),
      findsOneWidget,
      reason: 'the picture of AniList',
    );
    expect(find.byType(LetterBar), findsOneWidget);
    expect(tester.getTopLeft(find.text('Jonna Falk')).dy, lessThan(tester.getTopLeft(find.text('Mio Hanabara')).dy));

    await tap(tester, find.text('Mio Hanabara'));
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
    expect(router.routerDelegate.currentConfiguration.uri.path, '/library/1/authors/mio%20hanabara');
    final cards = tester.widgetList<SeriesCard>(find.byType(SeriesCard)).map((card) => card.series.name);
    expect(cards, ['Laternen']);
    await tap(tester, find.text('Autoren in Light Novels'));
    expect(find.text('Jonna Falk'), findsOneWidget);
    expect(authorPath(1, ''), '/library/1/authors/~');
    expect(initialsOf('Eiichiro Oda'), 'EO');
  });

  testWidgets('a new library fetches series data and adult content only when chosen (#65)', (tester) async {
    await open(tester, '/libraries');
    await tap(tester, find.text('Bibliothek erstellen'));
    await tester.enterText(find.widgetWithText(TextFormField, 'Bibliotheksname'), 'Neu');
    await tap(tester, find.text('new'));
    SwitchListTile switchOf(String title) => tester.widget(find.widgetWithText(SwitchListTile, title));
    expect(switchOf('Seriendaten holen').value, isFalse);
    expect(switchOf('Inhalte für Erwachsene').onChanged, isNull, reason: 'only with series data');
    await tap(tester, find.text('Seriendaten holen'));
    await tap(tester, find.text('Inhalte für Erwachsene'));
    expect(switchOf('Inhalte für Erwachsene').value, isTrue);
    await tap(tester, find.text('Anlegen'));
    expect(server.calls, contains('createLibrary Neu new fetch adult'));
  });

  testWidgets('an author shows more series that are not on the server (#67)', (tester) async {
    await open(tester, '/library/1/authors/mio%20hanabara');
    expect(find.byType(SeriesCard), findsOneWidget);
    await tap(tester, find.widgetWithText(ChoiceChip, 'Weitere Serien'));
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
    expect(router.routerDelegate.currentConfiguration.uri.toString(), '/library/1/authors/mio%20hanabara?tab=elsewhere');
    expect(find.byType(SeriesCard), findsNothing);
    expect(find.byType(WorkTile), findsOneWidget);
    expect(find.text('Story & Art · AniList'), findsOneWidget);
    await open(tester, '/library/1/authors/jonna%20falk?tab=elsewhere');
    expect(find.textContaining('AniList kennt keine weiteren Serien'), findsOneWidget);
  });

  testWidgets('genres lead to the series and single volumes that have them (#55)', (tester) async {
    await open(tester, '/library/1');
    await tap(tester, find.text('Genres & Tags'));
    expect(find.text('Wähle Genres oder Tags. Bei mehreren erscheinen nur Titel, die alle haben.'), findsOneWidget);
    expect(find.byType(SeriesCard), findsNothing);
    await tap(tester, find.widgetWithText(FilterChip, 'Fantasy (2)'));
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
    expect(router.routerDelegate.currentConfiguration.uri.toString(), '/library/1/genres?genre=fantasy');
    final names = tester.widgetList<SeriesCard>(find.byType(SeriesCard)).map((card) => card.series.name);
    expect(names, ['Laternen', 'Nordlicht']);
    expect(find.text('2 Titel'), findsOneWidget);
    // a genre the library does not have finds nothing
    await tester.pumpWidget(appFor(GetIt.instance<AppState>(), '/library/1/genres?genre=horror'));
    await settle(tester);
    expect(find.byType(SeriesCard), findsNothing);
    expect(find.text('0 Titel'), findsOneWidget);
    expect(termKey(' Slice-of_Life '), 'slice of life');
    expect(termsPath(1, genres: ['slice of life'], tags: ['elves']), '/library/1/genres?genre=slice+of+life&tag=elves');
  });

  testWidgets('the genres of a book lead to the library (#55)', (tester) async {
    await open(tester, '/book/1');
    await tap(tester, find.descendant(of: find.byType(TermLinks), matching: find.text('Fantasy')));
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
    expect(router.routerDelegate.currentConfiguration.uri.toString(), '/library/1/genres?genre=fantasy');
    expect(find.byType(SeriesCard), findsNWidgets(2));
  });

  testWidgets('a book shows its ISBN, if it has one, to copy (#63)', (tester) async {
    await open(tester, '/book/1');
    expect(find.text('ISBN'), findsOneWidget);
    expect(find.widgetWithText(SelectableText, '978-3-7704-4308-7'), findsOneWidget);
    await open(tester, '/book/2');
    expect(find.text('ISBN'), findsNothing);
  });

  testWidgets('a library is created with a folder, scanned and removed', (tester) async {
    final state = await open(tester, '/libraries');
    await tap(tester, find.text('Bibliothek erstellen'));
    expect(find.text('.kuebiko'), findsNothing, reason: 'a folder of the server itself');
    await tester.enterText(find.widgetWithText(TextFormField, 'Bibliotheksname'), 'Neu');
    await tap(tester, find.text('Anlegen'));
    expect(find.text('Bitte einen Ordner auswählen.'), findsOneWidget);
    await tap(tester, find.text('new'));
    await tap(tester, find.text('Anlegen'));
    expect(server.calls, contains('createLibrary Neu new'));
    expect(state.pinned.last.name, 'Neu');

    Future<void> choose(String action) async {
      await tap(tester, find.byTooltip('Aktionen für Manga'));
      await tap(tester, find.text(action));
    }

    await choose('Neu scannen');
    expect(server.calls, contains('scan Manga'));
    await choose('Metadaten erneuern');
    expect(server.calls, isNot(contains('renewMetadata Manga')));
    await tap(tester, find.widgetWithText(FilledButton, 'Metadaten erneuern'));
    expect(server.calls, contains('renewMetadata Manga'));
    await choose('Entfernen');
    await tap(tester, find.text('Bibliothek entfernen'));
    expect(server.calls, contains('deleteLibrary Manga'));
    expect(state.library(2), isNull);
  });

  testWidgets('tasks: progress, retry and an uncertain match', (tester) async {
    await open(tester, '/tasks');
    expect(find.text('64 %'), findsOneWidget);
    expect(find.text('no EPUB'), findsOneWidget);
    await tap(tester, find.byTooltip('Erneut versuchen'));
    expect(server.calls, contains('retry b'));
    await tap(tester, find.text('Nordlichter'));
    await tap(tester, find.text('Treffer übernehmen'));
    expect(server.calls, contains('decide r retry 1'));
    expect(find.text('Zu prüfen'), findsNothing);
  });

  testWidgets('users are created, changed and deleted', (tester) async {
    await open(tester, '/users');
    await tap(tester, find.text('Konto erstellen'));
    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'neu');
    await tester.enterText(find.widgetWithText(TextFormField, 'E-Mail'), 'neu@example.org');
    await tester.enterText(find.widgetWithText(TextFormField, 'Passwort'), 'Geheim-123');
    await tester.enterText(find.widgetWithText(TextFormField, 'Passwort wiederholen'), 'Geheim-123');
    await tap(tester, find.text('Anlegen'));
    expect(server.calls, contains('createUser neu neu@example.org [User]'));

    await tap(tester, find.byTooltip('azusa bearbeiten'));
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged, isNull, reason: 'the last admin');
    await tap(tester, find.text('Abbrechen'));

    await tap(tester, find.byTooltip('mika bearbeiten'));
    await tap(tester, find.byType(Switch));
    await tap(tester, find.text('Speichern'));
    expect(server.calls, contains('updateUser mika [Admin]'), reason: 'admins see all libraries anyway');

    await tap(tester, find.byTooltip('neu bearbeiten'));
    await tap(tester, find.text('Benutzer löschen'));
    await tap(tester, find.widgetWithText(FilledButton, 'Benutzer löschen'));
    expect(server.calls, contains('deleteUser neu'));
  });

  testWidgets('admins choose which libraries a user sees (#59)', (tester) async {
    await open(tester, '/users');
    await tap(tester, find.byTooltip('mika bearbeiten'));
    expect(find.text('Sieht diese Bibliotheken'), findsOneWidget);
    final novels = find.widgetWithText(CheckboxListTile, 'Light Novels');
    expect(tester.widget<CheckboxListTile>(novels).value, isTrue);
    await tap(tester, novels);
    await tap(tester, find.widgetWithText(CheckboxListTile, 'Manga'));
    await tap(tester, find.text('Speichern'));
    expect(server.calls, contains('updateUser mika [User] [2]'));

    // a new account sees nothing until libraries are chosen
    await tap(tester, find.text('Konto erstellen'));
    expect(tester.widget<CheckboxListTile>(find.widgetWithText(CheckboxListTile, 'Manga')).value, isFalse);
    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'neu');
    await tester.enterText(find.widgetWithText(TextFormField, 'E-Mail'), 'neu@example.org');
    await tester.enterText(find.widgetWithText(TextFormField, 'Passwort'), 'Geheim-123');
    await tester.enterText(find.widgetWithText(TextFormField, 'Passwort wiederholen'), 'Geheim-123');
    await tap(tester, find.widgetWithText(CheckboxListTile, 'Manga'));
    await tap(tester, find.text('Anlegen'));
    expect(server.calls, contains('createUser neu neu@example.org [User] [2]'));
  });

  testWidgets('admins choose where a user may upload; that releases the library, too (#30)', (tester) async {
    await open(tester, '/users');
    await tap(tester, find.byTooltip('mika bearbeiten'));
    expect(tester.widget<CheckboxListTile>(find.widgetWithText(CheckboxListTile, 'Manga')).value, isFalse);
    await tap(tester, find.byTooltip('Darf in Manga hochladen'));
    expect(tester.widget<CheckboxListTile>(find.widgetWithText(CheckboxListTile, 'Manga')).value, isTrue);
    await tap(tester, find.text('Speichern'));
    expect(server.calls, contains('updateUser mika [User] [1, 2] upload [2]'));

    // taking a library away takes the upload with it
    await tap(tester, find.byTooltip('mika bearbeiten'));
    await tap(tester, find.widgetWithText(CheckboxListTile, 'Manga'));
    expect(tester.widget<FilterChip>(find.widgetWithText(FilterChip, 'Hochladen').last).selected, isFalse);
  });


  testWidgets('devices and profile', (tester) async {
    await open(tester, '/settings/devices');
    expect(find.text('Abmelden'), findsOneWidget, reason: 'not for this device');
    await tap(tester, find.text('Abmelden'));
    expect(server.calls, contains('logoutDevice 2'));

    await open(tester, '/settings/profile');
    await tap(tester, find.text('Speichern'));
    expect(find.text('Dieses Feld wird gebraucht.'), findsOneWidget, reason: 'the current password');
    await tester.enterText(find.widgetWithText(TextFormField, 'Aktuelles Passwort'), 'alt');
    await tap(tester, find.text('Speichern'));
    expect(server.calls, contains('profile azusa azusa@example.org alt'));
  });

  testWidgets('the sources of series details come in their order and can be switched off (#64)', (tester) async {
    await open(tester, '/settings/metadata');
    final mangabaka = find.widgetWithText(SwitchListTile, 'MangaBaka');
    expect(tester.widget<SwitchListTile>(mangabaka).value, isTrue, reason: 'on until saved otherwise');
    final names = tester
        .widgetList<SwitchListTile>(find.byType(SwitchListTile))
        .map((tile) => (tile.title as Text).data)
        .where((name) => ['AniList', 'aniSearch', 'MangaBaka'].contains(name));
    expect(names, ['AniList', 'aniSearch', 'MangaBaka'], reason: 'in their order');
    await tap(tester, mangabaka);
    await tap(tester, find.text('Speichern'));
    expect(server.calls.last, 'settings {"sources":["anilist","anisearch"]}');
    await tap(tester, find.widgetWithText(SwitchListTile, 'aniSearch'));
    await tap(tester, find.widgetWithText(SwitchListTile, 'AniList'));
    await tap(tester, find.text('Speichern'));
    expect(server.calls.last, 'settings {"sources":[]}');
  });

  testWidgets('each provider has its own labels for the application fields', (tester) async {
    await open(tester, '/settings/metadata');
    for (final name in ['AniList', 'aniSearch', 'MangaBaka']) {
      expect(find.widgetWithText(TextFormField, '$name-Client-ID (optional)', skipOffstage: false), findsOneWidget);
      expect(find.widgetWithText(TextFormField, '$name-Client-Secret (optional)', skipOffstage: false), findsOneWidget);
    }
  });

  testWidgets('a refused aniSearch token is shown and can be replaced', (tester) async {
    await open(tester, '/settings/metadata');
    expect(find.text('aniSearch hat den Token abgelehnt. Bis ein neuer eingetragen ist, fragt Kuebiko ohne Token.'), findsOneWidget);
    final field = find.widgetWithText(TextFormField, 'aniSearch-Token (optional)');
    await tester.ensureVisible(field);
    await tester.enterText(field, 'neu');
    await tap(tester, find.text('Speichern'));
    expect(server.calls.last, contains('"anisearch":"neu"'));
  });

  testWidgets('the OAuth application hint links to the provider and copies the redirect URL', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await open(tester, '/settings/metadata');
    final link = find.text('Bei anilist.co öffnen');
    await tester.ensureVisible(link);
    expect(link, findsOneWidget);
    expect(find.text('Bei mangabaka.org öffnen', skipOffstage: false), findsOneWidget);
    final copy = find.byTooltip('Kopieren');
    await tester.ensureVisible(copy);
    await tap(tester, copy);
    expect(copied, 'https://books.example.org/auth/anilist/callback');
    expect(find.text('Redirect-URL kopiert'), findsOneWidget);
  });

  testWidgets('another server is removed from the choice, the chosen one stays', (tester) async {
    final state = await open(tester, '/servers');
    ClientService.service.clients['Andere'] = FakeServer();
    await tester.pumpWidget(appFor(state, '/servers'));
    await settle(tester);
    expect(find.text('Andere'), findsOneWidget);
    await tap(tester, find.byTooltip('Andere entfernen'));
    await tap(tester, find.widgetWithText(FilledButton, 'Entfernen'));
    expect(state.clients.keys, ['home']);
    expect(find.text('Andere'), findsNothing);
    expect(state.phase, AppPhase.ready);
  });

  testWidgets('a failed loading shows the error on the open page, trying again loads the lists', (tester) async {
    final offline = _Offline()..offline = false;
    final state = await openApp(tester, '/libraries', server: offline);
    expect(find.text('Erneut versuchen'), findsNothing);
    // loading again while the page is open, as after pulling it down
    offline.offline = true;
    await tester.runAsync(state.load);
    await settle(tester);
    expect(find.text('Erneut versuchen'), findsOneWidget);
    expect(find.text('Light Novels'), findsWidgets, reason: 'what was loaded stays');
    offline.offline = false;
    await tap(tester, find.text('Erneut versuchen'));
    expect(find.text('Erneut versuchen'), findsNothing);
  });

  testWidgets('a card names the number of its volume below the title', (tester) async {
    await open(tester, '/series/1');
    final card = find.ancestor(of: find.text('Laternen 3'), matching: find.byType(BookCard)).first;
    expect(find.descendant(of: card, matching: find.text('Band 3')), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'the line fits the card');
  });

  testWidgets('an address opened while the lists load shows its page once it is known', (tester) async {
    for (final (path, shown) in const [
      ('/book/1', 'Laternen 1'),
      ('/series/2', 'Nordlicht'),
      ('/library/1/all', 'Light Novels'),
      ('/users', 'mika'),
      ('/book/999', 'Diese Seite gibt es nicht'),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await resetServices();
      final slow = _Slow();
      ClientService.service.clients['home'] = slow;
      final state = AppState(web: false, origin: Uri.parse('https://books.example.org/'));
      final selecting = state.select('home');
      await tester.pumpWidget(appFor(state, path));
      await settle(tester);
      expect(find.byType(CircularProgressIndicator), findsWidgets, reason: '$path while loading');
      slow.answer.complete();
      await selecting;
      await settle(tester);
      expect(find.text(shown), findsWidgets, reason: path);
      expect(find.byType(CircularProgressIndicator), findsNothing, reason: path);
    }
  });

  testWidgets('volumes uploaded together show as their series with the numbers', (tester) async {
    await open(tester, '/library/1');
    expect(find.text('Bände 1–4'), findsOneWidget);
    expect(find.text('Bände 1–2'), findsOneWidget);
  });

  testWidgets('a volume is marked as read and as unread from its card', (tester) async {
    await open(tester, '/library/2/all');
    await tester.tap(find.byTooltip('Als gelesen markieren').first, warnIfMissed: false);
    await settle(tester);
    expect(server.calls, contains('progress 7 100'));
    await tester.tap(find.byTooltip('Als ungelesen markieren').first, warnIfMissed: false);
    await settle(tester);
    expect(server.calls, contains('progress 7 0'));
  });

  testWidgets('only connections the server was not started with are sent', (tester) async {
    await open(tester, '/settings/connections');
    expect(find.textContaining('Verbunden mit mysql:3306'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Server'), 'other');
    await tap(tester, find.text('Speichern'));
    expect(server.calls.last, 'settings {"redis":"other"}');
  });
}

/// A server that cannot be reached until [offline] is switched off.
class _Offline extends FakeServer {
  bool offline = true;

  @override
  Future<List<Library>> getLibraries() async {
    if (offline) throw const SocketException('offline');
    return super.getLibraries();
  }
}

/// A server that answers the libraries only once [answer] is completed.
class _Slow extends FakeServer {
  final answer = Completer<void>();

  @override
  Future<List<Library>> getLibraries() async {
    await answer.future;
    return super.getLibraries();
  }
}
