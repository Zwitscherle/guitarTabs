import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// The independent display options, outside the musical score.
class NotationPreferences extends ChangeNotifier {
  NotationPreferences.memory() : _file = null;
  NotationPreferences.local({Future<File> Function()? file})
    : _file = file ?? _appFile;

  static Future<File> _appFile() async =>
      File('${(await getApplicationSupportDirectory()).path}/notation.json');

  final Future<File> Function()? _file;
  Future<void>? _loaded;
  Future<void> _pending = Future<void>.value();
  bool editorCounts = false;
  bool pdfCounts = false;

  Future<void> load() => _loaded ??= _read();

  Future<void> _read() async {
    final path = await _file?.call();
    if (path == null || !await path.exists()) return;
    final data = jsonDecode(await path.readAsString()) as Map<String, dynamic>;
    editorCounts = data['editorCounts'] == true;
    pdfCounts = data['pdfCounts'] == true;
    notifyListeners();
  }

  Future<void> setCounts({bool? editor, bool? pdf}) {
    final change = _pending.then((_) async {
      await load();
      final nextEditor = editor ?? editorCounts;
      final nextPdf = pdf ?? pdfCounts;
      if (nextEditor == editorCounts && nextPdf == pdfCounts) return;
      final path = await _file?.call();
      if (path != null) {
        await path.parent.create(recursive: true);
        final temp = File('${path.path}.tmp');
        await temp.writeAsString(
          jsonEncode({'editorCounts': nextEditor, 'pdfCounts': nextPdf}),
          flush: true,
        );
        await temp.rename(path.path);
      }
      editorCounts = nextEditor;
      pdfCounts = nextPdf;
      notifyListeners();
    });
    _pending = change.then<void>((_) {}, onError: (Object _) {});
    return change;
  }
}
