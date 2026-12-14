import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:riffbook/playback.dart';
import 'package:riffbook/song.dart';

void main() {
  test('Grid changes preserve rendered onset and duration', () {
    final s = Song(
      id: 'g',
      title: 'G',
      grid: 64,
    ).put(0, tabEvent(Beat(1, 64), const Rhythm.standard(64), string: 0));
    final samples = {40: Int16List.fromList(List.filled(5000, 1000))};
    final a = GuitarMixer(s, samples).render(5000, 100);
    expect(a.any((v) => v != 0), isTrue);
    expect(
      GuitarMixer(
        s.copy(grid: 4).setMeasureGrid(0, 1),
        samples,
      ).render(5000, 100),
      a,
    );
  });
  test('Tempo changes share a continuous score clock without restarting a held tone', () {
    final song = Song(
      id: 'tempo',
      title: 'Tempo',
    ).put(0, tabEvent(Beat.zero, const Rhythm.standard(1), string: 0));
    final samples = {40: Int16List.fromList(List.filled(80000, 1000))};
    const rate = GuitarMixer.sampleRate;
    final mixer = GuitarMixer(song, samples);
    mixer.render(rate, 50);
    final afterChange = mixer.render(rate * 4 ~/ 10, 125);
    mixer.render(rate ~/ 2, 100);
    expect(mixer.position(rate.toDouble()), closeTo(.25, 1e-10));
    expect(mixer.position(rate * 1.4), closeTo(.5, 1e-10));
    expect(mixer.position(rate * 1.9), closeTo(.75, 1e-10));
    expect(afterChange.first, greaterThan(0));
  });

  test('A tempo change leaves the held sample on the same waveform', () {
    final song = Song(
      id: 'pitch',
      title: 'Pitch',
    ).put(0, tabEvent(Beat.zero, const Rhythm.standard(1), string: 0));
    final samples = {
      40: Int16List.fromList(
        List.generate(12000, (index) => (index % 73) * 210 - 7500),
      ),
    };
    final fixed = GuitarMixer(song, samples)..render(1000, 100);
    final spedUp = GuitarMixer(song, samples)..render(1000, 100);
    expect(spedUp.render(1000, 125), fixed.render(1000, 100));
  });

  test('Chord voices add and explicit rest begins in silence', () {
    final song =
        Song(id: 'riff', title: 'Drop D', tuning: [38, 45, 50, 55, 59, 64])
            .put(
              0,
              tabEvent(Beat.zero, const Rhythm.standard(4), string: 0, fret: 2),
            )
            .put(0, tabEvent(Beat.zero, const Rhythm.standard(4), string: 1))
            .put(0, tabEvent(Beat(1, 4), const Rhythm.standard(4)));
    final mixer = GuitarMixer(song, {
      40: Int16List.fromList(List.filled(20000, 1500)),
      45: Int16List.fromList(List.filled(20000, 3000)),
    });
    final frames = mixer.render(48000, 100);
    expect(frames[100], closeTo(4500 / 32768 * .2, 1e-7));
    expect(frames.skip(24000), everyElement(0));
  });

  test('The audio clock reaches measure 61 after exactly 120 seconds', () {
    final song = Song(
      id: 'long',
      title: 'Lang',
      measures: List.generate(61, (_) => Measure()),
    );
    final mixer = GuitarMixer(song, {});
    for (var second = 0; second < 120; second++) {
      mixer.render(GuitarMixer.sampleRate, 100);
    }
    expect(mixer.position(mixer.frames.toDouble()), closeTo(60, 1e-10));
  });
  test(
    'Across a bar a tied voice stays active while another string attacks',
    () {
      const quarter = Rhythm.standard(4);
      final song = Song(id: 'ties', title: 'Haltebogen')
          .addMeasure(0)
          .put(0, tabEvent(Beat(3, 4), quarter, string: 0))
          .put(1, tabEvent(Beat.zero, quarter, string: 0))
          .put(1, tabEvent(Beat.zero, quarter, string: 1));
      final target = song.measures.last.at(Beat.zero, 0)!;
      final tied = song.toggleTie(1, target);
      final samples = {
        40: Int16List.fromList(List.filled(8000, 1000)),
        45: Int16List.fromList(List.filled(8000, 2000)),
      };
      const bar = 2 * GuitarMixer.sampleRate;
      final connected = GuitarMixer(tied, samples).render(bar + 100, 100);
      final separate = GuitarMixer(song, samples).render(bar + 100, 100);
      final untied = GuitarMixer(
        tied.toggleTie(1, tied.measures.last.at(Beat.zero, 0)!),
        samples,
      ).render(bar + 100, 100);
      expect(connected[bar - 1], closeTo(1000 / 32768 * .2, 1e-8));
      expect(connected[bar], closeTo(connected[bar - 1], 1e-8));
      expect(connected[bar + 96], closeTo(3000 / 32768 * .2, 1e-7));
      expect(separate[bar], 0);
      expect(untied, separate);
    },
  );

  test('A short recorded tone sustains at half speed with stable pitch and then ends', () {
    const quarter = Rhythm.standard(4);
    var song =
        Song(id: 'hold', title: 'Gehalten', tuning: [45, 50, 55, 59, 64, 69])
            .addMeasure(0)
            .put(0, tabEvent(Beat(3, 4), quarter, string: 5))
            .put(1, tabEvent(Beat.zero, quarter, string: 5));
    song = song.toggleTie(1, song.measures.last.events.single);
    const rate = GuitarMixer.sampleRate;
    final sample = Int16List.fromList(
      List.generate(
        6000,
        (i) => (math.sin(2 * math.pi * 440 * i / (rate / 2)) * 12000).round(),
      ),
    );
    final mixer = GuitarMixer(song, {69: sample});
    final frames = mixer.render(5 * rate + 100, 50);
    final held = frames.sublist(4 * rate + 480, 4 * rate + 24480);
    var crossings = 0;
    for (var i = 1; i < held.length; i++) {
      if (held[i - 1] <= 0 && held[i] > 0) crossings++;
    }
    expect(crossings, closeTo(220, 2));
    expect(held.any((frame) => frame.abs() > .04), isTrue);
    expect(frames.skip(5 * rate), everyElement(0));
    expect(mixer.position(4 * rate.toDouble()), 1);
  });
}
