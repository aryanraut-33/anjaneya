import 'package:flutter/services.dart' show rootBundle;

import 'benchmark_models.dart';

class CorpusLoader {
  const CorpusLoader._();

  static const String assetPath = 'assets/corpus/benchmark_20_phrases.json';

  static Future<BenchmarkCorpus> loadBundled() async {
    final raw = await rootBundle.loadString(assetPath);
    return BenchmarkCorpus.fromJsonString(raw);
  }
}
