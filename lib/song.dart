import 'dart:math';

/// An exact position or duration measured in whole notes.
final class Beat implements Comparable<Beat> {
  const Beat._(this.n, this.d);

  factory Beat(int numerator, int denominator) {
    if (numerator < 0 || denominator <= 0) {
      throw const FormatException('Ungültiger Notenwert.');
    }
    final divisor = numerator.gcd(denominator);
    return Beat._(numerator ~/ divisor, denominator ~/ divisor);
  }

  static const zero = Beat._(0, 1);
  final int n;
  final int d;

  double get value => n / d;
  Beat operator +(Beat other) => Beat(n * other.d + other.n * d, d * other.d);
  @override
  int compareTo(Beat other) => (n * other.d).compareTo(other.n * d);
  bool operator <(Beat other) => compareTo(other) < 0;

  @override
  bool operator ==(Object other) =>
      other is Beat && n == other.n && d == other.d;
  @override
  int get hashCode => Object.hash(n, d);
}

/// A written duration, including the notation needed to reproduce it.
final class Rhythm {
  const Rhythm.standard(this.denominator, {this.dotted = false})
    : subdivision = null;
  const Rhythm.step(int beatUnit, this.subdivision)
    : denominator = beatUnit,
      dotted = false;

  final int denominator;
  final bool dotted;
  final int? subdivision;

  Beat get duration => subdivision != null
      ? Beat(1, denominator * subdivision!)
      : dotted
      ? Beat(3, 2 * denominator)
      : Beat(1, denominator);

  String get label => switch (subdivision) {
    3 => '1/${denominator * 2} T3',
    final int steps => '1/$denominator ÷ $steps',
    null => '1/$denominator${dotted ? '.' : ''}',
  };
}

enum Legato {
  hammer('H'),
  pull('P');

  const Legato(this.label);
  final String label;
}

/// Independent marks attached to one attack.
typedef NoteMarks = ({
  double? bend,
  bool release,
  bool vibrato,
  bool dead,
  bool harmonic,
  bool tapping,
});

const emptyMarks = (
  bend: null,
  release: false,
  vibrato: false,
  dead: false,
  harmonic: false,
  tapping: false,
);

/// Incoming connections to stable note IDs in the same score.
typedef NoteLinks = ({
  String? tie,
  String? slide,
  String? legatoSource,
  Legato? legato,
});

const emptyLinks = (tie: null, slide: null, legatoSource: null, legato: null);
final _idRandom = Random.secure();

/// An attack or explicit rest. String indices run from low to high.
typedef TabEvent = ({
  String id,
  int? string,
  int fret,
  Beat start,
  Rhythm rhythm,
  bool muted,
  NoteMarks marks,
  NoteLinks links,
});

TabEvent tabEvent(
  Beat start,
  Rhythm rhythm, {
  String? id,
  int? string,
  int fret = 0,
  bool muted = false,
  Legato? legato,
  NoteMarks marks = emptyMarks,
  NoteLinks links = emptyLinks,
}) => (
  id:
      id ??
      List.generate(
        4,
        (_) => _idRandom.nextInt(1 << 30).toRadixString(36),
      ).join('-'),
  string: string,
  fret: fret,
  start: start,
  rhythm: rhythm,
  muted: muted,
  marks: marks,
  links: legato == null
      ? links
      : (
          tie: links.tie,
          slide: links.slide,
          legatoSource: links.legatoSource,
          legato: legato,
        ),
);

extension TabEventEdit on TabEvent {
  Legato? get legato => links.legato;
  String get fretLabel => marks.dead ? 'x' : '$fret';

  TabEvent edit({
    String? id,
    int? fret,
    Rhythm? rhythm,
    bool? muted,
    NoteMarks? marks,
    NoteLinks? links,
  }) => tabEvent(
    start,
    rhythm ?? this.rhythm,
    id: id ?? this.id,
    string: string,
    fret: fret ?? this.fret,
    muted: muted ?? this.muted,
    marks: marks ?? this.marks,
    links: links ?? this.links,
  );
}

const gridValues = [1, 2, 4, 8, 16, 32, 64];

/// The saved data and editing grid for one measure.
final class Measure {
  Measure({
    this.grid,
    Iterable<TabEvent> events = const [],
    Map<int, int> divisions = const {},
  }) : events = List.unmodifiable(
         [...events]..sort((a, b) {
           final time = a.start.compareTo(b.start);
           return time != 0 ? time : (b.string ?? -1).compareTo(a.string ?? -1);
         }),
       ),
       divisions = Map.unmodifiable(divisions);

