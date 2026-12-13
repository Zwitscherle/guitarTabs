import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import 'song.dart';

typedef _Attack = ({
  double start,
  double end,
  int pitch,
  bool muted,
  bool tied,
});
typedef _Voice = ({
  _Attack attack,
  Int16List sample,
  double rate,
  int frame,
  _SustainLoop? loop,
});

/// Mixes the guitar samples on a sample clock. Tempo and pitch are independent.
final class GuitarMixer {
  GuitarMixer(Song song, this.samples)
    : length = song.length,
      bpm = song.bpm,
      _attacks = _planAttacks(song);

  static List<_Attack> _planAttacks(Song song) {
    final attacks = <_Attack>[];
    final owners = <String, int>{};
    for (final (index, measure) in song.measures.indexed) {
      final measureStart = index * song.measureLength.value;
      for (final event in measure.events) {
        final string = event.string;
        if (string == null || event.marks.dead) continue;
        final end = measureStart + (event.start + event.rhythm.duration).value;
        final owner = owners[event.links.tie];
        if (owner != null) {
          final first = attacks[owner];
          attacks[owner] = (
            start: first.start,
            end: end,
            pitch: first.pitch,
            muted: first.muted,
            tied: true,
          );
          owners[event.id] = owner;
        } else {
          owners[event.id] = attacks.length;
          attacks.add((
            start: measureStart + event.start.value,
            end: end,
            pitch: song.tuning[string] + event.fret,
            muted: event.muted,
            tied: false,
          ));
        }
      }
    }
    return attacks;
  }

  static const sampleRate = 48000;
  static const rootPitches = [
    36,
    41,
    45,
    48,
    52,
    55,
    59,
    64,
    67,
    71,
    74,
    80,
    85,
  ];
  final Map<int, Int16List> samples;
  final double length;
  final double bpm;
  final List<_Attack> _attacks;
  final _voices = <_Voice>[];
  final _loops = <int, _SustainLoop?>{};
  final _segments = <({int frame, double score, double slope})>[];
  var _next = 0;
  var frames = 0;

  static double wholeNotesPerFrame(double bpm, int percent) =>
      bpm * (percent / 100) / (240 * sampleRate);

  double position(double frame) {
    final segment = _segments.lastWhere(
      (segment) => segment.frame <= frame,
      orElse: () => (frame: 0, score: 0.0, slope: 0.0),
    );
    return math.min(
      length,
      segment.score + (frame - segment.frame) * segment.slope,
    );
  }

  Float32List render(int count, int percent) {
    final slope = wholeNotesPerFrame(bpm, percent);
    if (_segments.isEmpty || _segments.last.slope != slope) {
      _segments.add((
        frame: frames,
        score: position(frames.toDouble()),
        slope: slope,
      ));
    }
    final segment = _segments.last;
    final output = Float32List(count);
    for (var index = 0; index < count; index++, frames++) {
      final score = segment.score + (frames - segment.frame) * slope;
      if (score >= length) {
        frames += count - index;
        break;
      }
      while (_next < _attacks.length &&
          _attacks[_next].start <= score + 1e-12) {
        final attack = _attacks[_next++];
        final root = samples.keys.reduce(
          (a, b) =>
              (a - attack.pitch).abs() <= (b - attack.pitch).abs() ? a : b,
        );
        final rate = .5 * math.pow(2, (attack.pitch - root) / 12);
        final sample = samples[root]!;
        _voices.add((
          attack: attack,
          sample: sample,
          rate: rate,
          frame: frames,
          loop: attack.tied
              ? _loops.putIfAbsent(root, () => _SustainLoop.build(sample, root))
              : null,
        ));
      }
      var sample = 0.0;
      for (var i = _voices.length - 1; i >= 0; i--) {
        final voice = _voices[i];
        final age = frames - voice.frame;
        final position = age * voice.rate;
        if (voice.attack.end <= score ||
            voice.loop == null && position >= voice.sample.length - 1) {
          _voices.removeAt(i);
          continue;
        }
        final fadeOut = math.min(
          1.0,
          (voice.attack.end - score) / (slope * 192),
        );
        final fadeIn = math.min(1.0, age / 48);
        final mute = voice.attack.muted ? math.exp(-age / 3400) * .8 : 1.0;
        final value =
            voice.loop?.sampleAt(voice.sample, position) ??
            _interpolate(voice.sample, position);
        sample += (value / 32768) * fadeIn * fadeOut * mute * .2;
      }
      output[index] = sample.clamp(-1.0, 1.0);
    }
    return output;
  }
}

double _interpolate(Int16List sample, double position) {
  final left = position.floor();
  if (left + 1 >= sample.length) return 0;
  return sample[left] + (sample[left + 1] - sample[left]) * (position - left);
}

/// Repeats a phase-aligned passage after the attack and crossfades at its seam.
final class _SustainLoop {
  const _SustainLoop(this.start, this.period, this.blend);
  final double start;
  final double period;
  final double blend;

  static _SustainLoop? build(Int16List sample, int root) {
    const sourceRate = GuitarMixer.sampleRate / 2;
    final nominal = sourceRate / (440 * math.pow(2, (root - 69) / 12));
    if (sample.length < nominal * 6) return null;
    final start = math.min(sourceRate * .20, sample.length * .35);
    final estimate = _estimatePeriod(sample, start.toInt(), nominal);
    final blend = estimate * 2;
    final count =
        ((math.min(sample.length - 2.0, start + sourceRate * .38) -
                    start -
                    blend) /
                estimate)
            .floor();
    if (count < 3) return null;
    return _SustainLoop(start, count * estimate, blend);
  }

