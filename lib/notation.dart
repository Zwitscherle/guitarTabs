import 'song.dart';

/// The written value of a note or rest, independent of its position.
final class RhythmGlyph {
  RhythmGlyph(Rhythm rhythm)
    : denominator = rhythm.denominator * _binaryParts(rhythm.subdivision ?? 1),
      dotted = rhythm.dotted,
      subdivision = rhythm.subdivision;

  final int denominator;
  final bool dotted;
  final int? subdivision;

  int get flags => (denominator.bitLength - 3).clamp(0, 6);
  double get stemLength => denominator == 2 ? 10 : 19;
  bool get stem => denominator > 1;
  int? get tuplet {
    final parts = subdivision;
    return parts != null && _binaryParts(parts) != parts ? parts : null;
  }

  String get restSymbol =>
      String.fromCharCode(0x1d13b + (denominator.bitLength - 1).clamp(0, 7));

  static int _binaryParts(int count) => 1 << (count.bitLength - 1);
}

/// Tones with a common onset and duration share a rhythm sign.
typedef RhythmSign = ({
  Beat position,
  RhythmGlyph glyph,
  List<TabEvent> notes,
  int voice,
  String? strings,
  bool rest,
});

typedef TechniqueLabel = ({String text, String? strings});

enum ConnectionKind { tie, slide, hammer, pull }

typedef ScorePosition = ({int measure, TabEvent event});
typedef NoteConnection = ({
  ScorePosition from,
  ScorePosition to,
  ConnectionKind kind,
});

/// The musical labels and links shared by both renderers.
final class ScoreNotation {
  ScoreNotation(this.song) {
    final locations = <String, ScorePosition>{
      for (final (measure, data) in song.measures.indexed)
        for (final event in data.events)
          event.id: (measure: measure, event: event),
    };
    void add(ScorePosition to, String? id, ConnectionKind kind) {
      final from = locations[id];
      if (from == null) return;
      final link = (from: from, to: to, kind: kind);
      (_connections[from.measure] ??= []).add(link);
      if (from.measure != to.measure) {
        (_connections[to.measure] ??= []).add(link);
      }
    }

    for (final to in locations.values) {
      final links = to.event.links;
      add(to, links.tie, ConnectionKind.tie);
      add(to, links.slide, ConnectionKind.slide);
      if (links.legato case final kind?) {
        add(
          to,
          links.legatoSource,
          kind == Legato.hammer ? ConnectionKind.hammer : ConnectionKind.pull,
        );
      }
    }
  }

  final Song song;
  final _connections = <int, List<NoteConnection>>{};
  List<NoteConnection> connectionsAt(int measure) =>
      _connections[measure] ?? const [];

  String _strings(Iterable<TabEvent> events) =>
      events.map((e) => pitchName(song.tuning[e.string!])).join('·');

  MeasureNotation measure(int index) {
    final measure = song.measures[index];
    final onsets = <Beat, List<TabEvent>>{};
    for (final event in measure.events) {
      (onsets[event.start] ??= []).add(event);
    }
    final stringActivity = List.filled(6, 0);
    for (final event in measure.events) {
      if (event.string case final string?) stringActivity[string]++;
    }
    final mainString = stringActivity.indexOf(
      stringActivity.reduce((a, b) => a > b ? a : b),
    );
    final lastVoice = <int, int>{mainString: 0};
    final signs = <RhythmSign>[];
    final techniques = <Beat, List<TechniqueLabel>>{};
    for (final MapEntry(key: position, value: events) in onsets.entries) {
      final groups = <(int, int?, bool), List<TabEvent>>{};
      final marks = <String, List<TabEvent>>{};
      for (final event in events) {
        final rhythm = event.rhythm;
        (groups[(rhythm.denominator, rhythm.subdivision, rhythm.dotted)] ??= [])
            .add(event);
        for (final label in _marks(event)) {
          (marks[label] ??= []).add(event);
        }
      }
      final ordered = groups.values.toList()
        ..sort(
          (a, b) => _preferredVoice(
            a,
            lastVoice,
          ).compareTo(_preferredVoice(b, lastVoice)),
        );
      final used = <int>{};
      for (final group in ordered) {
        final rest = group.first.string == null;
        var voice = _preferredVoice(group, lastVoice);
        if (voice >= 6 || used.contains(voice)) {
          voice = 0;
          while (used.contains(voice)) {
            voice++;
          }
        }
        used.add(voice);
        if (!rest) {
          for (final event in group) {
            lastVoice[event.string!] = voice;
          }
        }
        signs.add((
          position: position,
          glyph: RhythmGlyph(group.first.rhythm),
          notes: group,
          voice: voice,
          rest: rest,
          strings: !rest && (groups.length > 1 || voice > 0)
              ? _strings(group)
              : null,
        ));
      }
      techniques[position] = [
        for (final MapEntry(key: label, value: marked) in marks.entries)
          (
            text: label,
            strings: marked.length < events.length ? _strings(marked) : null,
          ),
      ];
    }
    return MeasureNotation(signs, techniques, connectionsAt(index));
  }