  final int? grid;
  final List<TabEvent> events;
  final Map<int, int> divisions;

  TabEvent? at(Beat start, int? string) => events
      .where((event) => event.start == start && event.string == string)
      .firstOrNull;
}

/// A six-string score and its original tempo.
final class Song {
  Song({
    required this.id,
    required this.title,
    this.bpm = 120,
    this.beats = 4,
    this.unit = 4,
    this.grid = 8,
    Iterable<int> tuning = standardTuning,
    Iterable<Measure>? measures,
  }) : tuning = List.unmodifiable(tuning),
       measures = List.unmodifiable(
         _normalizeLinks(
           measures ?? [Measure()],
           Beat(beats > 0 ? beats : 0, unit > 0 ? unit : 1),
         ),
       ) {
    if (!gridValues.contains(grid) ||
        title.trim().isEmpty ||
        !bpm.isFinite ||
        bpm <= 0 ||
        beats <= 0 ||
        ![1, 2, 4, 8, 16, 32].contains(unit) ||
        this.measures.isEmpty ||
        this.tuning.length != 6 ||
        this.tuning.any((note) => note < 0 || note > 127)) {
      throw const FormatException('Ungültige Songdaten.');
    }
    final ids = <String>{};
    for (final measure in this.measures) {
      _validate(measure);
      if (measure.events.any((event) => !ids.add(event.id))) {
        throw const FormatException('Doppelte Notenkennung.');
      }
    }
  }

  static const standardTuning = [40, 45, 50, 55, 59, 64];
  final String id;
  final String title;
  final double bpm;
  final int beats;
  final int unit;
  final int grid;
  final List<int> tuning;
  final List<Measure> measures;

  Beat get measureLength => Beat(beats, unit);
  double get length => beats * measures.length / unit;
  int beatIndex(Beat start) => (start.n * unit) ~/ start.d;

  /// A coarse grid can skip whole beats, e.g. beats 2 and 4 for halves.
  int steps(Measure measure, int beat) {
    final explicit = measure.divisions[beat];
    if (explicit != null) return explicit;
    final denominator = measure.grid ?? grid;
    if (denominator >= unit) return denominator ~/ unit;
    return beat * denominator % unit == 0 ? 1 : 0;
  }

  Song copy({
    String? title,
    double? bpm,
    int? beats,
    int? unit,
    int? grid,
    Iterable<int>? tuning,
    Iterable<Measure>? measures,
  }) => Song(
    id: id,
    title: title ?? this.title,
    bpm: bpm ?? this.bpm,
    beats: beats ?? this.beats,
    unit: unit ?? this.unit,
    grid: grid ?? this.grid,
    tuning: tuning ?? this.tuning,
    measures: measures ?? this.measures,
  );

  void _validate(Measure measure) {
    if (measure.grid != null && !gridValues.contains(measure.grid)) {
      throw const FormatException("Ungültiges Taktraster.");
    }
    if (measure.divisions.entries.any((e) => e.key < 0 || e.value < 1)) {
      throw const FormatException('Ungültige Schlagteilung.');
    }
    final endings = <int?, Beat>{};
    for (final event in measure.events) {
      final string = event.string;
      final marks = event.marks;
      final bend = marks.bend;
      if (bend != null && (!bend.isFinite || bend <= 0) ||
          marks.release && bend == null ||
          string == null &&
              (marks != emptyMarks || event.links != emptyLinks)) {
        throw const FormatException('Ungültige Spieltechnik.');
      }
      final duration = event.rhythm.duration;
      final end = event.start + duration;
      if (duration == Beat.zero || measureLength < end) {
        throw const FormatException(
          'Die Note oder Pause reicht über den Takt hinaus.',
        );
      }
      if (string != null &&
          (string < 0 ||
              string >= 6 ||
              event.fret < 0 ||
              event.fret > 127 - tuning[string])) {
        throw const FormatException(
          'Der Bund liegt außerhalb des spielbaren Bereichs.',
        );
      }
      if (endings.entries.any(
        (e) =>
            (string == null || e.key == null || e.key == string) &&
            event.start < e.value,
      )) {
        throw const FormatException('Die Einträge überlappen sich.');
      }
      endings[string] = end;
    }
  }

