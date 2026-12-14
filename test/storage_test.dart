import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:riffbook/song.dart';
import 'package:riffbook/song_library.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test('SQLite survives restart, rejects unknown versions and rolls back failed writes', () async {
    final directory = await Directory.systemTemp.createTemp('riffbook-test-');
    final path = '${directory.path}/test.sqlite';
    final storage = SqliteSongLibrary(databasePath: () async => path);
    addTearDown(() async {
      await storage.close();
      await directory.delete(recursive: true);
    });
    var song =
        Song(id: 'test', title: 'Drop D', tuning: [38, 45, 50, 55, 59, 64])
            .divide(0, 0, 5)
            .put(
              0,
              tabEvent(
                Beat.zero,
                const Rhythm.step(4, 5),
                string: 0,
                fret: 2,
                muted: true,
              ),
            )
            .put(
              0,
              tabEvent(
                Beat(1, 20),
                const Rhythm.step(4, 5),
                string: 0,
                fret: 5,
                legato: Legato.hammer,
              ),
            )
            .put(
              0,
              tabEvent(Beat(1, 4), const Rhythm.standard(8, dotted: true)),
            );
    song = song
        .addMeasure(0)
        .put(
          0,
          tabEvent(Beat(3, 4), const Rhythm.standard(4), string: 2, fret: 7),
        )
        .put(
          1,
          tabEvent(
            Beat.zero,
            const Rhythm.standard(4),
            string: 2,
            fret: 7,
            marks: (
              bend: null,
              release: false,
              vibrato: true,
              dead: false,
              harmonic: false,
              tapping: true,
            ),
          ),
        );
    song = song.setMeasureGrid(0, 8).setMeasureGrid(1, 16).addMeasure(1);
    song = song.toggleTie(1, song.measures[1].events.single);
    expect(song.measures[1].events.single.links.tie, isNotNull);
    await storage.save(song);
    await storage.close();
    expect(encodeSong(await storage.open('test')), encodeSong(song));

    final reopened = (await storage.open('test')).copy(grid: 4);
    expect(reopened.measures.map((m) => m.grid), [8, 16, null]);
    expect(reopened.steps(reopened.measures.first, 0), 5);
    await storage.save(reopened.setMeasureGrid(0, null).divide(0, 0, null));
    await storage.close();
    final reset = await storage.open('test');
    expect(reset.grid, 4);
    expect(reset.steps(reset.measures.first, 0), 1);
    final db = await databaseFactoryFfi.openDatabase(path);
    await db.execute(
      "CREATE TRIGGER reject_song BEFORE INSERT ON songs "
      "WHEN NEW.title = 'Fail' BEGIN SELECT RAISE(ABORT, 'disk full'); END",
    );
    await expectLater(
      storage.save(song.copy(title: 'Fail')),
      throwsA(isA<DatabaseException>()),
    );
    expect((await storage.open('test')).title, 'Drop D');
    await db.update(
      'songs',
      {'score': '{"version":99}'},
      where: 'id = ?',
      whereArgs: ['test'],
    );
    await expectLater(storage.open('test'), throwsFormatException);
    await expectLater(storage.save(song), throwsFormatException);
  });
}
