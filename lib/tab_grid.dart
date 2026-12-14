import 'package:flutter/material.dart';

import 'notation.dart';
import 'notation_ink.dart';
import 'playback.dart';
import 'song.dart';

const _cellWidth = 66.0;
const _stringHeight = 35.0;
const _headerHeight = 16.0;
const _staffBottom = _headerHeight + 6 * _stringHeight;
const _countHeight = 22.0;
const _labelHeight = 16.0;

/// A horizontally virtualized measure with engraved rhythm and guitar markings.
class TabGrid extends StatefulWidget {
  const TabGrid({
    super.key,
    required this.song,
    required this.index,
    required this.string,
    required this.start,
    required this.onSelect,
    required this.playback,
    this.showCounts = false,
  });

  final Song song;
  final int index;
  final int string;
  final Beat start;
  final void Function(Beat, int) onSelect;
  final TabPlayback playback;
  final bool showCounts;

  @override
  State<TabGrid> createState() => _TabGridState();
}

class _TabGridState extends State<TabGrid> {
  final _scroll = ScrollController();
  late _TimeGrid _time;
  late MeasureNotation _notation;
  late Map<(Beat, int?), TabEvent> _events;
  double _cursor = 0;

  Measure get _measure => widget.song.measures[widget.index];
  double get _rhythmHeight => _notation.voices * 43.0;

  @override
  void initState() {
    super.initState();
    _configureGrid();
    widget.playback.addListener(_follow);
  }