  Song _replace(int index, Measure measure) =>
      copy(measures: [...measures]..[index] = measure);

  Song put(int index, TabEvent event) {
    final measure = measures[index];
    final old = measure.at(event.start, event.string);
    return _replace(
      index,
      Measure(
        grid: measure.grid,
        divisions: measure.divisions,
        events: [
          ...measure.events.where((entry) => entry.id != old?.id),
          event.edit(id: old?.id),
        ],
      ),
    );
  }

  Song erase(int index, Beat start, int? string) {
    final measure = measures[index];
    return _replace(
      index,
      Measure(
        grid: measure.grid,
        divisions: measure.divisions,
        events: measure.events.where(
          (event) => event.start != start || event.string != string,
        ),
      ),
    );
  }

  Song setMeasureGrid(int index, int? grid) {
    final measure = measures[index];
    return _replace(
      index,
      Measure(grid: grid, events: measure.events, divisions: measure.divisions),
    );
  }

  Song divide(int index, int beat, int? steps) {
    final measure = measures[index];
    return _replace(
      index,
      Measure(
        events: measure.events,
        grid: measure.grid,
        divisions: {
          for (final e in measure.divisions.entries)
            if (e.key != beat) e.key: e.value,
          beat: ?steps,
        },
      ),
    );
  }

  Song addMeasure(int after) =>
      copy(measures: [...measures]..insert(after + 1, Measure()));

  Song removeMeasure(int index) {
    final updated = [...measures]..removeAt(index);
    return copy(measures: updated.isEmpty ? [Measure()] : updated);
  }

  /// Finds the preceding tone of the same string, stopping at an explicit rest.
  (int, TabEvent)? previousNote(int index, TabEvent target) {
    for (var measure = index; measure >= 0; measure--) {
      for (final event in measures[measure].events.reversed) {
        if ((measure < index || event.start < target.start) &&
            (event.string == target.string || event.string == null)) {
          return event.string == null ? null : (measure, event);
        }
      }
    }
    return null;
  }

  Song toggleTie(int index, TabEvent event) {
    final previous = previousNote(index, event);
    if (event.links.tie == null &&
        !_tieIsValid(previous, (index, event), measureLength)) {
      throw const FormatException(
        'Wähle die direkt anschließende Note auf derselben Saite mit gleichem Bund.',
      );
    }
    return put(
      index,
      event.edit(
        links: (
          tie: event.links.tie == null ? previous?.$2.id : null,
          slide: event.links.slide,
          legatoSource: event.links.legatoSource,
          legato: event.legato,
        ),
      ),
    );
  }

  Song toggleSlide(int index, TabEvent event) {
    final previous = previousNote(index, event)?.$2;
    if (event.links.slide == null && !_slideIsValid(previous, event)) {
      throw const FormatException(
        'Wähle den Zielton eines Slides auf derselben Saite.',
      );
    }
    return put(
      index,
      event.edit(
        links: (
          tie: event.links.tie,
          slide: event.links.slide == null ? previous?.id : null,
          legatoSource: event.links.legatoSource,
          legato: event.legato,
        ),
      ),
    );
  }

  Song toggleLegato(int index, TabEvent event, Legato technique) {
    final previous = previousNote(index, event)?.$2;
    final enabled = event.legato != technique;
    if (enabled && !_legatoIsValid(previous, event, technique)) {
      throw const FormatException(
        'Wähle den Zielton einer passenden Bundfolge.',
      );
    }
    return put(
      index,
      event.edit(
        links: (
          tie: event.links.tie,
          slide: event.links.slide,
          legatoSource: enabled ? previous?.id : null,
          legato: enabled ? technique : null,
        ),
      ),
    );
  }

  static bool _pitchedPair(TabEvent? source, TabEvent target) =>
      source != null &&
      target.string != null &&
      source.string == target.string &&
      !source.marks.dead &&
      !target.marks.dead;

  static bool _slideIsValid(TabEvent? source, TabEvent target) =>
      _pitchedPair(source, target) && source!.fret != target.fret;

  static bool _legatoIsValid(
    TabEvent? source,
    TabEvent target,
    Legato technique,
  ) =>
      _pitchedPair(source, target) &&
      switch (technique) {
        Legato.hammer => source!.fret < target.fret,
        Legato.pull => source!.fret > target.fret,
      };

