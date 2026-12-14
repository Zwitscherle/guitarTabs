import 'dart:typed_data';

import 'package:riffbook/editor.dart';

import 'tab_pdf_test.dart' show pageStreams;

import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riffbook/main.dart';
import 'package:riffbook/notation.dart';
import 'package:riffbook/notation_preferences.dart';
import 'package:riffbook/tab_grid.dart';
import 'package:riffbook/song.dart';
import 'package:riffbook/song_library.dart';

class _Library implements SongLibrary {
  final songs = <String, Song>{};
  bool fail = false;

  @override
  Future<void> delete(String id) async => songs.remove(id);

  @override
  Future<List<SongSummary>> list() async => [
    for (final song in songs.values) (id: song.id, title: song.title),
  ];

  @override
  Future<Song> open(String id) async => songs[id]!;

  @override
  Future<void> save(Song song) async {
    if (fail) throw StateError('disk full');
    songs[song.id] = song;
  }
}

void main() {
  testWidgets(
    'PDF dialog validates, cancels and exports compact single measures',
    (tester) async {
      final files = <Uint8List>[];
      final song = Song(id: 'pdf', title: 'PDF').addMeasure(0);
      await tester.pumpWidget(
        MaterialApp(
          home: EditorPage(
            song: song,
            library: _Library(),
            preferences: NotationPreferences.memory(),
            pdfDestination: (bytes, name) async {
              files.add(bytes);
              return true;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(Finder f) async {
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      final pdf = find.byTooltip('PDF speichern');
      final field = find.widgetWithText(TextField, 'Max. Takte pro Zeile');
      await tap(pdf);
      expect(find.text('75 %'), findsOneWidget);
      expect(tester.widget<TextField>(field).controller!.text, '4');
      await tester.enterText(field, '0');
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Weiter'))
            .onPressed,
        isNull,
      );
      await tap(find.text('Abbrechen'));
      expect(files, isEmpty);
      await tap(pdf);
      await tap(find.text('75 %'));
      await tap(find.text('60 %').last);
      await tester.enterText(field, '1');
      await tester.pumpAndSettle();
      await tap(find.text('Weiter'));
      for (int i = 0; i < 30 && files.isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      final lines = RegExp(r'0\.45 w 34 ([\d.]+) m ')
          .allMatches(pageStreams(files.single).join())
          .toList();
      expect(lines, hasLength(12));
      expect(
        double.parse(lines[0][1]!) - double.parse(lines[1][1]!),
        closeTo(18, .01),
      );
    },
  );
  testWidgets('Grid inheritance, local triplet and off-grid editing', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1240, 950));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(Riffbook(library: _Library()));
    await tester.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    TabGrid grid() => tester.widget<TabGrid>(find.byType(TabGrid));
    await tap(find.text('Neuer Song'));
    expect(find.bySemanticsLabel(RegExp('E4, Schlag')), findsNWidgets(8));
    await tap(find.byTooltip('Takt einfügen'));
    await tap(find.byTooltip('Taktraster'));
    await tap(find.widgetWithText(CheckedPopupMenuItem<int>, '1/16'));
    expect(find.text('Viertelnote'), findsOneWidget);
    await tap(find.text('Schlag teilen'));
    await tap(find.text('Triole'));
    expect(grid().song.measures.last.divisions[0], 3);
    await tap(find.text('Teilung ×3'));
    await tap(find.text('Raster übernehmen'));
    expect(grid().song.measures.last.divisions, isEmpty);
    await tap(find.bySemanticsLabel('E4, Schlag 1, Position 1/16'));
    await tester.enterText(find.widgetWithText(TextField, 'Bund'), '7');
    await tap(find.text('Setzen'));
    expect(
      grid().song.measures.last.events.single.rhythm.duration,
      Beat(1, 16),
    );
    await tap(find.byTooltip('Song-Einstellungen'));
    await tap(find.text('1/8').last);
    await tap(find.text('1/4').last);
    await tap(find.text('Übernehmen'));
    expect(grid().song.grid, 4);
    expect(grid().song.measures.last.grid, 16);
    await tap(find.byTooltip('Taktraster'));
    await tap(find.text('Songraster übernehmen'));
    expect(grid().song.measures.last.grid, isNull);
    final extra = find.bySemanticsLabel(RegExp('E4, Schlag 1, Position 1/16'));
    expect(extra, findsOneWidget);
    await tap(find.text('Zählzeiten'));
    await tap(extra);
    await tap(find.byTooltip('Eintrag entfernen'));
    expect(extra, findsNothing);
    expect(grid().start, Beat.zero);
  });
  testWidgets('Creates a tab, edits the tuning and retries a failed save', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final library = _Library();
    await tester.pumpWidget(Riffbook(library: library));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Neuer Song'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '5');
    await tester.tap(find.text('Setzen'));
    await tester.pumpAndSettle();
    expect(find.text('Ändern'), findsOneWidget);
    await tester.tap(find.byTooltip('Song-Einstellungen'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Titel'),
      'Drop D Riff',
    );
    await tester.tap(find.widgetWithText(DropdownButton<int>, 'E2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('D2').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Übernehmen'));
    await tester.pumpAndSettle();
    library.fail = true;
    await tester.tap(find.byTooltip('Song speichern'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Speichern fehlgeschlagen'), findsOneWidget);
    expect(library.songs, isEmpty);
    library.fail = false;
    await tester.tap(find.byTooltip('Song speichern'));
    await tester.pumpAndSettle();
    final saved = library.songs.values.single;
    expect(saved.title, 'Drop D Riff');
    expect(saved.tuning.first, 38);
    expect(saved.measures.single.events.single.fret, 5);
  });

  testWidgets(
    'Cancels and confirms deletion independently of duplicate titles',
    (tester) async {
      final library = _Library()
        ..songs['a'] = Song(id: 'a', title: 'Riff')
        ..songs['b'] = Song(id: 'b', title: 'Riff');
      await tester.pumpWidget(Riffbook(library: library));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Song löschen').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      expect(library.songs.length, 2);
      await tester.tap(find.byTooltip('Song löschen').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Löschen'));
      await tester.pumpAndSettle();
      expect(library.songs.keys, ['b']);
    },
  );
  testWidgets('Desktop grid edits a triplet and its legato with a mouse', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1240, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final library = _Library();
    await tester.pumpWidget(Riffbook(library: library));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Neuer Song'), kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Schlag teilen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Triole'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Bund'), '5');
    await tester.tap(find.text('Setzen'), kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    await tester.tap(
      find.bySemanticsLabel('E4, Schlag 1, Position 1/12'),
      kind: PointerDeviceKind.mouse,
    );
    await tester.enterText(find.widgetWithText(TextField, 'Bund'), '7');
    await tester.tap(find.text('Setzen'), kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hammer-on'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Palm Mute'));
    await tester.pumpAndSettle();
    expect(find.text('p.m.', findRichText: true), findsOneWidget);
    await tester.tap(find.byTooltip('Song speichern'));
    await tester.pumpAndSettle();
    final saved = library.songs.values.single;
    expect(saved.measures.single.divisions[0], 3);
    expect(saved.measures.single.events.last.rhythm.duration, Beat(1, 12));
    expect(saved.measures.single.events.last.legato, Legato.hammer);
    expect(saved.measures.single.events.last.muted, isTrue);
    await tester.tap(find.text('Hammer-on'));
    await tester.pumpAndSettle();
    expect(find.text('p.m.', findRichText: true), findsOneWidget);
    await tester.tap(find.byTooltip('Takt einfügen'));
    await tester.pumpAndSettle();
    expect(find.text('Takt 2 / 2'), findsOneWidget);
    await tester.tap(find.byTooltip('Takt entfernen'));
    await tester.pumpAndSettle();
    expect(find.text('Takt 1 / 1'), findsOneWidget);
  });
  testWidgets('The visible tab follows the audio position across measures', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final library = _Library()
      ..songs['long'] = Song(
        id: 'long',
        title: 'Lang',
        measures: [Measure(), Measure()],
      );
    await tester.pumpWidget(Riffbook(library: library));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lang'));
    await tester.pumpAndSettle();
    final grid = find.byType(TabGrid);
    final transport = tester.widget<TabGrid>(grid).playback;
    transport.playing = true;
    transport.position = 1.125;
    transport.setSpeed(100);
    await tester.pump();
    expect(find.text('Takt 2 / 2'), findsOneWidget);
    transport.position = 1.875;
    transport.setSpeed(100);
    await tester.pump();
    final scroll = tester
        .widget<ListView>(
          find.descendant(of: grid, matching: find.byType(ListView)),
        )
        .controller!;
    expect(scroll.offset, greaterThan(0));
  });
  for (final width in [400.0, 1240.0]) {
    testWidgets('Rhythm and palm mute are below the tab at width $width', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(width, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final library = _Library()
        ..songs['notation'] = Song(id: 'notation', title: 'Notenbild')
            .put(
              0,
              tabEvent(
                Beat.zero,
                const Rhythm.standard(8),
                string: 5,
                fret: 12,
                muted: true,
              ),
            )
            .put(0, tabEvent(Beat(1, 8), const Rhythm.standard(16)));
      await tester.pumpWidget(Riffbook(library: library));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Notenbild'));
      await tester.pumpAndSettle();
      final fret = find.text('12');
      final mark = find.text('p.m.', findRichText: true);
      expect(fret, findsOneWidget);
      expect(mark, findsOneWidget);
      expect(
        tester.getTopLeft(mark).dy,
        greaterThan(tester.getBottomLeft(fret).dy),
      );
      expect(find.bySemanticsLabel('Pause', skipOffstage: false), findsWidgets);
      expect(find.text('1/8'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'Editor counting is independent and leaves the saved score clean',
    (tester) async {
      final prefs = NotationPreferences.memory();
      await prefs.setCounts(pdf: true);
      final library = _Library()
        ..songs['count'] = Song(id: 'count', title: 'Zählen');
      await tester.pumpWidget(
        Riffbook(library: library, notationPreferences: prefs),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zählen'));
      await tester.pumpAndSettle();
      final grid = find.byType(TabGrid);
      expect(tester.widget<TabGrid>(grid).showCounts, isFalse);
      await tester.tap(find.text('Zählzeiten'));
      await tester.pumpAndSettle();
      expect(tester.widget<TabGrid>(grid).showCounts, isTrue);
      expect(find.descendant(of: grid, matching: find.text('+')), findsWidgets);
      expect(prefs.pdfCounts, isTrue);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Meine Tabs'), findsOneWidget);
      expect(find.text('Änderungen verwerfen?'), findsNothing);
    },
  );

  testWidgets('Direct rename validates the title and updates the same song', (
    tester,
  ) async {
    final library = _Library()
      ..songs['same'] = Song(id: 'same', title: 'Alter Titel');
    await tester.pumpWidget(Riffbook(library: library));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alter Titel'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Song umbenennen'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Songtitel'), ' ');
    await tester.tap(find.text('Übernehmen'));
    await tester.pumpAndSettle();
    expect(find.text('Gib einen Titel ein.'), findsOneWidget);
    await tester.tap(find.text('Abbrechen'));
    await tester.pumpAndSettle();
    expect(find.text('Alter Titel'), findsOneWidget);
    await tester.tap(find.byTooltip('Song umbenennen'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Songtitel'),
      'Neuer Titel',
    );
    await tester.tap(find.text('Übernehmen'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Song speichern'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Neuer Titel'), findsOneWidget);
    expect(library.songs.keys, ['same']);
  });

  testWidgets(
    'Target editing removes a tie and the technique dialog updates its marks',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1240, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const quarter = Rhythm.standard(4);
      final library = _Library()
        ..songs['tie'] = Song(id: 'tie', title: 'Verbindungen')
            .addMeasure(0)
            .put(0, tabEvent(Beat(3, 4), quarter, string: 5, fret: 7))
            .put(1, tabEvent(Beat.zero, quarter, string: 5, fret: 7));
      await tester.pumpWidget(Riffbook(library: library));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Verbindungen'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Nächster Takt'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Haltebogen'));
      await tester.pumpAndSettle();
      Song current() => tester.widget<TabGrid>(find.byType(TabGrid)).song;
      expect(
        ScoreNotation(current()).connectionsAt(1).single.kind,
        ConnectionKind.tie,
      );
      await tester.enterText(find.widgetWithText(TextField, 'Bund'), '9');
      await tester.tap(find.text('Ändern'));
      await tester.pumpAndSettle();
      expect(ScoreNotation(current()).connectionsAt(1), isEmpty);
      await tester.tap(find.text('Slide'));
      await tester.pumpAndSettle();
      expect(
        ScoreNotation(current()).connectionsAt(1).single.kind,
        ConnectionKind.slide,
      );
      await tester.tap(find.text('Spieltechniken'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Bend in Halbtönen'),
        '1,5',
      );
      await tester.pumpAndSettle();
      for (final mark in ['Release', 'Vibrato', 'Harmonic', 'Tapping']) {
        await tester.tap(find.text(mark));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Übernehmen'));
      await tester.pumpAndSettle();
      final event = current().measures.last.events.single;
      expect(event.marks, (
        bend: 1.5,
        release: true,
        vibrato: true,
        dead: false,
        harmonic: true,
        tapping: true,
      ));
      await tester.tap(find.text('Spieltechniken'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Bend in Halbtönen'),
        '',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dead Note'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Übernehmen'));
      await tester.pumpAndSettle();
      expect(current().measures.last.events.single.marks.bend, isNull);
      expect(current().measures.last.events.single.fretLabel, 'x');
      expect(ScoreNotation(current()).connectionsAt(1), isEmpty);
    },
  );
}
