import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:riffbook/song.dart';
import 'package:riffbook/tab_pdf.dart';

Song printFixture() {
  const quarter = Rhythm.standard(4);
  var song = Song(
    id: 'pdf',
    title: 'Rückwärts · Drop D',
    tuning: [38, 45, 50, 55, 59, 64],
    measures: List.generate(8, (_) => Measure()),
  );
  for (var index = 0; index < 24; index++) {
    song = song.put(
      0,
      tabEvent(
        Beat(index, 32),
        const Rhythm.standard(32),
        string: 0,
        fret: 10 + index % 8,
        muted: index == 0,
        legato: index == 1
            ? Legato.hammer
            : index == 8
            ? Legato.pull
            : null,
      ),
    );
  }
  song = song.toggleSlide(0, song.measures.first.events[2]);
  song = song.put(0, tabEvent(Beat(3, 4), const Rhythm.step(4, 3)));
  song = song.put(
    0,
    tabEvent(Beat(5, 6), const Rhythm.step(4, 5), string: 1, fret: 12),
  );
  song = song.put(
    0,
    tabEvent(
      Beat.zero,
      const Rhythm.standard(4, dotted: true),
      string: 5,
      fret: 12,
      marks: (
        bend: 1.0,
        release: true,
        dead: false,
        vibrato: true,
        harmonic: true,
        tapping: true,
      ),
    ),
  );

  for (var index = 1; index < song.measures.length; index++) {
    for (var step = 0; step < 32; step++) {
      song = song.put(
        index,
        tabEvent(
          Beat(step, 32),
          const Rhythm.standard(32),
          string: 0,
          fret: 10 + step % 8,
        ),
      );
    }
    for (var beat = 0; beat < 4; beat++) {
      final position = Beat(beat, 4);
      song = song.put(index, tabEvent(position, quarter, string: 5, fret: 12));
      if (index > 1 || beat > 0) {
        song = song.toggleTie(index, song.measures[index].at(position, 5)!);
      }
    }
    // Keep a full chord on one column and carry ties through dense systems.
    for (var string = 1; string <= 4; string++) {
      song = song.put(
        index,
        tabEvent(Beat.zero, quarter, string: string, fret: 16 + string),
      );
    }
    if (index > 1) {
      song = song.toggleTie(index, song.measures[index].at(Beat.zero, 3)!);
    }
    for (var step = 11; step < 32; step++) {
      song = song.put(
        index,
        tabEvent(
          Beat(step, 32),
          const Rhythm.standard(32),
          string: 3,
          fret: 19,
        ),
      );
      if (step > 11) {
        song = song.toggleTie(
          index,
          song.measures[index].at(Beat(step, 32), 3)!,
        );
      }
    }
  }
  return song;
}

List<String> pageStreams(Uint8List bytes) {
  final pdf = latin1.decode(bytes);
  return [
    for (final reference in RegExp(r'/Contents (\d+) 0 R').allMatches(pdf))
      readStream(pdf, bytes, reference[1]!),
  ];
}

String readStream(String pdf, Uint8List bytes, String objectId) {
  final stream = RegExp(
    '^$objectId 0 obj\\s*<<(.*?)>>\\s*stream\\n',
    multiLine: true,
    dotAll: true,
  ).firstMatch(pdf)!;
  final length = int.parse(
    RegExp(r'/Length\s+(\d+)').firstMatch(stream[1]!)![1]!,
  );
  final data = bytes.sublist(stream.end, stream.end + length);
  return latin1.decode(
    stream[1]!.contains('/FlateDecode') ? zlib.decode(data) : data,
  );
}