  static bool _tieIsValid(
    (int, TabEvent)? preceding,
    (int, TabEvent) current,
    Beat length,
  ) {
    if (preceding == null) return false;
    final (fromIndex, source) = preceding;
    final (toIndex, target) = current;
    final end = source.start + source.rhythm.duration;
    return _pitchedPair(source, target) &&
        source.fret == target.fret &&
        (fromIndex == toIndex && end == target.start ||
            fromIndex + 1 == toIndex &&
                end == length &&
                target.start == Beat.zero);
  }

  static List<Measure> _normalizeLinks(
    Iterable<Measure> measures,
    Beat length,
  ) {
    final previous = <int, (int, TabEvent)>{};
    return [
      for (final (index, measure) in measures.indexed)
        Measure(
          grid: measure.grid,
          divisions: measure.divisions,
          events: [
            for (final event in measure.events)
              _resolveLinks(index, event, previous, length),
          ],
        ),
    ];
  }

  static TabEvent _resolveLinks(
    int index,
    TabEvent event,
    Map<int, (int, TabEvent)> previous,
    Beat length,
  ) {
    final string = event.string;
    if (string == null) {
      previous.clear();
      return event;
    }
    final preceding = previous[string];
    final source = preceding?.$2;
    final old = event.links;
    final legato = old.legato;
    final keepLegato =
        legato != null &&
        (old.legatoSource == null || old.legatoSource == source?.id) &&
        _legatoIsValid(source, event, legato);
    final fixed = event.edit(
      links: (
        tie:
            old.tie == source?.id &&
                _tieIsValid(preceding, (index, event), length)
            ? old.tie
            : null,
        slide: old.slide == source?.id && _slideIsValid(source, event)
            ? old.slide
            : null,
        legatoSource: keepLegato ? source?.id : null,
        legato: keepLegato ? legato : null,
      ),
    );
    previous[string] = (index, fixed);
    return fixed;
  }
}

String pitchName(int note) {
  const names = [
    'C',
    'C#',
    'D',
    'D#',
    'E',
    'F',
    'F#',
    'G',
    'G#',
    'A',
    'A#',
    'B',
  ];
  return '${names[note % 12]}${note ~/ 12 - 1}';
}

typedef _BeatGrid = ({
  int first,
  int steps,
  Map<int, Beat> extras,
  List<int> extraSlots,
});

/// Merges each beat's lazy subdivision grid with notes from older grids.
class TimeGrid {
  TimeGrid(this.song, Measure measure) {
    var first = 0;
    for (var beat = 0; beat < song.beats; beat++) {
      final steps = song.steps(measure, beat);
      final extras = <int, Beat>{};
      for (final position
          in measure.events.map((event) => event.start).toSet().toList()
            ..sort()) {
        if (song.beatIndex(position) != beat) continue;
        final scaled = position.n * song.unit * steps;
        if (steps > 0 && scaled % position.d == 0) continue;
        final slot = steps == 0
            ? extras.length
            : scaled ~/ position.d - beat * steps + 1 + extras.length;
        extras[slot] = position;
      }
      _grids.add((
        first: first,
        steps: steps,
        extras: extras,
        extraSlots: extras.keys.toList(),
      ));
      first += steps + extras.length;
    }
    length = first;
  }

  final Song song;
  final _grids = <_BeatGrid>[];
  late final int length;

  Beat at(int index) {
    final beat = _grids.lastIndexWhere((grid) => grid.first <= index);
    final grid = _grids[beat];
    final slot = index - grid.first;
    final step = slot - grid.extraSlots.where((extra) => extra < slot).length;
    return grid.extras[slot] ??
        Beat(beat * grid.steps + step, song.unit * grid.steps);
  }

  int columnOf(Beat position) {
    var low = 0;
    var high = length;
    while (low < high) {
      final mid = (low + high) ~/ 2;
      if (at(mid) < position) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low;
  }

  double offset(double position) {
    var low = 0;
    var high = length;
    while (low + 1 < high) {
      final middle = (low + high) ~/ 2;
      if (at(middle).value <= position) {
        low = middle;
      } else {
        high = middle;
      }
    }
    final start = at(low).value;
    final end = high == length ? song.measureLength.value : at(high).value;
    return low + ((position - start) / (end - start)).clamp(0.0, 1.0);
  }
}
