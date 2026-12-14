import 'package:flutter_test/flutter_test.dart';
import 'package:riffbook/notation.dart';
import 'package:riffbook/song.dart';

import 'package:riffbook/notation_ink.dart';

class _Ink implements NotationInk {
  final calls = <Invocation>[];
  @override
  dynamic noSuchMethod(Invocation invocation) {
    calls.add(invocation);
  }

  Iterable<List<dynamic>> args(Symbol name) => calls
      .where((i) => i.memberName == name)
      .map((i) => i.positionalArguments);
}

void main() {
  test('Headless strokes, lower beams, upward flags and rests', () {
    _Ink draw(Song song) {
      final ink = _Ink();
      drawRhythm(
        ink,
        ScoreNotation(song).measure(0).signs,
        4,
        (p) => 50 + p.value * 400,
        0,
      );
      return ink;
    }

    final song = Song(id: 'ink', title: 'Ink');
    for (final n in gridValues) {
      final ink = draw(
        song.put(0, tabEvent(Beat.zero, Rhythm.standard(n), string: 0)),
      );
      expect(ink.args(#oval), isEmpty);
      final line = ink.args(#line).single;
      if (n == 1) {
        expect(line[1], line[3]);
      } else {
        expect([line[0], line[2]], [50, 50]);
        expect(line[3] - line[1], n == 2 ? 10 : 19);
      }
      expect(ink.args(#curve), hasLength(n < 8 ? 0 : n.bitLength - 3));
      for (final curve in ink.args(#curve)) {
        expect(curve[7], lessThan(curve[1]));
      }
    }
    for (final n in [8, 16]) {
      final ink = draw(
        song
            .put(0, tabEvent(Beat.zero, Rhythm.standard(n), string: 0))
            .put(0, tabEvent(Beat(1, n), Rhythm.standard(n), string: 0)),
      );
      final lines = ink.args(#line);
      expect(lines, hasLength(n == 8 ? 3 : 4));
      expect(lines.elementAt(1)[1], lines.first[3]);
      expect(ink.args(#curve), isEmpty);
    }
    final ink = draw(
      song
          .put(
            0,
            tabEvent(
              Beat.zero,
              const Rhythm.standard(8, dotted: true),
              string: 1,
            ),
          )
          .put(0, tabEvent(Beat(3, 16), const Rhythm.standard(16))),
    );
    expect(ink.args(#oval), hasLength(1));
    expect(ink.args(#label), hasLength(1));
  });
  test('Counts use inherited grid and stay bounded for large divisions', () {
    final s = Song(id: 'g', title: 'G');
    expect(measureCounts(s, s.measures.first).values, [
      '1',
      '+',
      '2',
      '+',
      '3',
      '+',
      '4',
      '+',
    ]);
    final a = s.setMeasureGrid(0, 2).divide(0, 1, 1000000);
    expect(measureCounts(a, a.measures.first).values, ['1', '2', '3']);
    final g = TimeGrid(a, a.measures.first);
    expect(g.length, 1000002);
    expect(g.at(1000001), Beat(1, 2));
  });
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
