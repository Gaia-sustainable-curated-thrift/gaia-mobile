import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Menjaga aturan arah dependensi clean architecture:
//
//   presentation  ->  domain  <-  data
//
// - domain tidak boleh tahu data, presentation, widget Flutter, atau paket
//   infrastruktur (http, penyimpanan perangkat, image_picker)
// - data tidak boleh tahu presentation
// - core (design system, tema) tidak boleh tahu fitur mana pun
// - entitas semua fitur tidak boleh memuat JSON; membaca JSON adalah tugas
//   mapper di lapisan data

final _directive = RegExp(r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''');
const _flutterUi = {
  'package:flutter/material.dart',
  'package:flutter/widgets.dart',
  'package:flutter/cupertino.dart',
};

// Paket yang mengurus dunia luar (jaringan, penyimpanan, galeri). Domain tidak
// boleh bergantung padanya.
const _infrastructure = [
  'package:http/',
  'package:shared_preferences/',
  'package:image_picker/',
  'package:flutter_secure_storage/',
];

// Semua fitur: entitasnya murni data, tanpa `fromJson`.
const _pureEntityFeatures = {
  'product',
  'bag',
  'user',
  'chat',
  'review',
  'transaction',
};

// Fitur yang punya use case. User hanya mengurus sesi login, jadi tidak ada.
const _useCaseFeatures = {'product', 'bag', 'chat', 'review', 'transaction'};

typedef _Layer = ({String feature, String layer});

String _slashes(String path) => path.replaceAll('\\', '/');

/// "lib/features/product/domain/..." -> (product, domain); lib/core -> (core, core).
_Layer? _layerOf(String path) {
  final parts = _slashes(path).split('/');
  if (parts.length > 3 && parts[0] == 'lib' && parts[1] == 'features') {
    return (feature: parts[2], layer: parts[3]);
  }
  if (parts.length > 1 && parts[0] == 'lib' && parts[1] == 'core') {
    return (feature: 'core', layer: 'core');
  }
  return null;
}

String _resolve(String file, String uri) {
  if (uri.startsWith('package:gaia_mobile/')) {
    return 'lib/${uri.substring('package:gaia_mobile/'.length)}';
  }
  if (uri.startsWith('dart:') || uri.startsWith('package:')) return uri;
  // Selesaikan "../x.dart" relatif terhadap folder file yang mengimpor.
  final dir = _slashes(file).split('/')..removeLast();
  final resolved = Uri.parse('file:///${dir.join('/')}/').resolve(uri).path;
  return resolved.substring(1);
}

List<String> _violations() {
  final found = <String>[];
  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'));
  for (final file in files) {
    final from = _layerOf(file.path);
    if (from == null) continue;
    for (final line in file.readAsLinesSync()) {
      final uri = _directive.firstMatch(line)?.group(1);
      if (uri == null) continue;
      final target = _resolve(file.path, uri);
      final to = _layerOf(target);
      void report(String rule) => found.add('${file.path} -> $target ($rule)');

      if (from.layer == 'domain') {
        if (to != null && (to.layer == 'data' || to.layer == 'presentation')) {
          report('domain tidak boleh mengimpor data atau presentation');
        }
        if (_flutterUi.contains(target)) {
          report('domain tidak boleh mengimpor widget Flutter');
        }
        if (_infrastructure.any(target.startsWith)) {
          report('domain tidak boleh mengimpor paket infrastruktur');
        }
      }
      if (from.layer == 'data' && to?.layer == 'presentation') {
        report('data tidak boleh mengimpor presentation');
      }
      if (from.layer == 'core' && to != null && to.feature != 'core') {
        report('core tidak boleh mengimpor fitur');
      }
    }
  }
  // Entitas yang sudah murni tidak boleh kembali memuat pembacaan JSON.
  for (final feature in _pureEntityFeatures) {
    final entities = Directory('lib/features/$feature/domain/entities');
    if (!entities.existsSync()) continue;
    for (final file in entities.listSync().whereType<File>()) {
      if (file.readAsStringSync().contains('fromJson')) {
        found.add(
          '${file.path} (entitas $feature tidak boleh memuat fromJson)',
        );
      }
    }
  }
  return found;
}

void main() {
  test('arah dependensi antar lapisan tidak dilanggar', () {
    expect(_violations(), isEmpty);
  });

  test('fitur dengan logika data punya use case di lapisan domain', () {
    for (final feature in _useCaseFeatures) {
      expect(
        Directory('lib/features/$feature/domain/usecases').existsSync(),
        isTrue,
        reason: 'fitur $feature belum punya domain/usecases',
      );
    }
  });

  test('setiap fitur punya lapisan domain, data, dan presentation', () {
    const expected = {
      'product': {'domain', 'data', 'presentation'},
      'user': {'domain', 'data', 'presentation'},
      'chat': {'domain', 'data', 'presentation'},
      'review': {'domain', 'data', 'presentation'},
      'transaction': {'domain', 'data', 'presentation'},
    };
    for (final entry in expected.entries) {
      final layers = Directory('lib/features/${entry.key}')
          .listSync()
          .whereType<Directory>()
          .map((d) => _slashes(d.path).split('/').last)
          .toSet();
      expect(
        layers.containsAll(entry.value),
        isTrue,
        reason: 'fitur ${entry.key} punya lapisan: $layers',
      );
    }
  });
}
