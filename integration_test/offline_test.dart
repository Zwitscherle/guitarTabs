import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:integration_test/integration_test.dart';
import 'package:riffbook/main.dart';
import 'package:riffbook/editor.dart';
import 'package:riffbook/notation_preferences.dart';
import 'package:riffbook/tab_grid.dart';
import 'package:riffbook/playback.dart';
import 'package:riffbook/song.dart';
import 'package:riffbook/song_library.dart';
import 'package:riffbook/tab_pdf.dart';

Song _riff() =>
    Song(id: 'riff', title: 'Drop D', tuning: [38, 45, 50, 55, 59, 64])
        .put(
          0,
          tabEvent(Beat.zero, const Rhythm.standard(4), string: 0, fret: 2),
        )
        .put(0, tabEvent(Beat.zero, const Rhythm.standard(4), string: 1))
        .put(0, tabEvent(Beat(1, 4), const Rhythm.standard(4)));

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Opens the app and reloads an edited offline song', (
    tester,
  ) async {
    final directory = await Directory.systemTemp.createTemp('riffbook-device-');
    final repository = SqliteSongLibrary(
      databasePath: () async => '${directory.path}/songs.sqlite',
    );
    addTearDown(() async {
      await repository.close();
      await directory.delete(recursive: true);
    });
    await repository.save(_riff());

    await tester.pumpWidget(Riffbook(library: repository));
    await tester.pumpAndSettle();
    expect(find.text('Meine Tabs'), findsOneWidget);
    expect(find.text('Drop D'), findsOneWidget);
    await tester.tap(find.text('Drop D'));
    await tester.pumpAndSettle();
    expect(find.text('D2 · A2 · D3 · G3 · B3 · E4'), findsOneWidget);

    await repository.save(
      (await repository.open('riff')).copy(title: 'Geändertes Riff'),
    );
    await repository.close();
    final reopened = await repository.open('riff');
    expect(reopened.title, 'Geändertes Riff');
    expect(reopened.measures.single.events.length, 3);

    final pdf = File('${directory.path}/riff.pdf');
    await pdf.writeAsBytes(await buildTabPdf(reopened));
    expect((await pdf.readAsBytes()).take(5), [37, 80, 68, 70, 45]);

    await repository.delete('riff');
    expect(await repository.list(), isEmpty);
  });

  testWidgets(
    'Native mixer emits the recorded guitar and transport obeys pause and stop',
    (tester) async {
      final output = SoLoud.instance;
      await output.init(sampleRate: GuitarMixer.sampleRate, bufferSize: 480);
      final transport = TabPlayback();
      var heard = false;
      final started = Completer<void>();
      final capture = output.startMixerOutputStream().listen((data) {
        final samples = ByteData.sublistView(data);
        for (var index = 0; index + 4 <= samples.lengthInBytes; index += 4) {
          if (samples.getFloat32(index, Endian.little).abs() > .001) {
            heard = true;
            if (!started.isCompleted) started.complete();
            break;
          }
        }
      });
      addTearDown(() async {
        transport.dispose();
        await capture.cancel();
        output.stopMixerOutputStream();
      });
      await transport.play(_riff());
      expect(transport.error, isNull);
      await started.future.timeout(const Duration(seconds: 5));
      expect(heard, isTrue);

      await Future<void>.delayed(const Duration(milliseconds: 220));
      expect(transport.position, greaterThan(0));
      transport.pause();
      final paused = transport.position;
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(transport.position, paused);
      transport.setSpeed(125);
      await transport.play(_riff());
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(transport.position, greaterThan(paused));
      transport.stop();
      expect(transport.position, 0);
      expect(transport.playing, isFalse);

      transport.setSpeed(200);
      await transport.play(_riff());
      await Future<void>.delayed(const Duration(milliseconds: 1400));
      expect(transport.playing, isFalse);
      expect(transport.position, 0);
    },
  );

  testWidgets(
    'Saves an edited cross-bar tie and exports both count modes offline',
    (tester) async {
      final directory = await Directory.systemTemp.createTemp(
        'riffbook-notation-device-',
      );
      final repository = SqliteSongLibrary(
        databasePath: () async => '${directory.path}/songs.sqlite',
      );
      final preferences = NotationPreferences.local(
        file: () async => File('${directory.path}/notation.json'),
      );
      final exports = <File>[];
      final exportNames = <String>[];
      addTearDown(() async {
        await repository.close();
        await directory.delete(recursive: true);
      });
      final draft = Song(id: 'notation', title: 'Neuer Tab')
          .addMeasure(0)
          .put(
            0,
            tabEvent(Beat(3, 4), const Rhythm.standard(4), string: 5, fret: 7),
          )
          .put(
            1,
            tabEvent(Beat.zero, const Rhythm.standard(4), string: 5, fret: 7),
          );

      Future<void> open(Song song, {bool isNew = false}) async {
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: EditorPage(
              song: song,
              isNew: isNew,
              library: repository,
              preferences: preferences,
              pdfDestination: (bytes, name) async {
                final file = File(
                  '${directory.path}/export-${exports.length}.pdf',
                );
                await file.writeAsBytes(bytes);
                exports.add(file);
                exportNames.add(name);
                return true;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      Future<void> tapVisible(Finder finder) async {
        if (finder.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            finder,
            180,
            scrollable: find.byType(Scrollable).first,
          );
        }
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await open(draft, isNew: true);
      await tapVisible(find.byTooltip('Song speichern'));
      await repository.close();
      await open(await repository.open(draft.id));
      await tapVisible(find.byTooltip('Song umbenennen'));
      await tester.enterText(
        find.widgetWithText(TextField, 'Songtitel'),
        'Gehaltenes Riff',
      );
      await tapVisible(find.text('Übernehmen'));
      await tapVisible(find.byTooltip('Nächster Takt'));
      await tapVisible(find.text('Haltebogen'));
      await tapVisible(find.text('Palm Mute'));
      await tapVisible(find.text('Spieltechniken'));
      await tapVisible(find.text('Vibrato'));
      await tapVisible(find.text('Übernehmen'));
      await tapVisible(find.byTooltip('Song speichern'));
      await repository.close();

      final stored = await repository.open(draft.id);
      expect(stored.title, 'Gehaltenes Riff');
      final note = stored.measures.last.events.single;
      expect(note.links.tie, stored.measures.first.events.single.id);
      expect(note.marks.vibrato, isTrue);
      expect(note.muted, isTrue);

      await open(stored);
      await tapVisible(find.text('Zählzeiten'));
      expect(tester.widget<TabGrid>(find.byType(TabGrid)).showCounts, isTrue);
      await tapVisible(find.byTooltip('Tab abspielen'));
      final transport = tester.widget<TabGrid>(find.byType(TabGrid)).playback;
      expect(transport.playing, isTrue);
      await tapVisible(find.byTooltip('Wiedergabe stoppen'));

      await tapVisible(find.byTooltip('PDF speichern'));
      expect(
        tester
            .widget<SwitchListTile>(
              find.widgetWithText(SwitchListTile, 'Zählzeiten im PDF'),
            )
            .value,
        isFalse,
      );
      await tapVisible(find.text('Weiter'));
      await tapVisible(find.byTooltip('PDF speichern'));
      await tapVisible(find.text('Zählzeiten im PDF'));
      await tapVisible(find.text('Weiter'));
      expect(exports, hasLength(2));
      expect(exportNames, ['Gehaltenes Riff.pdf', 'Gehaltenes Riff.pdf']);
      expect(tester.widget<TabGrid>(find.byType(TabGrid)).showCounts, isTrue);
      final first = await exports.first.readAsBytes();
      final last = await exports.last.readAsBytes();
      expect(first.take(5), [37, 80, 68, 70, 45]);
      expect(last.take(5), [37, 80, 68, 70, 45]);
      expect(first, isNot(orderedEquals(last)));
    },
  );

  testWidgets(
    'Measures the interval to bar 61 in the native mixer',
    (tester) async {
      final pulse = Measure(
        events: [
          tabEvent(Beat.zero, const Rhythm.standard(8), string: 0, fret: 5),
        ],
      );
      final song = Song(
        id: 'sync',
        title: 'Sync',
        measures: [
          pulse,
          for (var index = 0; index < 59; index++) Measure(),
          pulse,
        ],
      );
      final engine = SoLoud.instance;
      const rate = GuitarMixer.sampleRate;
      if (!engine.isInitialized) {
        await engine.init(sampleRate: rate, bufferSize: 480);
      }

      final transport = TabPlayback();
      final onsets = <int>[];
      final result = Completer<void>();
      var frame = 0;
      var lastSignal = -rate;
      final capture = engine.startMixerOutputStream(channels: 2).listen((data) {
        final values = ByteData.sublistView(data);
        for (
          var offset = 0;
          offset + 8 <= values.lengthInBytes;
          offset += 8, frame++
        ) {
          if (values.getFloat32(offset, Endian.little).abs() <= .001) continue;
          if (frame - lastSignal > rate ~/ 2) onsets.add(frame);
          lastSignal = frame;
        }
        if (onsets.length >= 2 && !result.isCompleted) result.complete();
      });
      try {
        await transport.play(song);
        expect(transport.error, isNull);
        await result.future.timeout(const Duration(seconds: 140));
        final interval = (onsets[1] - onsets[0]) / rate;
        // The mixer tap catches the audio before the OS and speaker.
        final latency =
            engine.getHardwareOutputLatency() + engine.getOutputLatency();
        final latencySeconds = latency.inMicroseconds / 1000000;
        final cursorSeconds = transport.position * 2;
        debugPrint(
          'Takt 61 im Mischer: ${interval.toStringAsFixed(4)} s. '
          'Zeiger beim Mischersignal: ${cursorSeconds.toStringAsFixed(4)} s. '
          'Geschätzte Ausgabelatenz: ${latency.inMilliseconds} ms.',
        );
        expect(interval, closeTo(120, .05));
        expect(cursorSeconds + latencySeconds, closeTo(120, .05));
      } finally {
        transport.dispose();
        await capture.cancel();
        engine.stopMixerOutputStream();
      }
    },
    skip: !const bool.fromEnvironment('RIFFBOOK_LONG_SYNC'),
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