  @override
  void didUpdateWidget(covariant TabGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.song, oldWidget.song)) _configureGrid();
  }

  void _configureGrid() {
    _time = _TimeGrid(widget.song, _measure);
    _notation = ScoreNotation(widget.song).measure(widget.index);
    _events = {
      for (final event in _measure.events) (event.start, event.string): event,
    };
    _cursor = _cursorOffset();
  }

  double _cursorOffset() {
    final length = widget.song.measureLength.value;
    final local = (widget.playback.position - widget.index * length).clamp(
      0.0,
      length,
    );
    return _time.offset(local) * _cellWidth + _cellWidth / 2;
  }

  void _follow() {
    final cursor = _cursorOffset();
    setState(() => _cursor = cursor);
    if (!widget.playback.playing || !_scroll.hasClients) return;
    final viewport = _scroll.position.viewportDimension;
    if (cursor < _scroll.offset + 10 ||
        cursor > _scroll.offset + viewport - 28) {
      _scroll.jumpTo(
        (cursor - viewport * .2).clamp(0.0, _scroll.position.maxScrollExtent),
      );
    }
  }

  @override
  void dispose() {
    widget.playback.removeListener(_follow);
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      clipBehavior: Clip.antiAlias,
      height:
          _staffBottom +
          _rhythmHeight +
          _notation.techniqueRows * _labelHeight +
          (widget.showCounts ? _countHeight : 0) +
          12,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            decoration: BoxDecoration(
              border: Border(right: BorderSide(color: colors.outlineVariant)),
            ),
            child: Column(
              children: [
                const SizedBox(height: _headerHeight),
                for (var string = 5; string >= 0; string--)
                  SizedBox(
                    height: _stringHeight,
                    child: Center(
                      child: Text(
                        pitchName(widget.song.tuning[string]),
                        style: TextStyle(
                          color: widget.string == string
                              ? colors.primary
                              : colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AnimatedBuilder(
                animation: _scroll,
                builder: (context, list) {
                  final offset = _scroll.hasClients ? _scroll.offset : 0.0;
                  final cursor = _cursor - offset;
                  final showCursor =
                      (widget.playback.playing ||
                          widget.playback.position > 0) &&
                      cursor >= 0;
                  return Stack(
                    clipBehavior: Clip.hardEdge,
                    children: [
                      list!,
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _ScorePainter(
                              notation: _notation,
                              time: _time,
                              index: widget.index,
                              offset: offset,
                              color: colors.onSurface,
                            ),
                          ),
                        ),
                      ),
                      if (showCursor)
                        Positioned(
                          left: cursor,
                          top: 0,
                          bottom: 0,
                          child: IgnorePointer(
                            child: Container(width: 2, color: colors.primary),
                          ),
                        ),
                    ],
                  );
                },
                child: Scrollbar(
                  controller: _scroll,
                  thumbVisibility: true,
                  child: ListView.builder(
                    controller: _scroll,
                    scrollDirection: Axis.horizontal,
                    itemExtent: _cellWidth,
                    itemCount: _time.length,
                    itemBuilder: (context, index) =>
                        _column(context, _time.at(index)),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _column(BuildContext context, Beat start) {
    final colors = Theme.of(context).colorScheme;
    final beat = widget.song.beatIndex(start);
    final downbeat = start == Beat(beat, widget.song.unit);
    final marks = _notation.techniques[start] ?? const <TechniqueLabel>[];
    final count = widget.showCounts
        ? countAt(widget.song, _measure, start)
        : null;
    final rest = _events[(start, null)];
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(
            color: downbeat
                ? colors.outline
                : colors.outlineVariant.withValues(alpha: .36),
          ),
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: _headerHeight),
          for (var string = 5; string >= 0; string--)
            _StringCell(
              note: _events[(start, string)],
              selected: widget.start == start && widget.string == string,
              onTap: () => widget.onSelect(start, string),
              label:
                  '${pitchName(widget.song.tuning[string])}, Schlag ${beat + 1}, Position ${start.n}/${start.d}',
            ),
          Semantics(
            label: rest == null ? null : 'Pause',
            child: SizedBox(height: _rhythmHeight),
          ),
          for (final mark in marks)
            SizedBox(
              height: _labelHeight,
              width: _cellWidth - 4,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: mark.text),
                        if (mark.strings != null)
                          TextSpan(text: ' · ${mark.strings}'),
                      ],
                    ),
                    style: TextStyle(
                      fontSize: mark.text == 'p.m.' ? 9 : 11,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          SizedBox(
            height: (_notation.techniqueRows - marks.length) * _labelHeight,
          ),
          if (widget.showCounts)
            SizedBox(
              height: _countHeight,
              child: Center(
                child: Text(
                  count ?? '',
                  style: TextStyle(
                    fontSize: 11,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StringCell extends StatelessWidget {
  const _StringCell({
    required this.note,
    required this.selected,
    required this.onTap,
    required this.label,
  });
  final TabEvent? note;
  final bool selected;
  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final event = note;
    final background = selected ? colors.primaryContainer : colors.surface;
    final foreground = selected ? colors.onPrimaryContainer : colors.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: _stringHeight,
          width: double.infinity,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: _stringHeight / 2,
                child: Container(height: 1, color: colors.outline),
              ),
              if (event != null || selected)
                Container(
                  constraints: const BoxConstraints(
                    minWidth: 24,
                    minHeight: 20,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(4),
                    border: selected ? Border.all(color: colors.primary) : null,
                  ),
                  child: Text(
                    event?.fretLabel ?? '·',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: foreground,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScorePainter extends CustomPainter {
  const _ScorePainter({
    required this.notation,
    required this.time,
    required this.index,
    required this.offset,
    required this.color,
  });
  final MeasureNotation notation;
  final _TimeGrid time;
  final int index;
  final double offset;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = _FlutterInk(canvas, color);
    double xAt(Beat position) =>
        time.columnOf(position) * _cellWidth + _cellWidth / 2 - offset;
    drawRhythm(
      ink,
      notation.signs,
      time.song.unit,
      xAt,
      _staffBottom,
      clipLeft: 0,
      clipRight: size.width,
    );
    drawConnections(
      ink,
      notation.connections,
      (note) => note.measure == index ? xAt(note.event.start) : null,
      (string) => _headerHeight + (5.5 - string) * _stringHeight,
      -offset,
      time.length * _cellWidth - offset,
    );
  }

  @override
  bool shouldRepaint(covariant _ScorePainter oldDelegate) =>
      oldDelegate.notation != notation ||
      oldDelegate.offset != offset ||
      oldDelegate.color != color;
}

class _FlutterInk implements NotationInk {
  _FlutterInk(this.canvas, this.color);
  final Canvas canvas;
  final Color color;
  Paint _stroke(double width) => Paint()
    ..color = color
    ..strokeWidth = width
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  @override
  void line(double x1, double y1, double x2, double y2, double width) =>
      canvas.drawLine(Offset(x1, y1), Offset(x2, y2), _stroke(width));

  @override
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
  ) => canvas.drawPath(
    Path()
      ..moveTo(x1, y1)
      ..cubicTo(cx1, cy1, cx2, cy2, x2, y2),
    _stroke(width),
  );

  @override
  void oval(
    double x,
    double y,
    double radiusX,
    double radiusY, {
    required bool filled,
  }) => canvas.drawOval(
    Rect.fromCenter(
      center: Offset(x, y),
      width: 2 * radiusX,
      height: 2 * radiusY,
    ),
    filled ? (Paint()..color = color) : _stroke(1),
  );

  @override
  void label(
    String value,
    double x,
    double y,
    double size, {
    bool music = false,
  }) {
    final text = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontFamily: music ? 'NotoMusic' : null,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(canvas, Offset(x - text.width / 2, y - text.height / 2));
    text.dispose();
  }
}

typedef _BeatGrid = ({
  int first,
  int steps,
  Map<int, Beat> extras,
  List<int> extraSlots,
});

/// Merges each beat's lazy subdivision grid with notes from older grids.
class _TimeGrid {
  _TimeGrid(this.song, Measure measure) {
    var first = 0;
    for (var beat = 0; beat < song.beats; beat++) {
      final steps = measure.division(beat);
      final extras = <int, Beat>{};
      for (final position
          in measure.events.map((event) => event.start).toSet().toList()
            ..sort()) {
        if (song.beatIndex(position) != beat) continue;
        final scaled = position.n * song.unit * steps;
        if (scaled % position.d == 0) continue;
        final slot = scaled ~/ position.d - beat * steps + 1 + extras.length;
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
