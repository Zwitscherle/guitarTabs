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
  }
  return song;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
    expect(counted, isNot(orderedEquals(plain)));
    if (Platform.environment['RIFFBOOK_TEST_EXPORT_DIR'] case final path?) {
      await File('$path/riffbook-counted.pdf').writeAsBytes(counted);
      await File('$path/riffbook-plain.pdf').writeAsBytes(plain);
    }
  });
}
