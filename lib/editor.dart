import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'notation_preferences.dart';
import 'playback.dart';
import 'song.dart';
import 'song_library.dart';
import 'tab_grid.dart';
import 'tab_pdf.dart';

/// Edits a single score and provides transport and export.
class EditorPage extends StatefulWidget {
  const EditorPage({
    super.key,
    required this.song,
    required this.library,
    this.isNew = false,
    this.preferences,
    this.pdfDestination,
  });
  final Song song;
  final SongLibrary library;
  final bool isNew;
  final NotationPreferences? preferences;
  final Future<bool> Function(Uint8List bytes, String name)? pdfDestination;

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> with WidgetsBindingObserver {
  late Song _song = widget.song;
  late Song? _saved = widget.isNew ? null : widget.song;
  final _playback = TabPlayback();
  late final _preferences = widget.preferences ?? NotationPreferences.memory();
  final _fret = TextEditingController();
  var _measureIndex = 0;
  var _string = 5;
  var _start = Beat.zero;
  var _rhythm = const Rhythm.standard(4);
  bool _saving = false;
  bool _exporting = false;
  String? _lastPlaybackError;

  bool get _dirty => !identical(_saved, _song);
  Measure get _measure => _song.measures[_measureIndex];
  TabEvent? get _note => _measure.at(_start, _string);
  TabEvent? get _rest => _measure.at(_start, null);

  @override
  void initState() {
    super.initState();
    _preferences.addListener(_preferencesChanged);
    _loadPreferences();
    WidgetsBinding.instance.addObserver(this);
    _playback.addListener(_follow);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) _playback.pause();
  }

  void _preferencesChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadPreferences() async {
    try {
      await _preferences.load();
    } catch (error) {
      if (mounted) {
        _message(
          'Zählzeiten-Einstellungen konnten nicht geladen werden. $error',
        );
      }
    }
  }

  Future<void> _showEditorCounts(bool show) async {
    try {
      await _preferences.setCounts(editor: show);
    } catch (error) {
      if (mounted) {
        _message(
          'Zählzeiten-Einstellung konnte nicht gespeichert werden. $error',
        );
      }
    }
  }

