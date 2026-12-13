import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'notation.dart';
import 'notation_ink.dart';
import 'song.dart';

const _margin = 12 * PdfPageFormat.mm;
const _labelWidth = 34.0;
const _headerHeight = 17.0;
const _stringHeight = 15.0;
const _staffBottom = _headerHeight + 6 * _stringHeight;
const _rhythmScale = .8;
const _techniqueHeight = 12.0;
const _fretSize = 11.0;
final _pageWidth = PdfPageFormat.a4.width - 2 * _margin;
final _lineWidth = _pageWidth - _labelWidth;

typedef _Slot = ({Beat position, double width});
typedef _MeasurePart = ({
  int index,
  List<_Slot> slots,
  double width,
  Beat? afterLast,
  MeasureNotation notation,
  Map<Beat, String> counts,
});

/// Typesets the current score in a vector A4 document.
Future<Uint8List> buildTabPdf(
  Song song, {
  ByteData? fontData,
  ByteData? musicFontData,
  bool showCounts = false,
}) async {
  final font = pw.Font.ttf(
    fontData ?? await rootBundle.load('assets/fonts/DejaVuSans.ttf'),
  );
  final music = pw.Font.ttf(
    musicFontData ??
        await rootBundle.load('assets/fonts/NotoMusic-Regular.ttf'),
  );
  final notation = ScoreNotation(song);
  final lines = _lines(song, notation, showCounts).toList();
  final document = pw.Document(title: song.title);
  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(_margin),
      maxPages: lines.length + 2,
      theme: pw.ThemeData.withFont(base: font),
      header: (context) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 12),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              song.title,
              maxLines: 2,
              style: const pw.TextStyle(fontSize: 20),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              '${song.beats}/${song.unit}    |    ${song.bpm.toStringAsFixed(song.bpm % 1 == 0 ? 0 : 2)} BPM',
              style: const pw.TextStyle(fontSize: 11),
            ),
            pw.Text(
              'Stimmung (tief → hoch)   ${song.tuning.map(pitchName).join(' · ')}',
              style: const pw.TextStyle(fontSize: 10),
            ),
          ],
        ),
      ),
      footer: (context) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          '${context.pageNumber} / ${context.pagesCount}',
          style: const pw.TextStyle(fontSize: 9),
        ),
      ),
      build: (context) => [
        for (final line in lines)
          _drawSystem(
            song,
            line,
            font.getFont(context),
            music.getFont(context),
            showCounts,
          ),
      ],
    ),
  );
  return document.save();
}

Iterable<List<_MeasurePart>> _lines(
  Song song,
  ScoreNotation notation,
  bool showCounts,
) sync* {
  var line = <_MeasurePart>[];
  var used = 0.0;
  for (final (index, measure) in song.measures.indexed) {
    final marks = notation.measure(index);
    final counts = showCounts
        ? measureCounts(song, measure)
        : const <Beat, String>{};
    final positions = <Beat>{
      for (var beat = 0; beat < song.beats; beat++) Beat(beat, song.unit),
      for (final event in measure.events) event.start,
      ...counts.keys,
    }.toList()..sort();
    final stringLabels = <Beat, int>{};
    for (final sign in marks.signs) {
      final length = sign.strings?.length ?? 0;
      stringLabels[sign.position] = math.max(
        length,
        stringLabels[sign.position] ?? 0,
      );
    }
    final slots = [
      for (final position in positions)
        (
          position: position,
          width: _slotWidth(position, marks.techniques, stringLabels),
        ),
    ];
    final wholeWidth = slots.fold(0.0, (total, slot) => total + slot.width);
    if (line.isNotEmpty && used + wholeWidth > _lineWidth) {
      yield line;
      line = [];
      used = 0;
    }
    var start = 0;
    while (start < slots.length) {
      var end = start;
      var width = 0.0;
      while (end < slots.length && width + slots[end].width <= _lineWidth) {
        width += slots[end++].width;
      }
      final afterLast = end == slots.length ? null : slots[end].position;
      line.add((
        index: index,
        slots: slots.sublist(start, end),
        width: width,
        afterLast: afterLast,
        notation: marks,
        counts: counts,
      ));
      used += width;
      if (afterLast != null) {
        yield line;
        line = [];
        used = 0;
      }
      start = end;
    }
  }
  if (line.isNotEmpty) yield line;
}

double _slotWidth(
  Beat position,
  Map<Beat, List<TechniqueLabel>> marks,
  Map<Beat, int> labels,
) {
  final width = (marks[position] ?? const <TechniqueLabel>[]).fold<double>(
    29,
    (width, mark) => math.max(width, _markText(mark).length * 5 + 8),
  );
  return math.min(
    _lineWidth,
    math.max(width, (labels[position] ?? 0) * 4.5 + 8),
  );
}

String _markText(TechniqueLabel mark) =>
    mark.strings == null ? mark.text : '${mark.text} · ${mark.strings}';