  static int _preferredVoice(List<TabEvent> notes, Map<int, int> lastVoice) =>
      notes.fold(6, (voice, note) {
        if (note.string == null) return 0;
        final preferred = lastVoice[note.string] ?? 6;
        return preferred < voice ? preferred : voice;
      });

  static Iterable<String> _marks(TabEvent event) sync* {
    if (event.string == null) return;
    if (event.muted) yield 'p.m.';
    final marks = event.marks;
    if (marks.bend case final bend?) {
      final interval = switch (bend) {
        .5 => '¼',
        1 => '½',
        1.5 => '¾',
        double value when value % 2 == 0 => (value ~/ 2).toString(),
        _ => (bend / 2).toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), ''),
      };
      yield '↑$interval${marks.release ? '↓' : ''}';
    }
    if (marks.vibrato) yield '∿∿';
    if (marks.harmonic) yield '◇';
    if (marks.tapping) yield 'T';
  }
}

final class MeasureNotation {
  MeasureNotation(this.signs, this.techniques, this.connections);
  final List<RhythmSign> signs;
  final Map<Beat, List<TechniqueLabel>> techniques;
  final List<NoteConnection> connections;

  int get voices =>
      signs.fold(1, (max, sign) => sign.voice >= max ? sign.voice + 1 : max);
  int get techniqueRows => techniques.values.fold(
    0,
    (max, rows) => rows.length > max ? rows.length : max,
  );
}

List<String> _countSyllables(int steps) => switch (steps) {
  2 => ['+'],
  3 => ['tri', 'ol'],
  4 => ['e', '+', 'a'],
  _ => const [],
};

/// A label for an exact subdivision. Free subdivisions show the main beat.
String? countAt(Song song, Measure measure, Beat position) {
  final beat = song.beatIndex(position);
  if (beat >= song.beats) return null;
  if (song.steps(measure, beat) == 0) return null;
  if (song.beats == 6 && song.unit == 8) {
    if (position != Beat(beat, 8)) return null;
    return switch (beat % 3) {
      0 => '${beat ~/ 3 + 1}',
      1 => 'tri',
      _ => 'ol',
    };
  }
  if (position == Beat(beat, song.unit)) return '${beat + 1}';
  final steps = song.steps(measure, beat);
  final labels = _countSyllables(steps);
  if (labels.isEmpty) return null;
  final scaled = position.n * song.unit * steps;
  if (scaled % position.d != 0) return null;
  final index = scaled ~/ position.d - beat * steps - 1;
  return index >= 0 && index < labels.length ? labels[index] : null;
}

/// The count labels at the printable grid positions of this measure.
Map<Beat, String> measureCounts(Song song, Measure measure) {
  final result = <Beat, String>{};
  for (var beat = 0; beat < song.beats; beat++) {
    final divisions = song.steps(measure, beat);
    final steps = divisions >= 2 && divisions <= 4 ? divisions : 1;
    for (var step = 0; step < steps; step++) {
      final position = Beat(beat * steps + step, song.unit * steps);
      final label = countAt(song, measure, position);
      if (label != null) result[position] = label;
    }
  }
  return result;
}
