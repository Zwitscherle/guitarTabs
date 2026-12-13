import 'package:flutter_test/flutter_test.dart';
import 'package:riffbook/notation.dart';
import 'package:riffbook/song.dart';

void main() {
  test('Note forms, flags and rest symbols vary by written duration', () {
    final values = [
      1,
      2,
      4,
      8,
      16,
      32,
    ].map((n) => RhythmGlyph(Rhythm.standard(n))).toList();
    expect(values.map((g) => g.flags), [0, 0, 0, 1, 2, 3]);
    expect(values.map((g) => g.hollow), [
      true,
      true,
      false,
      false,
      false,
      false,
    ]);
    expect(values.map((g) => g.stem), [false, true, true, true, true, true]);
    expect(
      values.map((g) => g.restSymbol.runes.single),
      List.generate(6, (i) => 0x1d13b + i),
    );
    expect(RhythmGlyph(const Rhythm.standard(4, dotted: true)).dotted, isTrue);
    expect(RhythmGlyph(const Rhythm.step(4, 3)).tuplet, 3);
    expect(RhythmGlyph(const Rhythm.step(4, 5)).denominator, 16);
    expect(RhythmGlyph(const Rhythm.step(4, 5)).tuplet, 5);
  });

  test(
    'Same-duration chords share a glyph and other durations keep their strings',
    () {
      var song = Song(id: 'chord', title: 'Akkord');
      for (final (string, duration) in [4, 4, 8].indexed) {
        song = song.put(
          0,
          tabEvent(
            Beat.zero,
            Rhythm.standard(duration),
            string: string,
            muted: string == 0,
          ),
        );
      }
      final notation = ScoreNotation(song).measure(0);
      expect(notation.signs.map((sign) => sign.notes.length), [2, 1]);
      expect(notation.signs.first.strings, 'A2·E2');
      expect(notation.techniques[Beat.zero]?.single, (
        text: 'p.m.',
        strings: 'E2',
      ));
    },
  );

  test('Counts share exact quarter, eighth, sixteenth, triplet and compound anchors', () {
    final song = Song(
      id: 'counts',
      title: 'Zählen',
    ).divide(0, 0, 1).divide(0, 1, 2).divide(0, 2, 4).divide(0, 3, 3);
    final counts = measureCounts(song, song.measures.single);
    expect(counts.values, [
      '1',
      '2',
      '+',
      '3',
      'e',
      '+',
      'a',
      '4',
      'tri',
      'ol',
    ]);
    expect(counts[Beat(3, 8)], '+');
    expect(counts[Beat(9, 16)], 'e');
    expect(counts[Beat(5, 6)], 'tri');
    final compound = song.copy(beats: 6, unit: 8);
    expect(measureCounts(compound, compound.measures.single).values, [
      '1',
      'tri',
      'ol',
      '2',
      'tri',
      'ol',
    ]);
    final free = song.divide(0, 0, 5);
    expect(countAt(free, free.measures.single, Beat.zero), '1');
    expect(countAt(free, free.measures.single, Beat(1, 20)), isNull);
  });
}