  static double _estimatePeriod(Int16List sample, int start, double nominal) {
    final span = math.min(sample.length - start, 8 * nominal.ceil());
    final firstLag = (nominal * .92).floor().clamp(2, sample.length - 1);
    final lastLag = (nominal * 1.08).ceil();
    final window = span - lastLag;
    if (window < 8) return nominal;

    double error(int lag) {
      var mismatch = 0.0;
      var energy = 0.0;
      for (var i = 0; i < window; i++) {
        final a = sample[start + i];
        final b = sample[start + i + lag];
        mismatch += (a - b) * (a - b);
        energy += a * a + b * b;
      }
      return energy > 0 ? mismatch / energy : 1;
    }

    var bestLag = nominal.round();
    var best = double.infinity;
    for (var lag = firstLag; lag <= lastLag; lag++) {
      final difference = error(lag);
      if (difference < best) {
        best = difference;
        bestLag = lag;
      }
    }
    // Sub-sample interpolation keeps the repeated passage in tune.
    if (bestLag <= firstLag || bestLag >= lastLag) return nominal;
    final left = error(bestLag - 1);
    final right = error(bestLag + 1);
    final curvature = left + right - 2 * best;
    return bestLag + (curvature > 0 ? .5 * (left - right) / curvature : 0);
  }

  double sampleAt(Int16List sample, double position) {
    final seam = start + period;
    final end = seam + blend;
    var x = position;
    if (x >= end) x = start + blend + (x - end) % period;
    if (x < seam) return _interpolate(sample, x);
    final weight = (x - seam) / blend;
    return _interpolate(sample, x) * (1 - weight) +
        _interpolate(sample, start + x - seam) * weight;
  }
}

/// Drives the mixed stream and exposes its audible musical position.
final class TabPlayback extends ChangeNotifier {
  final _engine = SoLoud.instance;
  AudioSource? _source;
  SoundHandle? _handle;
  GuitarMixer? _mixer;
  Timer? _feeder;
  static Future<Map<int, Int16List>>? _sampleCache;
  int _generation = 0;
  bool _disposed = false;

  bool playing = false;
  bool loading = false;
  double position = 0;
  int speed = 100;
  String? error;

  static Future<Map<int, Int16List>> _loadSamples() async => Map.fromEntries(
    await Future.wait(
      GuitarMixer.rootPitches.map((pitch) async {
        final data = await rootBundle.load('assets/guitar/$pitch.pcm');
        return MapEntry(
          pitch,
          Int16List.fromList([
            for (var offset = 0; offset < data.lengthInBytes; offset += 2)
              data.getInt16(offset, Endian.little),
          ]),
        );
      }),
    ),
  );

  Future<void> play(Song song) async {
    if (playing || loading || _disposed) return;
    if (_handle case final handle?) {
      _engine.setPause(handle, false);
      playing = true;
      notifyListeners();
      return;
    }
    final generation = ++_generation;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final samples = await (_sampleCache ??= _loadSamples());
      if (generation != _generation) return;
      if (!_engine.isInitialized) {
        await _engine.init(sampleRate: GuitarMixer.sampleRate, bufferSize: 480);
      }
      if (generation != _generation) return;
      final mixer = GuitarMixer(song, samples);
      final source = _engine.setBufferStream(
        bufferingType: BufferingType.released,
        bufferingTimeNeeds: .04,
        sampleRate: GuitarMixer.sampleRate,
        channels: Channels.mono,
        format: BufferType.f32le,
      );
      _source = source;
      _mixer = mixer;
      _feed(mixer, source, 0);
      final handle = _engine.play(source, paused: true);
      if (generation != _generation) return;
      _handle = handle;
      _engine.setPause(handle, false);
      playing = true;
      _feeder = Timer.periodic(const Duration(milliseconds: 8), (_) => _tick());
    } catch (exception) {
      if (generation != _generation) return;
      _reset();
      error = 'Audio konnte nicht gestartet werden. $exception';
      _sampleCache = null;
    } finally {
      if (generation == _generation) {
        loading = false;
        notifyListeners();
      }
    }
  }

  void _feed(GuitarMixer mixer, AudioSource source, int consumed) {
    final count = consumed + 2880 - mixer.frames;
    if (count < 480) return;
    final data = mixer.render(count, speed);
    _engine.addAudioDataStream(source, data.buffer.asUint8List());
  }

  void _tick() {
    if (!playing) return;
    try {
      final source = _source!;
      final mixer = _mixer!;
      final mixed = _engine.getStreamTimeConsumed(source);
      final delay =
          _engine.getOutputLatency() + _engine.getHardwareOutputLatency();
      final frame = mixed.inMicroseconds * GuitarMixer.sampleRate / 1000000;
      final audible = math.max(
        0.0,
        frame - delay.inMicroseconds * GuitarMixer.sampleRate / 1000000,
      );
      position = math.max(position, mixer.position(audible));
      if (position >= mixer.length) {
        _reset();
      } else {
        _feed(mixer, source, frame.floor());
      }
      notifyListeners();
    } catch (exception) {
      _reset();
      error = 'Die Wiedergabe wurde unterbrochen. $exception';
      notifyListeners();
    }
  }

  void pause() {
    if (!playing) return;
    _engine.setPause(_handle!, true);
    playing = false;
    notifyListeners();
  }

  void setSpeed(int value) {
    speed = value;
    notifyListeners();
  }

  void _reset() {
    _feeder?.cancel();
    _feeder = null;
    final source = _source;
    _source = null;
    _handle = null;
    _mixer = null;
    if (source != null) unawaited(_engine.disposeSource(source));
    position = 0;
    playing = false;
  }

  void stop() {
    if (!playing && !loading && _source == null) return;
    _generation++;
    loading = false;
    _reset();
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _reset();
    super.dispose();
  }
}
