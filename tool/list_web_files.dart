import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// Lists the built web app's files in build/web/sw.js, so that it can keep them
/// on the device and notice when one changes. Runs before every deploy.
void main() {
  const root = 'build/web/';
  final worker = File('${root}sw.js');
  final files = {
    for (final file in Directory(
      root,
    ).listSync(recursive: true).whereType<File>())
      file.path.substring(root.length): file,
  };
  final paths = files.keys.where(_isKept).toList()..sort();
  final hashes = {
    for (final path in paths)
      path: sha256.convert(files[path]!.readAsBytesSync()).toString(),
  };
  final list = RegExp(r'^const files = \{.*\};$', multiLine: true);
  final source = worker.readAsStringSync();
  if (!list.hasMatch(source)) {
    throw StateError('No file list in ${worker.path}');
  }
  worker.writeAsStringSync(
    source.replaceFirst(list, 'const files = ${jsonEncode(hashes)};'),
  );
  stdout.writeln('Listed ${hashes.length} files in ${worker.path}');
}

const _startFiles = {
  'index.html',
  'manifest.json',
  'favicon.png',
  'flutter_bootstrap.js',
  'main.dart.js',
  'main.dart.mjs',
  'main.dart.wasm',
  'icons/Icon-192.png',
};

bool _isKept(String path) =>
    _startFiles.contains(path) ||
    (path.startsWith('assets/') &&
        !path.endsWith('NOTICES') &&
        !path.endsWith('.txt') &&
        !path.endsWith('.frag'));
