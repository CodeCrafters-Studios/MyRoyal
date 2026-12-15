import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the typography standard (docs/TYPOGRAPHY.md): feature code must use
/// `TS.*` tokens from lib/base/design/styles.dart and never set its own font
/// size, family or raw TextStyle.
void main() {
  final banned = RegExp(r'fontSize:|fontFamily:|\bTextStyle\(');

  test('feature code uses TS tokens only (no font overrides)', () {
    final offenders = <String>[];
    for (final f in Directory('lib/app').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final path = f.path.replaceAll(r'\', '/');
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (lines[i].trimLeft().startsWith('//')) continue;
        if (banned.hasMatch(lines[i])) {
          offenders.add('$path:${i + 1}: ${lines[i].trim()}');
        }
      }
    }
    expect(offenders, isEmpty,
        reason: 'Use a TS.* token from lib/base/design/styles.dart '
            '(see docs/TYPOGRAPHY.md):\n${offenders.join('\n')}');
  });

  test('Business Trip uses no fontWeight overrides', () {
    final offenders = <String>[];
    for (final f in Directory('lib/app/modules/business_trip')
        .listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (lines[i].contains('FontWeight.')) {
          offenders.add('${f.path}:${i + 1}: ${lines[i].trim()}');
        }
      }
    }
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });
}
