import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riffbook/playback.dart';
import 'package:riffbook/song.dart';
import 'package:riffbook/tab_grid.dart';

Song referenceSong() {
  var s = Song(id: 'reference', title: 'Rhythmus')
      .divide(0, 1, 3)
      .put(
        0,
        tabEvent(
          Beat.zero,
          const Rhythm.standard(8),
          string: 1,
          fret: 2,
          muted: true,
        ),
      )
      .put(0, tabEvent(Beat.zero, const Rhythm.standard(4), string: 3, fret: 4))
      .put(
        0,
        tabEvent(Beat(1, 8), const Rhythm.standard(8), string: 1, fret: 2),
      );
  s = s.toggleTie(0, s.measures.first.at(Beat(1, 8), 1)!);
  for (int i = 0; i < 3; i++) {
    s = s.put(
      0,
      tabEvent(
        Beat(3 + i, 12),
        const Rhythm.step(4, 3),
        string: 2,
        fret: 5 + i,
      ),
    );
  }
  return s
      .put(
        0,
        tabEvent(
          Beat(1, 2),
          const Rhythm.standard(8, dotted: true),
          string: 4,
          fret: 9,
        ),
      )
      .put(0, tabEvent(Beat(11, 16), const Rhythm.standard(16)));
}

void main() {
  testWidgets('Chord voices, ties, tuplets and techniques fit the editor', (
    tester,
  ) async {
    const output = String.fromEnvironment('TAB_PREVIEW');
    if (output.isNotEmpty) {
      for (final font in ['DejaVuSans', 'monospace', 'NotoMusic']) {
        await (FontLoader(font)..addFont(
              rootBundle.load(
                'assets/fonts/${font == 'NotoMusic' ? 'NotoMusic-Regular' : 'DejaVuSans'}.ttf',
              ),
            ))
            .load();
      }
    }
    final player = TabPlayback();
    addTearDown(player.dispose);
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'DejaVuSans'),
        home: Scaffold(
          body: RepaintBoundary(
            key: key,
            child: TabGrid(
              song: referenceSong(),
              index: 0,
              string: 5,
              start: Beat.zero,
              onSelect: (_, _) {},
              playback: player,
              showCounts: true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.textContaining('p.m.', findRichText: true)).dy,
      lessThan(tester.getTopLeft(find.text('tri')).dy),
    );
    if (output.isNotEmpty) {
      await tester.runAsync(() async {
        final image =
            await (key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(output).writeAsBytes(data!.buffer.asUint8List());
        image.dispose();
      });
    }
  });
}