  @override
  void dispose() {
    _preferences.removeListener(_preferencesChanged);
    if (widget.preferences == null) _preferences.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _playback.removeListener(_follow);
    _playback.dispose();
    _fret.dispose();
    super.dispose();
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  void _follow() {
    final error = _playback.error;
    if (error != null && _lastPlaybackError != error) _message(error);
    _lastPlaybackError = error;
    if (!_playback.playing) return;
    final next = math.min(
      _song.measures.length - 1,
      (_playback.position / _song.measureLength.value).floor(),
    );
    if (next != _measureIndex) {
      setState(() {
        _measureIndex = next;
        _start = Beat.zero;
        _readSelection();
      });
    }
  }

  void _mutate(Song Function() change, {VoidCallback? after}) {
    try {
      final updated = change();
      _playback.stop();
      setState(() {
        _song = updated;
        after?.call();
      });
    } on FormatException catch (error) {
      _message(error.message);
    }
  }

  void _selectMeasure(int index) {
    if (index < 0 || index >= _song.measures.length) return;
    _playback.stop();
    setState(() {
      _measureIndex = index;
      _start = Beat.zero;
      _readSelection();
    });
  }

  void _select(Beat position, int string) {
    setState(() {
      _start = position;
      _string = string;
      _readSelection();
    });
  }

  void _readSelection() {
    _fret.text = _note?.fret.toString() ?? '';
    final event = _note ?? _rest;
    if (event != null) {
      _rhythm = event.rhythm;
    } else if (_rhythm.subdivision != null) {
      _rhythm = _gridStep;
    }
  }

  void _put({bool rest = false}) {
    final note = _note;
    final fret = rest ? 0 : int.tryParse(_fret.text.trim());
    if (fret == null) {
      _message('Gib eine Bundnummer ein. 0 steht für die offene Saite.');
      return;
    }
    final event = rest
        ? tabEvent(_start, _rhythm)
        : note?.edit(fret: fret, rhythm: _rhythm) ??
              tabEvent(_start, _rhythm, string: _string, fret: fret);
    _mutate(() => _song.put(_measureIndex, event));
  }

  Future<void> _editTechniques() async {
    final note = _note;
    if (note == null) return;
    _playback.stop();
    final index = _measureIndex;
    final marks = await showDialog<NoteMarks>(
      context: context,
      builder: (_) => _TechniqueDialog(initial: note.marks),
    );
    if (mounted && marks != null && marks != note.marks) {
      _mutate(() => _song.put(index, note.edit(marks: marks)));
    }
  }

  void _insertDeadNote() {
    _mutate(
      () => _song.put(
        _measureIndex,
        tabEvent(
          _start,
          _rhythm,
          string: _string,
          marks: (
            bend: null,
            release: false,
            vibrato: false,
            dead: true,
            harmonic: false,
            tapping: false,
          ),
        ),
      ),
      after: _readSelection,
    );
  }

  Future<void> _rename() async {
    final title = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(title: _song.title),
    );
    if (mounted && title != null && title != _song.title) {
      setState(() => _song = _song.copy(title: title));
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final snapshot = _song;
    setState(() => _saving = true);
    try {
      await widget.library.save(snapshot);
      if (!mounted) return;
      setState(() => _saved = snapshot);
      _message('Song gespeichert.');
    } catch (error) {
      if (mounted) _message('Speichern fehlgeschlagen. $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _export() async {
    if (_exporting) return;
    final snapshot = _song;
    setState(() => _exporting = true);
    try {
      final options = await _askPdfOptions();
      if (!mounted || options == null) return;
      await _preferences.setCounts(pdf: options.counts);
      final bytes = await buildTabPdf(
        snapshot,
        showCounts: options.counts,
        scale: options.scale,
        measuresPerLine: options.limit,
      );
      if (!mounted) return;
      final fileName = snapshot.title.replaceAll(
        RegExp(r'[\\/:*?"<>|\x00-\x1f]'),
        '_',
      );
      final saved = await (widget.pdfDestination ?? _savePdfFile)(
        bytes,
        '$fileName.pdf',
      );
      if (mounted && saved) _message('PDF gespeichert.');
    } catch (error) {
      if (mounted) _message('PDF konnte nicht gespeichert werden. $error');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<({bool counts, TabScale scale, int limit})?> _askPdfOptions() async {
    await _preferences.load();
    if (!mounted) return null;
    var counts = _preferences.pdfCounts;
    var scale = TabScale.regular;
    var limit = 4;
    return showDialog<({bool counts, TabScale scale, int limit})>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('PDF exportieren'),
          scrollable: true,
          content: SizedBox(
            width: 320,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<TabScale>(
                  initialValue: scale,
                  decoration: const InputDecoration(
                    labelText: 'Tabulaturgröße',
                  ),
                  items: [
                    for (final size in TabScale.values)
                      DropdownMenuItem(
                        value: size,
                        child: Text('${size.percent} %'),
                      ),
                  ],
                  onChanged: (v) => scale = v!,
                ),
                TextFormField(
                  initialValue: '4',
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Max. Takte pro Zeile',
                    errorText: limit < 1
                        ? 'Positive ganze Zahl eingeben'
                        : null,
                  ),
                  onChanged: (v) =>
                      setDialogState(() => limit = int.tryParse(v.trim()) ?? 0),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Zählzeiten im PDF'),
                  value: counts,
                  onChanged: (value) => setDialogState(() => counts = value),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Abbrechen'),
            ),
            FilledButton(
              onPressed: limit < 1
                  ? null
                  : () => Navigator.pop(context, (
                      counts: counts,
                      scale: scale,
                      limit: limit,
                    )),
              child: const Text('Weiter'),
            ),
          ],
        ),
      ),
    );
  }

  static Future<bool> _savePdfFile(Uint8List bytes, String name) async =>
      await FilePicker.saveFile(
        fileName: name,
        bytes: bytes,
        mimeType: 'application/pdf',
        dialogTitle: 'Tab als PDF speichern',
      ) !=
      null;

  Future<void> _leave() async {
    if (_saving) return;
    if (!_dirty) {
      Navigator.pop(context);
      return;
    }
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Änderungen verwerfen?'),
        content: const Text(
          'Seit dem letzten Speichern sind Änderungen offen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Weiter bearbeiten'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Verwerfen'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) Navigator.pop(context);
  }

  Future<void> _settings() async {
    final updated = await showDialog<Song>(
      context: context,
      builder: (_) => _SongSettings(song: _song),
    );
    if (updated != null && mounted) {
      _mutate(
        () => updated,
        after: () {
          _alignSelection();
        },
      );
    }
  }

  Rhythm get _gridStep {
    final steps = _measure.divisions[_song.beatIndex(_start)];
    return steps == null
        ? Rhythm.step(_measure.grid ?? _song.grid, 1)
        : Rhythm.step(_song.unit, steps);
  }

  void _alignSelection() {
    final grid = TimeGrid(_song, _measure);
    final i = grid.columnOf(_start);
    if (i == grid.length || grid.at(i) != _start) _start = grid.at(i - 1);
    _readSelection();
  }

  Future<void> _setDivision() async {
    _playback.stop();
    final result = await showDialog<(int, int?)>(
      context: context,
      builder: (_) => _SubdivisionDialog(
        beat: _song.beatIndex(_start),
        song: _song,
        measure: _measure,
      ),
    );
    if (result == null || !mounted) return;
    final (beat, steps) = result;
    _mutate(
      () => _song.divide(_measureIndex, beat, steps),
      after: () {
        if (beat != _song.beatIndex(_start) ||
            (_note == null && _rest == null)) {
          _start = Beat(beat, _song.unit);
        }
        _alignSelection();
        if (steps != null) _rhythm = _gridStep;
      },
    );
  }

  Future<void> _deleteMeasure() async {
    _playback.stop();
    if (_measure.events.isNotEmpty) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Takt entfernen?'),
          content: const Text('Alle Einträge in diesem Takt werden gelöscht.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Abbrechen'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Entfernen'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
    }
    _mutate(
      () => _song.removeMeasure(_measureIndex),
      after: () {
        _measureIndex = math.min(_measureIndex, _song.measures.length - 1);
        _start = Beat.zero;
        _fret.text = _note?.fret.toString() ?? '';
      },
    );
  }

  Widget _score() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 4,
        children: [
          IconButton(
            tooltip: 'Vorheriger Takt',
            onPressed: _measureIndex == 0
                ? null
                : () => _selectMeasure(_measureIndex - 1),
            icon: const Icon(Icons.chevron_left),
          ),
          TextButton(
            onPressed: _jumpToMeasure,
            child: Text('Takt ${_measureIndex + 1} / ${_song.measures.length}'),
          ),
          IconButton(
            tooltip: 'Nächster Takt',
            onPressed: _measureIndex + 1 == _song.measures.length
                ? null
                : () => _selectMeasure(_measureIndex + 1),
            icon: const Icon(Icons.chevron_right),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Takt einfügen',
            icon: const Icon(Icons.add_box_outlined),
            onPressed: () => _mutate(
              () => _song.addMeasure(_measureIndex),
              after: () {
                _measureIndex++;
                _start = Beat.zero;
                _readSelection();
              },
            ),
          ),
          IconButton(
            tooltip: 'Takt entfernen',
            onPressed: _deleteMeasure,
            icon: const Icon(Icons.indeterminate_check_box_outlined),
          ),
          PopupMenuButton<int>(
            tooltip: 'Taktraster',
            onSelected: (n) => _mutate(
              () => _song.setMeasureGrid(_measureIndex, n == 0 ? null : n),
              after: _alignSelection,
            ),
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 0,
                child: Text('Songraster übernehmen'),
              ),
              for (final n in gridValues)
                CheckedPopupMenuItem(
                  value: n,
                  checked: _measure.grid == n,
                  child: Text('1/$n'),
                ),
            ],
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                '${_measure.grid == null ? "Song" : "Takt"} · 1/${_measure.grid ?? _song.grid} ▾',
              ),
            ),
          ),
          FilterChip(
            label: const Text('Zählzeiten'),
            selected: _preferences.editorCounts,
            onSelected: _showEditorCounts,
          ),
        ],
      ),
      const SizedBox(height: 8),
      TabGrid(
        key: ValueKey(_measureIndex),
        song: _song,
        index: _measureIndex,
        string: _string,
        start: _start,
        onSelect: _select,
        playback: _playback,
        showCounts: _preferences.editorCounts,
      ),
    ],
  );

  Future<void> _jumpToMeasure() async {
    final measure = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Zu Takt springen'),
        children: [
          SizedBox(
            width: 260,
            height: 240,
            child: ListView.builder(
              itemCount: _song.measures.length,
              itemBuilder: (context, index) => ListTile(
                title: Text('Takt ${index + 1}'),
                selected: index == _measureIndex,
                onTap: () => Navigator.pop(context, index),
              ),
            ),
          ),
        ],
      ),
    );
    if (mounted && measure != null) _selectMeasure(measure);
  }

  Widget _tools() {
    final note = _note;
    final rest = _rest;
    final beat = _song.beatIndex(_start);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Saite ${pitchName(_song.tuning[_string])} · Schlag ${beat + 1}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 84,
                  child: TextField(
                    controller: _fret,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Bund'),
                    onSubmitted: (_) => _put(),
                  ),
                ),
                FilledButton(
                  onPressed: _put,
                  child: Text(note == null ? 'Setzen' : 'Ändern'),
                ),
                OutlinedButton(
                  onPressed: () => _put(rest: true),
                  child: const Text('Pause'),
                ),
                IconButton(
                  tooltip: 'Eintrag entfernen',
                  onPressed: note == null && rest == null
                      ? null
                      : () => _mutate(
                          () =>
                              _song.erase(_measureIndex, _start, note?.string),
                          after: _alignSelection,
                        ),
                  icon: const Icon(Icons.backspace_outlined),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 145,
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: _rhythm.subdivision == null
                        ? '${_rhythm.denominator}'
                        : 'step',
                    onChanged: (value) => setState(() {
                      if (value == 'step') {
                        _rhythm = _gridStep;
                      } else if (value != null) {
                        _rhythm = Rhythm.standard(
                          int.parse(value),
                          dotted: _rhythm.dotted,
                        );
                      }
                    }),
                    items: [
                      for (final MapEntry(key: value, value: name)
                          in _durationNames.entries)
                        DropdownMenuItem(value: '$value', child: Text(name)),
                      const DropdownMenuItem(
                        value: 'step',
                        child: Text(
                          'Teilungsschritt',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                FilterChip(
                  label: const Text('Punktiert'),
                  selected: _rhythm.dotted,
                  onSelected: _rhythm.subdivision != null
                      ? null
                      : (selected) => setState(
                          () => _rhythm = Rhythm.standard(
                            _rhythm.denominator,
                            dotted: selected,
                          ),
                        ),
                ),
                OutlinedButton(
                  onPressed: _setDivision,
                  child: Text(
                    _measure.divisions.containsKey(beat)
                        ? 'Teilung ×${_measure.divisions[beat]}'
                        : 'Schlag teilen',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                FilterChip(
                  label: const Text('Palm Mute'),
                  selected: note?.muted ?? false,
                  onSelected: note == null
                      ? null
                      : (muted) => _mutate(
                          () =>
                              _song.put(_measureIndex, note.edit(muted: muted)),
                        ),
                ),
                for (final technique in Legato.values)
                  FilterChip(
                    label: Text(
                      technique == Legato.hammer ? 'Hammer-on' : 'Pull-off',
                    ),
                    selected: note?.legato == technique,
                    onSelected: note == null
                        ? null
                        : (_) => _mutate(
                            () => _song.toggleLegato(
                              _measureIndex,
                              note,
                              technique,
                            ),
                          ),
                  ),
                FilterChip(
                  label: const Text('Haltebogen'),
                  selected: note?.links.tie != null,
                  onSelected: note == null
                      ? null
                      : (_) =>
                            _mutate(() => _song.toggleTie(_measureIndex, note)),
                ),
                FilterChip(
                  label: const Text('Slide'),
                  selected: note?.links.slide != null,
                  onSelected: note == null
                      ? null
                      : (_) => _mutate(
                          () => _song.toggleSlide(_measureIndex, note),
                        ),
                ),
                if (note == null)
                  OutlinedButton(
                    onPressed: _insertDeadNote,
                    child: const Text('Dead Note'),
                  )
                else
                  OutlinedButton(
                    onPressed: _editTechniques,
                    child: const Text('Spieltechniken'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_dirty && !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              Flexible(
                child: Text(_song.title, overflow: TextOverflow.ellipsis),
              ),
              IconButton(
                tooltip: 'Song umbenennen',
                onPressed: _rename,
                icon: const Icon(Icons.edit_outlined, size: 19),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Song-Einstellungen',
              onPressed: _settings,
              icon: const Icon(Icons.tune),
            ),
            IconButton(
              tooltip: 'PDF speichern',
              onPressed: _exporting ? null : _export,
              icon: const Icon(Icons.picture_as_pdf_outlined),
            ),
            IconButton(
              tooltip: 'Song speichern',
              onPressed: _saving ? null : _save,
              icon: Icon(_dirty ? Icons.save : Icons.save_outlined),
            ),
            const SizedBox(width: 6),
          ],
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 900;
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ActionChip(
                        label: Text('${_song.beats}/${_song.unit}'),
                        onPressed: _settings,
                      ),
                      ActionChip(
                        label: Text(
                          '${_song.bpm.toStringAsFixed(_song.bpm % 1 == 0 ? 0 : 2)} BPM',
                        ),
                        onPressed: _settings,
                      ),
                      ActionChip(
                        label: Text(_song.tuning.map(pitchName).join(' · ')),
                        onPressed: _settings,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _Transport(
                    playback: _playback,
                    play: () => _playback.play(_song),
                    stop: () => _selectMeasure(0),
                  ),
                  const SizedBox(height: 18),
                  if (wide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _score()),
                        const SizedBox(width: 20),
                        SizedBox(width: 294, child: _tools()),
                      ],
                    )
                  else ...[
                    _score(),
                    const SizedBox(height: 16),
                    _tools(),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Transport extends StatelessWidget {
  const _Transport({
    required this.playback,
    required this.play,
    required this.stop,
  });
  final TabPlayback playback;
  final VoidCallback play;
  final VoidCallback stop;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: playback,
    builder: (context, _) => Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            IconButton.filled(
              tooltip: playback.playing
                  ? 'Wiedergabe pausieren'
                  : 'Tab abspielen',
              onPressed: playback.loading
                  ? null
                  : playback.playing
                  ? playback.pause
                  : play,
              icon: Icon(playback.playing ? Icons.pause : Icons.play_arrow),
            ),
            IconButton(
              tooltip: 'Wiedergabe stoppen',
              onPressed: stop,
              icon: const Icon(Icons.stop),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 164,
              child: Slider(
                min: 25,
                max: 200,
                divisions: 35,
                value: playback.speed.toDouble(),
                label: '${playback.speed} %',
                onChanged: (value) => playback.setSpeed(value.round()),
              ),
            ),
            Text(
              '${playback.speed} %',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            IconButton(
              tooltip: 'Übungstempo zurücksetzen',
              onPressed: playback.speed == 100
                  ? null
                  : () => playback.setSpeed(100),
              icon: const Icon(Icons.restart_alt),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SongSettings extends StatefulWidget {
  const _SongSettings({required this.song});
  final Song song;
  @override
  State<_SongSettings> createState() => _SongSettingsState();
}

class _SongSettingsState extends State<_SongSettings> {
  late final _title = TextEditingController(text: widget.song.title);
  late final _bpm = TextEditingController(text: '${widget.song.bpm}');
  late final _beats = TextEditingController(text: '${widget.song.beats}');
  late int _grid = widget.song.grid;
  late int _unit = widget.song.unit;
  late final _tuning = [...widget.song.tuning];
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _bpm.dispose();
    _beats.dispose();
    super.dispose();
  }

  void _apply() {
    try {
      final bpm = double.tryParse(_bpm.text.trim().replaceAll(',', '.'));
      final beats = int.tryParse(_beats.text.trim());
      if (bpm == null || beats == null) {
        throw const FormatException('Taktart und Tempo müssen Zahlen sein.');
      }
      Navigator.pop(
        context,
        widget.song.copy(
          title: _title.text.trim(),
          bpm: bpm,
          beats: beats,
          unit: _unit,
          grid: _grid,
          tuning: _tuning,
        ),
      );
    } on FormatException catch (error) {
      setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Song-Einstellungen'),
    content: SizedBox(
      width: 440,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<int>(
              decoration: const InputDecoration(labelText: 'Songraster'),
              initialValue: _grid,
              items: [
                for (final n in gridValues)
                  DropdownMenuItem(value: n, child: Text('1/$n')),
              ],
              onChanged: (v) => _grid = v!,
            ),
            TextField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Titel'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _bpm,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Tempo in Viertel-BPM',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _beats,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Schläge je Takt',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                DropdownButton<int>(
                  value: _unit,
                  onChanged: (value) => setState(() => _unit = value ?? _unit),
                  items: [
                    for (final unit in [1, 2, 4, 8, 16, 32])
                      DropdownMenuItem(value: unit, child: Text('1/$unit')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Stimmung · tief nach hoch',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Wrap(
              spacing: 10,
              children: [
                for (var string = 0; string < 6; string++)
                  DropdownButton<int>(
                    value: _tuning[string],
                    menuMaxHeight: 300,
                    onChanged: (value) => setState(
                      () => _tuning[string] = value ?? _tuning[string],
                    ),
                    items: [
                      for (var note = 0; note < 128; note++)
                        DropdownMenuItem(
                          value: note,
                          child: Text(pitchName(note)),
                        ),
                    ],
                  ),
              ],
            ),
            if (_error case final error?)
              Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Abbrechen'),
      ),
      FilledButton(onPressed: _apply, child: const Text('Übernehmen')),
    ],
  );
}

class _SubdivisionDialog extends StatefulWidget {
  const _SubdivisionDialog({
    required this.beat,
    required this.song,
    required this.measure,
  });
  final int beat;
  final Song song;
  final Measure measure;
  @override
  State<_SubdivisionDialog> createState() => _SubdivisionDialogState();
}

class _SubdivisionDialogState extends State<_SubdivisionDialog> {
  late int _beat = widget.beat;
  String get _steps =>
      '${math.max(1, widget.song.steps(widget.measure, _beat))}';
  late final _controller = TextEditingController(text: _steps);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final steps = int.tryParse(_controller.text.trim());
    if (steps == null || steps < 1) {
      setState(() => _error = 'Gib eine positive ganze Zahl ein.');
    } else {
      Navigator.pop(context, (_beat, steps));
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Schlag teilen'),
    scrollable: true,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DropdownButton<int>(
          value: _beat,
          items: [
            for (int i = 0; i < widget.song.beats; i++)
              DropdownMenuItem(value: i, child: Text('Schlag ${i + 1}')),
          ],
          onChanged: (v) => setState(() {
            _beat = v!;
            _controller.text = _steps;
            _error = null;
          }),
        ),
        TextField(
          controller: _controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            labelText: 'Gleiche Schritte',
            errorText: _error,
          ),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context, (_beat, null)),
        child: const Text('Raster übernehmen'),
      ),
      TextButton(
        onPressed: () => Navigator.pop(context, (_beat, 3)),
        child: const Text('Triole'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Übernehmen')),
    ],
  );
}

const _durationNames = {
  1: 'Ganze Note',
  2: 'Halbe Note',
  4: 'Viertelnote',
  8: 'Achtelnote',
  16: 'Sechzehntelnote',
  32: 'Zweiunddreißigstel',
  64: 'Vierundsechzigstel',
};

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.title});
  final String title;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _title = TextEditingController(text: widget.title);
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState!.validate()) {
      Navigator.pop(context, _title.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Song umbenennen'),
    content: Form(
      key: _form,
      child: TextFormField(
        controller: _title,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Songtitel'),
        validator: (value) => value == null || value.trim().isEmpty
            ? 'Gib einen Titel ein.'
            : null,
        onFieldSubmitted: (_) => _submit(),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Abbrechen'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Übernehmen')),
    ],
  );
}

class _TechniqueDialog extends StatefulWidget {
  const _TechniqueDialog({required this.initial});
  final NoteMarks initial;

  @override
  State<_TechniqueDialog> createState() => _TechniqueDialogState();
}

class _TechniqueDialogState extends State<_TechniqueDialog> {
  late final _bend = TextEditingController(
    text: widget.initial.bend?.toString() ?? '',
  );
  late bool _release = widget.initial.release;
  late bool _vibrato = widget.initial.vibrato;
  late bool _dead = widget.initial.dead;
  late bool _harmonic = widget.initial.harmonic;
  late bool _tapping = widget.initial.tapping;
  String? _error;

  @override
  void dispose() {
    _bend.dispose();
    super.dispose();
  }

  void _submit() {
    final input = _bend.text.trim().replaceAll(',', '.');
    final bend = double.tryParse(input);
    if (input.isNotEmpty && (bend == null || !bend.isFinite || bend <= 0)) {
      setState(() => _error = 'Gib ein positives Intervall ein.');
      return;
    }
    final NoteMarks marks = (
      bend: bend,
      release: bend != null && _release,
      vibrato: _vibrato,
      dead: _dead,
      harmonic: _harmonic,
      tapping: _tapping,
    );
    Navigator.pop(context, marks);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Spieltechniken'),
    content: SizedBox(
      width: 350,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _bend,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(
                labelText: 'Bend in Halbtönen',
                errorText: _error,
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Release'),
              value: _bend.text.trim().isNotEmpty && _release,
              onChanged: _bend.text.trim().isEmpty
                  ? null
                  : (value) => setState(() => _release = value),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Vibrato'),
              value: _vibrato,
              onChanged: (value) => setState(() => _vibrato = value),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Dead Note'),
              value: _dead,
              onChanged: (value) => setState(() => _dead = value),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Harmonic'),
              value: _harmonic,
              onChanged: (value) => setState(() => _harmonic = value),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Tapping'),
              value: _tapping,
              onChanged: (value) => setState(() => _tapping = value),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Abbrechen'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Übernehmen')),
    ],
  );
}