pw.Widget _drawSystem(
  Song song,
  List<_MeasurePart> parts,
  PdfFont base,
  PdfFont music,
  bool showCounts,
) {
  bool inPart(_MeasurePart part, Beat position) =>
      !(position < part.slots.first.position) &&
      (part.afterLast == null || position < part.afterLast!);
  final voices = parts
      .expand(
        (part) =>
            part.notation.signs.where((sign) => inPart(part, sign.position)),
      )
      .fold<int>(1, (maximum, sign) => math.max(maximum, sign.voice + 1));
  final rows = parts
      .expand(
        (part) => part.notation.techniques.entries.where(
          (item) => inPart(part, item.key),
        ),
      )
      .fold<int>(0, (maximum, item) => math.max(maximum, item.value.length));
  final rhythmHeight = voices * 43 * _rhythmScale;
  final techniqueTop = _staffBottom + rhythmHeight;
  final countY = techniqueTop + rows * _techniqueHeight + 8;
  final height = countY + (showCounts ? 11 : 0);
  final staffWidth = parts.fold(0.0, (total, part) => total + part.width);

  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 10),
    child: pw.CustomPaint(
      size: PdfPoint(_pageWidth, height),
      painter: (canvas, size) {
        final ink = _PdfInk(canvas, size.y, base, music);
        double stringY(int string) =>
            _headerHeight + (5.5 - string) * _stringHeight;
        for (var string = 5; string >= 0; string--) {
          final y = stringY(string);
          ink.label(pitchName(song.tuning[string]), _labelWidth / 2, y, 8);
          ink.line(_labelWidth, y, _labelWidth + staffWidth, y, .45);
        }
        var x = _labelWidth;
        for (final part in parts) {
          final first = part.slots.first.position;
          final continuation = first != Beat.zero;
          final end = x + part.width;
          final anchors = <Beat, double>{};
          var columnX = x;
          for (final slot in part.slots) {
            anchors[slot.position] = columnX + slot.width / 2;
            columnX += slot.width;
          }
          double xAt(Beat position) => anchors[position]!;
          ink.label(
            continuation ? '↪ ${part.index + 1}' : '${part.index + 1}',
            x + 12,
            8,
            8,
          );
          ink.line(x, stringY(5), x, stringY(0), .5);

          final signs = part.notation.signs
              .where((sign) => anchors.containsKey(sign.position))
              .toList();
          for (final sign in signs) {
            for (final event in sign.notes) {
              final string = event.string;
              if (string == null) continue;
              ink.fret(event.fretLabel, xAt(event.start), stringY(string));
            }
          }
          drawRhythm(
            ink,
            signs,
            song.unit,
            xAt,
            _staffBottom,
            scale: _rhythmScale,
          );
          drawConnections(
            ink,
            part.notation.connections,
            part.index,
            first,
            part.afterLast,
            xAt,
            stringY,
            x,
            end,
            scale: .82,
          );
          for (final slot in part.slots) {
            final position = slot.position;
            for (final (row, mark)
                in (part.notation.techniques[position] ??
                        const <TechniqueLabel>[])
                    .indexed) {
              ink.label(
                _markText(mark),
                xAt(position),
                techniqueTop + 6 + row * _techniqueHeight,
                mark.text == 'p.m.' ? 7.5 : 8.5,
              );
            }
            if (part.counts[position] case final count?) {
              ink.label(count, xAt(position), countY, 8);
            }
          }
          if (part.afterLast != null) ink.label('→', end - 8, 8, 8);
          x = end;
        }
        ink.line(x, stringY(5), x, stringY(0), .7);
      },
    ),
  );
}

class _PdfInk implements NotationInk {
  _PdfInk(this.canvas, this.height, this.base, this.musicFont);
  final PdfGraphics canvas;
  final double height;
  final PdfFont base;
  final PdfFont musicFont;

  double _y(double y) => height - y;

  @override
  void line(double x1, double y1, double x2, double y2, double width) {
    canvas
      ..setColor(PdfColors.black)
      ..setLineWidth(width)
      ..drawLine(x1, _y(y1), x2, _y(y2))
      ..strokePath();
  }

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
  ) {
    canvas
      ..setColor(PdfColors.black)
      ..setLineWidth(width)
      ..moveTo(x1, _y(y1))
      ..curveTo(cx1, _y(cy1), cx2, _y(cy2), x2, _y(y2))
      ..strokePath();
  }

  @override
  void oval(
    double x,
    double y,
    double radiusX,
    double radiusY, {
    required bool filled,
  }) {
    canvas
      ..setColor(PdfColors.black)
      ..setLineWidth(.7)
      ..drawEllipse(x, _y(y), radiusX, radiusY);
    if (filled) {
      canvas.fillPath();
    } else {
      canvas.strokePath();
    }
  }

  void fret(String value, double x, double y) {
    final width = base.stringMetrics(value).width * _fretSize + 4;
    canvas
      ..setColor(PdfColors.white)
      ..drawRect(x - width / 2, _y(y) - 6, width, 12)
      ..fillPath();
    label(value, x, y, _fretSize);
  }

  @override
  void label(
    String value,
    double x,
    double y,
    double size, {
    bool music = false,
  }) {
    final font = music ? musicFont : base;
    final bounds = font.stringMetrics(value);
    canvas
      ..setColor(PdfColors.black)
      ..drawString(
        font,
        size,
        value,
        x - bounds.width * size / 2,
        _y(y) - (bounds.ascent + bounds.descent) * size / 2,
      );
  }
}
