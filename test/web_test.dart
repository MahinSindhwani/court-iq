import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The Firebase version the app would load by itself. The package only shares
/// it with web code, so this reads it from the source.
String supportedVersion() {
  final config = jsonDecode(
    File('.dart_tool/package_config.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final package = (config['packages'] as List)
      .cast<Map<String, dynamic>>()
      .firstWhere((package) => package['name'] == 'firebase_core_web');
  final root = Uri.parse('${package['rootUri']}/');
  final source = File.fromUri(root.resolve('lib/src/firebase_sdk_version.dart'))
      .readAsStringSync();
  return RegExp("supportedFirebaseJsSdkVersion = '(.*)'")
      .firstMatch(source)![1]!;
}

void main() {
  test('the web page loads the Firebase version the app expects', () {
    final version = supportedVersion();
    final bootstrap = File('web/flutter_bootstrap.js').readAsStringSync();
    expect(bootstrap, contains("firebaseVersion = '$version'"));
    final preloads = RegExp(r'firebasejs/([\d.]+)/')
        .allMatches(File('web/index.html').readAsStringSync());
    expect(preloads, hasLength(3));
    for (final preload in preloads) {
      expect(preload[1], version);
    }
  });

  test('the file list has a place in the service worker', () {
    final worker = File('web/sw.js').readAsLinesSync();
    expect(worker, contains('const files = {};'));
  });
}
