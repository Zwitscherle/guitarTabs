import 'dart:math';

import 'package:flutter/material.dart';

import 'editor.dart';
import 'notation_preferences.dart';
import 'song.dart';
import 'song_library.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    Riffbook(
      library: SqliteSongLibrary(),
      notationPreferences: NotationPreferences.local(),
    ),
  );
}

/// Offline song library and tab editor.
class Riffbook extends StatelessWidget {
  const Riffbook({super.key, required this.library, this.notationPreferences});
  final NotationPreferences? notationPreferences;
  final SongLibrary library;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.fromSeed(
      seedColor: const Color(0xffdcff78),
      brightness: Brightness.dark,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
      surface: const Color(0xff171b17),
    );
    return MaterialApp(
      title: 'Riffbook',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: colors,
        scaffoldBackgroundColor: const Color(0xff101310),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
          isDense: true,
        ),
      ),
      home: _Library(
        library: library,
        notationPreferences: notationPreferences,
      ),
    );
  }
}

class _Library extends StatefulWidget {
  const _Library({required this.library, this.notationPreferences});
  final NotationPreferences? notationPreferences;
  final SongLibrary library;

  @override
  State<_Library> createState() => _LibraryState();
}

class _LibraryState extends State<_Library> {
  late final _preferences =
      widget.notationPreferences ?? NotationPreferences.memory();
  late Future<List<SongSummary>> _songs = widget.library.list();
  bool _busy = false;

  void _reload() => setState(() => _songs = widget.library.list());

  Future<void> _open(
    Future<Song> Function() load, {
    bool newSong = false,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final song = await load();
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => EditorPage(
            song: song,
            isNew: newSong,
            library: widget.library,
            preferences: _preferences,
          ),
        ),
      );
      if (mounted) _reload();
    } catch (error) {
      if (mounted) _message('Song konnte nicht geöffnet werden. $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _newSong() {
    final random = Random.secure();
    final id = List.generate(
      4,
      (_) => random.nextInt(1 << 30).toRadixString(36),
    ).join('-');
    _open(() async => Song(id: id, title: 'Unbenannter Song'), newSong: true);
  }

  void _message(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _delete(SongSummary song) async {
    if (_busy) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Song löschen?'),
        content: Text('„${song.title}“ wird dauerhaft gelöscht.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Löschen'),
          ),
        ],
      ),
    );
    if (!mounted || confirm != true) return;
    setState(() => _busy = true);
    try {
      await widget.library.delete(song.id);
      if (mounted) _reload();
    } catch (error) {
      if (mounted) _message('Song konnte nicht gelöscht werden. $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Riffbook',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        leading: Icon(Icons.graphic_eq, color: colors.primary),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 16,
                    runSpacing: 12,
                    children: [
                      Text(
                        'Meine Tabs',
                        style: Theme.of(context).textTheme.headlineLarge
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1,
                            ),
                      ),
                      FilledButton.icon(
                        onPressed: _busy ? null : _newSong,
                        icon: const Icon(Icons.add),
                        label: const Text('Neuer Song'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Expanded(
                    child: FutureBuilder(
                      future: _songs,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Center(
                            child: OutlinedButton.icon(
                              onPressed: _reload,
                              icon: const Icon(Icons.refresh),
                              label: const Text('Songliste erneut laden'),
                            ),
                          );
                        }
                        final songs = snapshot.data;
                        if (songs == null) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        if (songs.isEmpty) {
                          return Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.queue_music,
                                  size: 44,
                                  color: colors.primary,
                                ),
                                const SizedBox(height: 12),
                                const Text('Noch keine gespeicherten Tabs'),
                              ],
                            ),
                          );
                        }
                        return ListView.separated(
                          itemCount: songs.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final song = songs[index];
                            return Card(
                              margin: EdgeInsets.zero,
                              child: ListTile(
                                leading: const Icon(Icons.music_note),
                                title: Text(
                                  song.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                onTap: _busy
                                    ? null
                                    : () => _open(
                                        () => widget.library.open(song.id),
                                      ),
                                trailing: IconButton(
                                  tooltip: 'Song löschen',
                                  onPressed: _busy ? null : () => _delete(song),
                                  icon: const Icon(Icons.delete_outline),
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