final _path = RegExp(r'[-.\d ]+ (?:m|l|c|re)\s');
final _text = RegExp(r'BT .*? ET');
final _connection = RegExp(
  r'0\.984 w [-.\d]+ ([-.\d]+) m (?:[-.\d]+ ){5}([-.\d]+) c S',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Printed line limit, fret size, margins and staff height', () async {
    var s = Song(
      id: 'g',
      title: 'G',
      measures: List.generate(8, (_) => Measure()),
    );
    for (int i = 0; i < 8; i++) {
      s = s.put(
        i,
        tabEvent(Beat.zero, const Rhythm.standard(4), string: 1, fret: 2),
      );
    }
    final staff = RegExp(r'0\.45 w 34 ([\d.]+) m ([\d.]+) ');
    for (final scale in TabScale.values) {
      for (final limit in [2, 4]) {
        final pages = pageStreams(
          await buildTabPdf(s, scale: scale, measuresPerLine: limit),
        );
        final content = pages.join(' ');
        final lines = staff.allMatches(content).toList();
        final systems = scale == TabScale.original && limit == 4
            ? 3
            : 8 ~/ limit;
        expect(lines, hasLength(6 * systems));
        expect(
          double.parse(lines.first[1]!) - double.parse(lines[5][1]!),
          closeTo(150 * scale.factor, .01),
        );
        expect(lines.every((l) => double.parse(l[2]!) <= 528), isTrue);
        expect(content, contains('34.01575 '));
        expect(
          RegExp(r' 11 Tf ').allMatches(content).length,
          8 + 4 * pages.length,
        );
      }
    }
    await expectLater(buildTabPdf(s, measuresPerLine: 0), throwsArgumentError);
  });

  test('Dense tabs export as vector A4 pages in both count modes', () async {
    final song = printFixture();
    final font = ByteData.sublistView(
      await File('assets/fonts/DejaVuSans.ttf').readAsBytes(),
    );
    final music = ByteData.sublistView(
      await File('assets/fonts/NotoMusic-Regular.ttf').readAsBytes(),
    );
    final plain = await buildTabPdf(song, fontData: font, musicFontData: music);
    final counted = await buildTabPdf(
      song,
      fontData: font,
      musicFontData: music,
      showCounts: true,
    );
    for (final bytes in [plain, counted]) {
      final pdf = latin1.decode(bytes);
      expect(pdf, startsWith('%PDF-'));
      expect(RegExp(r'/Type\s*/Page\b').allMatches(pdf).length, greaterThan(1));
      expect(pdf, isNot(contains('/Subtype /Image')));
    }
    final plainPages = pageStreams(plain);
    final countedPages = pageStreams(counted);
    expect(countedPages.length, plainPages.length);
    expect(countedPages.length, greaterThan(1));
    for (final (index, page) in countedPages.indexed) {
      expect(
        _path.allMatches(page).map((mark) => mark[0]),
        orderedEquals(
          _path.allMatches(plainPages[index]).map((mark) => mark[0]),
        ),
      );
      expect(
        _text.allMatches(page).length,
        greaterThan(_text.allMatches(plainPages[index]).length),
      );
    }
    const preview = String.fromEnvironment('TAB_PDF_DIR');
    if (preview.isNotEmpty) {
      for (final scale in TabScale.values) {
        await File(
          '$preview/${scale.name}.pdf',
        ).writeAsBytes(await buildTabPdf(song, scale: scale, showCounts: true));
      }
    }
    if (Platform.environment['RIFFBOOK_TEST_EXPORT_DIR'] case final path?) {
      await File('$path/riffbook-counted.pdf').writeAsBytes(counted);
      await File('$path/riffbook-plain.pdf').writeAsBytes(plain);
    }
  });

  test(
    'A tie across adjacent bars in one system is a single complete arc',
    () async {
      const quarter = Rhythm.standard(4);
      final song = Song(id: 'tie', title: 'Haltebogen', beats: 1)
          .addMeasure(0)
          .put(0, tabEvent(Beat.zero, quarter, string: 3, fret: 12))
          .put(1, tabEvent(Beat.zero, quarter, string: 3, fret: 12));
      final tied = song.toggleTie(1, song.measures[1].events.single);
      final page = pageStreams(
        await buildTabPdf(tied, scale: TabScale.original),
      ).single;
      final arc = _connection.allMatches(page).single;
      expect(arc[1], arc[2]);
    },
  );
}
