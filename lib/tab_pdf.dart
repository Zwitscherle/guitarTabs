import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'notation.dart';
import 'notation_ink.dart';
import 'song.dart';

const _margin = 12 * PdfPageFormat.mm;
const _labelWidth = 34.0;
const _systemInset = 8.0;
const _headerHeight = 17.0;

enum TabScale {
  compact(60),
  regular(75),
  original(100);

  const TabScale(this.percent);
  final int percent;
  double get factor => percent / 100;
  double get stringHeight => 30 * factor;
  double get staffBottom => _headerHeight + 6 * stringHeight;
  double get rhythmScale => math.max(.6, .8 * factor);
  double get slotWidth => 28 * factor;
  double get countWidth => 16 * factor;
}

const _techniqueHeight = 12.0;

const _fretSize = 11.0;
const _fretPadding = 2.0;
const _countSize = 8.0;
final _pageWidth = PdfPageFormat.a4.width - 2 * _margin;
final _lineWidth = _pageWidth - _labelWidth - 2 * _systemInset;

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
  TabScale scale = TabScale.regular,
  int measuresPerLine = 4,
}) async {
  if (measuresPerLine < 1) {
    throw ArgumentError.value(measuresPerLine, "measuresPerLine");
  }
  final font = pw.Font.ttf(
    fontData ?? await rootBundle.load('assets/fonts/DejaVuSans.ttf'),
  );
  final music = pw.Font.ttf(
    musicFontData ??
        await rootBundle.load('assets/fonts/NotoMusic-Regular.ttf'),
  );
  final notation = ScoreNotation(song);
  final document = pw.Document(title: song.title);
  final context = pw.Context(document: document.document);
  final base = font.getFont(context);
  final musicFace = music.getFont(context);
  final lines = _lines(song, notation, base, scale, measuresPerLine).toList();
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
      build: (_) => [
        for (final line in lines)
          _drawSystem(song, line, base, musicFace, showCounts, scale),
      ],
    ),
  );
  return document.save();
}

Iterable<List<_MeasurePart>> _lines(
  Song song,
  ScoreNotation notation,
  PdfFont font,
  TabScale scale,
  int measuresPerLine,
) sync* {
  var line = <_MeasurePart>[];
  var used = 0.0;
  for (final (index, measure) in song.measures.indexed) {
    final marks = notation.measure(index);
    // Both exports use the same anchors and system breaks.
    final counts = measureCounts(song, measure);
    final widths = <Beat, double>{};
    void fit(Beat position, String text, double size) {
      final width =
          font.stringMetrics(text).width * size + (size == _fretSize ? 12 : 8);
      widths[position] = math.max(width, widths[position] ?? scale.slotWidth);
    }

    for (final MapEntry(key: position, value: count) in counts.entries) {
      widths[position] = math.max(
        scale.countWidth,
        font.stringMetrics(count).width * _countSize + 4,
      );
    }
    for (final sign in marks.signs) {
      widths[sign.position] = math.max(
        widths[sign.position] ?? 0,
        scale.slotWidth,
      );
      if (sign.strings case final strings?) {
        fit(sign.position, strings, 7 * scale.rhythmScale);
      }
      for (final event in sign.notes) {
        if (event.string != null) {
          fit(sign.position, event.fretLabel, _fretSize);
        }
      }
    }
    for (final MapEntry(key: position, value: labels)
        in marks.techniques.entries) {
      for (final label in labels) {
        fit(position, _markText(label), _markSize(label));
      }
    }
    // Even a coarse, empty measure needs space for its number.
    widths[Beat.zero] = math.max(widths[Beat.zero] ?? 0, 24);
    final positions = widths.keys.toList()..sort();
    final slots = [
      for (final position in positions)
        (position: position, width: widths[position]!),
    ];
    final wholeWidth = slots.fold(0.0, (total, slot) => total + slot.width);
    if (line.isNotEmpty &&
        (line.length >= measuresPerLine || used + wholeWidth > _lineWidth)) {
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

String _markText(TechniqueLabel mark) =>
    mark.strings == null ? mark.text : '${mark.text} · ${mark.strings}';

double _markSize(TechniqueLabel mark) => mark.text == 'p.m.' ? 7.5 : 8.5;

pw.Widget _drawSystem(
  Song song,
  List<_MeasurePart> parts,
  PdfFont base,
  PdfFont music,
  bool showCounts,
  TabScale scale,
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
  final rhythmHeight = voices * rhythmRowHeight * scale.rhythmScale;
  final techniqueTop = scale.staffBottom + rhythmHeight;
  final countY = techniqueTop + rows * _techniqueHeight + 8;
  final height = countY + 11;
  final anchors = <(int, Beat), double>{};
  var right = _labelWidth + _systemInset;
  for (final part in parts) {
    for (final slot in part.slots) {
      anchors[(part.index, slot.position)] = right + slot.width / 2;
      right += slot.width;
    }
  }
  right += _systemInset;
  final connections = parts.expand((part) => part.notation.connections).toSet();

  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 10),
    child: pw.CustomPaint(
      size: PdfPoint(_pageWidth, height),
      painter: (canvas, size) {
        final ink = _PdfInk(canvas, size.y, base, music);
        double stringY(int string) =>
            _headerHeight + (5.5 - string) * scale.stringHeight;
        for (var string = 5; string >= 0; string--) {
          final y = stringY(string);
          ink.label(pitchName(song.tuning[string]), _labelWidth / 2, y, 8);
          ink.line(_labelWidth, y, right, y, .45);
        }
        var x = _labelWidth + _systemInset;
        for (final (index, part) in parts.indexed) {
          final first = part.slots.first.position;
          final continuation = first != Beat.zero;
          final end = x + part.width;
          double xAt(Beat position) => anchors[(part.index, position)]!;
          ink.label(
            continuation ? '↪ ${part.index + 1}' : '${part.index + 1}',
            x + 12,
            8,
            8,
          );
          final barX = index == 0 ? _labelWidth : x;
          ink.line(barX, stringY(5), barX, stringY(0), .5);

          final signs = part.notation.signs
              .where((sign) => inPart(part, sign.position))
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
            scale.staffBottom,
            scale: scale.rhythmScale,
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
                _markSize(mark),
              );
            }
            if (part.counts[position] case final count? when showCounts) {
              ink.label(count, xAt(position), countY, _countSize);
            }
          }
          if (part.afterLast != null) ink.label('→', end - 8, 8, 8);
          x = end;
        }
        ink.line(right, stringY(5), right, stringY(0), .7);
        drawConnections(
          ink,
          connections,
          (note) => anchors[(note.measure, note.event.start)],
          stringY,
          _labelWidth,
          right,
          scale: .82 * scale.factor,
          fretInset: (event) => ink.fretWidth(event.fretLabel) / 2 + 1,
        );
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
    final width = fretWidth(value);
    canvas
      ..setColor(PdfColors.white)
      ..drawRect(x - width / 2, _y(y) - 6, width, 12)
      ..fillPath();
    label(value, x, y, _fretSize);
  }

  double fretWidth(String value) =>
      base.stringMetrics(value).width * _fretSize + 2 * _fretPadding;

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
