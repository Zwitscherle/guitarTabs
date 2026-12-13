import 'package:flutter_test/flutter_test.dart';
import 'package:riffbook/song.dart';

void main() {
  test('Mixed triplet, quintuplet, dotted note and rest fill 4/4 exactly', () {
    var song = Song(
      id: 'mixed',
      title: 'Gemischt',
    ).divide(0, 0, 3).divide(0, 1, 5);
    for (var step = 0; step < 3; step++) {
      song = song.put(
        0,
        tabEvent(Beat(step, 12), const Rhythm.step(4, 3), string: 0),
      );
    }
    for (var step = 0; step < 5; step++) {
      song = song.put(
        0,
        tabEvent(Beat(5 + step, 20), const Rhythm.step(4, 5), string: 0),
      );
    }
    song = song.put(
      0,
      tabEvent(Beat(1, 2), const Rhythm.standard(4, dotted: true), string: 0),
    );
    song = song.put(0, tabEvent(Beat(7, 8), const Rhythm.standard(8)));
    final events = song.measures.single.events;
    expect(events[8].start, Beat(1, 2));
    expect(events.last.start + events.last.rhythm.duration, Beat(1, 1));
    expect(const Rhythm.step(4, 7).duration, Beat(1, 28));
    expect(song.measures.single.points(4, 4), contains(Beat(9, 20)));
  });

  test('A 3/4 measure accepts chords and rejects overlap and overflow', () {
    final song = Song(id: 'chord', title: 'Akkord', beats: 3)
        .put(
          0,
          tabEvent(Beat.zero, const Rhythm.standard(2), string: 0, fret: 3),
        )
        .put(
          0,
          tabEvent(Beat.zero, const Rhythm.standard(4), string: 1, fret: 2),
        );
    expect(song.measureLength, Beat(3, 4));
    expect(
      () => song.put(
        0,
        tabEvent(Beat(1, 4), const Rhythm.standard(4), string: 0),
      ),
      throwsFormatException,
    );
    expect(
      () => song.put(
        0,
        tabEvent(Beat(1, 2), const Rhythm.standard(2), string: 0),
      ),
      throwsFormatException,
    );
    expect(song.measures.single.events.length, 2);
    expect(
      song
          .copy(tuning: [38, 45, 50, 55, 59, 64])
          .measures
          .single
          .at(Beat.zero, 0)
          ?.fret,
      3,
    );
  });

  test('Deleting the middle note removes its incoming and outgoing legato', () {
    var song = Song(id: 'legato', title: 'Legato');
    for (final (index, fret) in [5, 7, 5].indexed) {
      song = song.put(
        0,
        tabEvent(
          Beat(index, 4),
          const Rhythm.standard(4),
          string: 0,
          fret: fret,
          muted: index == 2,
        ),
      );
    }
    song = song.toggleLegato(0, song.measures[0].events[1], Legato.hammer);
    song = song.toggleLegato(0, song.measures[0].events[2], Legato.pull);
    expect(song.measures[0].events.map((event) => event.legato), [
      null,
      Legato.hammer,
      Legato.pull,
    ]);
    song = song.erase(0, Beat(1, 4), 0);
    expect(song.measures[0].events.map((event) => event.legato), [null, null]);
    expect(song.measures[0].events.last.muted, isTrue);
  });
}
