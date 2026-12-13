import 'dart:math' as math;

import 'notation.dart';
import 'song.dart';

/// Drawing operations expressed in a top-down engraving coordinate system.
abstract interface class NotationInk {
  void line(double x1, double y1, double x2, double y2, double width);
  void curve(
    double x1,
    double y1,
    double cx1,
    double cy1,
    double cx2,
    double cy2,
    double x2,
    double y2,
    double width,
  );
  void oval(
    double x,
    double y,
    double radiusX,
    double radiusY, {
    required bool filled,
  });
  void label(
    String value,
    double x,
    double y,
    double size, {
    bool music = false,
  });
}

/// Geometry shared by the scrolling editor and the vector PDF.
void drawRhythm(
  NotationInk ink,
  List<RhythmSign> signs,
  int beatUnit,
  double Function(Beat) xAt,
  double top, {
  double scale = 1,
  double? clipLeft,
  double? clipRight,
}) {
  final voices = <int, List<RhythmSign>>{};
  for (final sign in signs) {
    (voices[sign.voice] ??= []).add(sign);
  }
  for (final MapEntry(key: voice, value: entries) in voices.entries) {
    final y = top + (18 + voice * 43) * scale;
    final stemEnd = y + 13 * scale;
    final groups = <List<RhythmSign>>[];
    for (final sign in entries) {
      if (groups.isEmpty || !_beamTogether(groups.last.last, sign, beatUnit)) {
        groups.add([sign]);
      } else {
        groups.last.add(sign);
      }
    }
    for (final group in groups) {
      final x1 = xAt(group.first.position);
      final x2 = xAt(group.last.position);
      if (clipLeft != null && x2 < clipLeft - 24 * scale ||
          clipRight != null && x1 > clipRight + 24 * scale) {
        continue;
      }
      for (final (index, sign) in group.indexed) {
        final x = xAt(sign.position);
        final glyph = sign.glyph;
        if (sign.rest) {
          ink.label(
            glyph.restSymbol,
            x,
            y + 1 * scale,
            22 * scale,
            music: true,
          );
        } else {
          ink.oval(
            x,
            y,
            (glyph.denominator == 1 ? 5.3 : 4.4) * scale,
            2.8 * scale,
            filled: !glyph.hollow,
          );
          if (glyph.stem) {
            ink.line(x - 4 * scale, y, x - 4 * scale, stemEnd, scale);
          }
        }
        if (glyph.dotted) {
          ink.oval(x + 8 * scale, y, scale, scale, filled: true);
        }
        if (!sign.rest) {
          _drawFlagsOrBeams(ink, group, index, xAt, stemEnd, scale);
        }
        if (sign.strings case final names?) {
          ink.label(names, x, stemEnd + 7 * scale, 7 * scale);
        }
      }
    }
    _drawTuplets(ink, entries, xAt, y - 11 * scale, scale, beatUnit);
  }
}

bool _beamTogether(RhythmSign a, RhythmSign b, int unit) {
  final first = (a.position.n * unit) ~/ a.position.d;
  final next = (b.position.n * unit) ~/ b.position.d;
  return !a.rest &&
      !b.rest &&
      a.glyph.flags > 0 &&
      b.glyph.flags > 0 &&
      first == next &&
      a.glyph.tuplet == b.glyph.tuplet &&
      a.position + a.notes.first.rhythm.duration == b.position;
}

void _drawFlagsOrBeams(
  NotationInk ink,
  List<RhythmSign> group,
  int index,
  double Function(Beat) xAt,
  double end,
  double scale,
) {
  final sign = group[index];
  final x = xAt(sign.position) - 4 * scale;
  final flags = sign.glyph.flags;
  final next = index + 1 == group.length ? null : group[index + 1];
  final previous = index == 0 ? null : group[index - 1];
  for (var flag = 0; flag < flags; flag++) {
    final y = end - flag * 2.6 * scale;
    if (group.length == 1) {
      ink.curve(
        x,
        y,
        x + 3 * scale,
        y - scale,
        x + 7 * scale,
        y - 4 * scale,
        x + 6 * scale,
        y - 8 * scale,
        1.35 * scale,
      );
    } else if (next != null && next.glyph.flags > flag) {
      ink.line(x, y, xAt(next.position) - 4 * scale, y, 1.9 * scale);
    } else if (previous == null || previous.glyph.flags <= flag) {
      final direction = next != null ? 1 : -1;
      ink.line(x, y, x + direction * 7 * scale, y, 1.9 * scale);
    }
  }
}

