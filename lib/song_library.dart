import 'dart:convert';

import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'song.dart';

typedef SongSummary = ({String id, String title});

/// Persistence operations used by the library and editor.
abstract interface class SongLibrary {
  Future<List<SongSummary>> list();
  Future<Song> open(String id);
  Future<void> save(Song song);
  Future<void> delete(String id);
}

/// Stores versioned scores in one local SQLite database.
final class SqliteSongLibrary implements SongLibrary {
  SqliteSongLibrary({Future<String> Function()? databasePath})
    : _databasePath = databasePath ?? _defaultPath;

  final Future<String> Function() _databasePath;
  Future<Database>? _opening;

  static Future<String> _defaultPath() async =>
      '${(await getApplicationSupportDirectory()).path}/riffbook.sqlite';

  Future<Database> get _database => _opening ??= _connect();

  Future<Database> _connect() async {
    try {
      return await databaseFactoryFfi.openDatabase(
        await _databasePath(),
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, version) => db.execute(
            'CREATE TABLE songs (id TEXT PRIMARY KEY, title TEXT NOT NULL, '
            'score TEXT NOT NULL, modified INTEGER NOT NULL)',
          ),
        ),
      );
    } catch (_) {
      _opening = null;
      rethrow;
    }
  }

  Future<void> close() async {
    final opening = _opening;
    _opening = null;
    if (opening != null) await (await opening).close();
  }

  @override
  Future<List<SongSummary>> list() async => [
    for (final row in await (await _database).query(
      'songs',
      columns: ['id', 'title'],
      orderBy: 'modified DESC, id',
    ))
      (id: row['id'] as String, title: row['title'] as String),
  ];

  @override
  Future<Song> open(String id) async {
    final rows = await (await _database).query(
      'songs',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) throw StateError('Song nicht gefunden.');
    return decodeSong(rows.single['score'] as String);
  }

  @override
  Future<void> save(Song song) async {
    final score = encodeSong(song);
    await (await _database).transaction((transaction) async {
      final rows = await transaction.query(
        'songs',
        columns: ['score'],
        where: 'id = ?',
        whereArgs: [song.id],
      );
      if (rows.isNotEmpty) decodeSong(rows.single['score'] as String);
      await transaction.insert('songs', {
        'id': song.id,
        'title': song.title,
        'score': score,
        'modified': DateTime.now().microsecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  @override
  Future<void> delete(String id) async {
    await (await _database).delete('songs', where: 'id = ?', whereArgs: [id]);
  }
}

/// Serializes the score and its original notation without rounding.
String encodeSong(Song song) => jsonEncode({
  'version': 3,
  'id': song.id,
  'title': song.title,
  'bpm': song.bpm,
  'beats': song.beats,
  'unit': song.unit,
  'grid': song.grid,
  'tuning': song.tuning,
  'measures': [
    for (final measure in song.measures)
      {
        'grid': measure.grid,
        'divisions': {
          for (final entry in measure.divisions.entries)
            '${entry.key}': entry.value,
        },
        'events': [
          for (final event in measure.events)
            [
              event.string,
              event.fret,
              event.start.n,
              event.start.d,
              event.rhythm.denominator,
              event.rhythm.dotted,
              event.rhythm.subdivision,
              event.muted,
              event.legato?.name,
              event.id,
              event.links.tie,
              event.links.slide,
              event.links.legatoSource,
              {
                'bend': event.marks.bend,
                'release': event.marks.release,
                'vibrato': event.marks.vibrato,
                'dead': event.marks.dead,
                'harmonic': event.marks.harmonic,
                'tapping': event.marks.tapping,
              },
            ],
        ],
      },
  ],
});

/// Decodes a supported score version.
Song decodeSong(String encoded) {
  final data = jsonDecode(encoded) as Map<String, dynamic>;
  if (data['version'] != 3) {
    throw const FormatException('Dieses Songformat wird nicht unterstützt.');
  }
  return Song(
    id: data['id'] as String,
    title: data['title'] as String,
    bpm: (data['bpm'] as num).toDouble(),
    beats: data['beats'] as int,
    unit: data['unit'] as int,
    grid: data['grid'] as int,
    tuning: (data['tuning'] as List).cast<int>(),
    measures: [
      for (final measure in data['measures'] as List)
        Measure(
          grid: measure['grid'] as int?,
          divisions: (measure['divisions'] as Map).map(
            (key, value) => MapEntry(int.parse(key as String), value as int),
          ),
          events: [
            for (final event in measure['events'] as List)
              _decodeEvent(event as List),
          ],
        ),
    ],
  );
}

TabEvent _decodeEvent(List<dynamic> event) {
  final marks = event[13] as Map<String, dynamic>;
  return tabEvent(
    Beat(event[2] as int, event[3] as int),
    event[6] == null
        ? Rhythm.standard(event[4] as int, dotted: event[5] as bool)
        : Rhythm.step(event[4] as int, event[6] as int),
    id: event[9] as String,
    string: event[0] as int?,
    fret: event[1] as int,
    muted: event[7] as bool,
    marks: (
      bend: (marks['bend'] as num?)?.toDouble(),
      release: marks['release'] as bool,
      vibrato: marks['vibrato'] as bool,
      dead: marks['dead'] as bool,
      harmonic: marks['harmonic'] as bool,
      tapping: marks['tapping'] as bool,
    ),
    links: (
      legato: event[8] == null
          ? null
          : Legato.values.byName(event[8] as String),
      tie: event[10] as String?,
      slide: event[11] as String?,
      legatoSource: event[12] as String?,
    ),
  );
}
