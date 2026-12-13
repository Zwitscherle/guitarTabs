import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:riffbook/notation_preferences.dart';

void main() {
  test(
    'Count options survive reconstruction and do not overwrite each other',
    () async {
      final root = await Directory.systemTemp.createTemp('riffbook-notation-');
      addTearDown(() => root.delete(recursive: true));
      final file = File('${root.path}/notation.json');
      final original = NotationPreferences.local(file: () async => file);
      expect(original.pdfCounts, isFalse);
      await Future.wait([
        original.setCounts(editor: true),
        original.setCounts(pdf: true),
      ]);
      final restored = NotationPreferences.local(file: () async => file);
      await restored.load();
      expect(restored.editorCounts, isTrue);
      expect(restored.pdfCounts, isTrue);
      await restored.setCounts(pdf: false);
      expect(restored.editorCounts, isTrue);
    },
  );
}