void _drawTuplets(
  NotationInk ink,
  List<RhythmSign> entries,
  double Function(Beat) xAt,
  double y,
  double scale,
  int unit,
) {
  var index = 0;
  while (index < entries.length) {
    final first = entries[index++];
    final number = first.glyph.tuplet;
    if (number == null) continue;
    final beat = (first.position.n * unit) ~/ first.position.d;
    var last = first;
    while (index < entries.length &&
        entries[index].glyph.tuplet == number &&
        entries[index].position.n * unit ~/ entries[index].position.d == beat &&
        last.position + last.notes.first.rhythm.duration ==
            entries[index].position) {
      last = entries[index++];
    }
    final left = xAt(first.position) - 6 * scale;
    final right = xAt(last.position) + 6 * scale;
    final center = (left + right) / 2;
    ink.line(left, y, left, y + 3 * scale, .7 * scale);
    ink.line(right, y, right, y + 3 * scale, .7 * scale);
    if (right - left >= 24 * scale) {
      ink.line(left, y, center - 6 * scale, y, .7 * scale);
      ink.line(center + 6 * scale, y, right, y, .7 * scale);
    }
    ink.label('$number', center, y, 8 * scale);
  }
}

/// Draws a complete connection or the visible end of one at a system break.
void drawConnections(
  NotationInk ink,
  Iterable<NoteConnection> links,
  int measure,
  Beat first,
  Beat? afterLast,
  double Function(Beat) xAt,
  double Function(int) stringY,
  double left,
  double right, {
  double scale = 1,
}) {
  for (final link in links) {
    final from = link.from;
    final to = link.to;
    final fromVisible =
        from.measure == measure &&
        !(from.event.start < first) &&
        (afterLast == null || from.event.start < afterLast);
    final toVisible =
        to.measure == measure &&
        !(to.event.start < first) &&
        (afterLast == null || to.event.start < afterLast);
    if (!fromVisible && !toVisible) continue;
    final start = fromVisible
        ? xAt(from.event.start) + 10 * scale
        : left + 1 * scale;
    final end = toVisible
        ? xAt(to.event.start) - 10 * scale
        : right - 1 * scale;
    if (end <= start) continue;
    final y = stringY(from.event.string!);
    if (link.kind == ConnectionKind.slide) {
      final slope = from.event.fret < to.event.fret ? -1 : 1;
      ink.line(start, y - slope * 4 * scale, end, y + slope * 4 * scale, scale);
      if (toVisible) {
        ink.line(
          end - 4 * scale,
          y + slope * scale,
          end,
          y + slope * 4 * scale,
          scale,
        );
      }
      continue;
    }
    final tie = link.kind == ConnectionKind.tie;
    final shift = (tie ? 7 : -7) * scale;
    final span = end - start;
    final depth = math.min((tie ? 7 : 5) * scale, span * .28) * (tie ? 1 : -1);
    final distance = math.min(span / 3, 25 * scale);
    // Keep an open end at a break so the continuation reads as half of a bow.
    ink.curve(
      start,
      y + shift + (fromVisible ? 0 : depth),
      start + distance,
      y + shift + depth,
      end - distance,
      y + shift + depth,
      end,
      y + shift + (toVisible ? 0 : depth),
      1.2 * scale,
    );
    if (!tie && toVisible) {
      ink.label(
        link.kind == ConnectionKind.hammer ? 'H' : 'P',
        (start + end) / 2,
        y + shift + depth * .75 - 3.1 * scale,
        7.5 * scale,
      );
    }
  }
}
