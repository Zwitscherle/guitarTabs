import 'package:flutter_test/flutter_test.dart';
import 'package:riffbook/song.dart';

const quarter = Rhythm.standard(4);

Song acrossBar({int fret = 3, int string = 0, Beat start = Beat.zero}) =>
    Song(id: 'tie', title: 'Haltebogen')
        .addMeasure(0)
        .put(0, tabEvent(Beat(3, 4), quarter, string: 0, fret: 3))
        .put(1, tabEvent(start, quarter, string: string, fret: fret));

void main() {
  test(
    'A tie keeps stable note IDs and breaks when its pitch or timing changes',
    () {
      var song = acrossBar();
      final source = song.measures.first.events.single;
      final target = song.measures.last.events.single;
      song = song.toggleTie(1, target);
      final tied = song.measures[1].events.single;
      expect(tied.links.tie, source.id);

      final changed = song.put(1, tied.edit(fret: 6));
      expect(changed.measures[1].events.single.id, target.id);
      expect(changed.measures[1].events.single.links.tie, isNull);
      expect(song.addMeasure(0).measures[2].events.single.links.tie, isNull);
      expect(
        song
            .erase(0, source.start, source.string)
            .measures[1]
            .events
            .single
            .links
            .tie,
        isNull,
      );
    },
  );

  test('A tie refuses a different fret, string, gap or explicit rest', () {
    for (final song in [
      acrossBar(fret: 4),
      acrossBar(string: 1),
      acrossBar(start: Beat(1, 4)),
      acrossBar(start: Beat(1, 4)).put(1, tabEvent(Beat.zero, quarter)),
    ]) {
      final target = song.measures[1].events.last;
      expect(() => song.toggleTie(1, target), throwsFormatException);
    }
  });

  test(
    'Slide points to its original source and local marks remain independent',
    () {
      var song = acrossBar(fret: 7);
      final source = song.measures[0].events.single;
      final target = song.measures[1].events.single;
      final marks = (
        bend: 2.0,
        release: true,
        vibrato: true,
        dead: false,
        harmonic: true,
        tapping: true,
      );
      song = song.put(1, target.edit(muted: true, marks: marks));
      song = song.toggleSlide(1, song.measures[1].events.single);
      final edited = song.measures[1].events.single;
      expect(edited.links.slide, source.id);
      expect(edited.marks, marks);
      expect(edited.muted, isTrue);
      final cleared = song.toggleSlide(1, edited).measures[1].events.single;
      expect(cleared.links.slide, isNull);
      expect(cleared.marks, marks);
      expect(cleared.rhythm, quarter);

      final wrongString = acrossBar(fret: 7, string: 1);
      expect(
        () => wrongString.toggleSlide(1, wrongString.measures[1].events.single),
        throwsFormatException,
      );
      final dead = edited.edit(
        marks: (
          bend: null,
          release: false,
          vibrato: false,
          dead: true,
          harmonic: false,
          tapping: false,
        ),
      );
      final muted = song.put(1, dead).measures[1].events.single;
      expect(muted.fretLabel, 'x');
      expect(muted.links.slide, isNull);
      expect(
        () => song.put(
          1,
          edited.edit(
            marks: (
              bend: 0,
              release: false,
              vibrato: false,
              dead: false,
              harmonic: false,
              tapping: false,
            ),
          ),
        ),
        throwsFormatException,
      );
    },
  );
}
