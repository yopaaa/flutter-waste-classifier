import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_litert/native.dart';

import 'waste_prediction.dart';

class WasteModelConfig {
  const WasteModelConfig({
    this.modelAsset = 'assets/models/waste_classifier.tflite',
    this.labelsAsset = 'assets/models/labels.txt',
    this.imageSize = 224,
  });

  final String modelAsset;
  final String labelsAsset;
  final int imageSize;
}

class ModelNotAvailableException implements Exception {
  const ModelNotAvailableException();

  @override
  String toString() =>
      'Model belum tersedia. Tambahkan waste_classifier.tflite ke assets/models.';
}

/// Klasifikasi gambar untuk kontrak awal model float32 224x224 RGB.
/// Sesuaikan ukuran dan normalisasi ini dengan pipeline training model final.
class WasteClassifier {
  WasteClassifier._({
    required this._interpreter,
    required this._labels,
    required this._config,
  });

  final Interpreter _interpreter;
  final List<String> _labels;
  final WasteModelConfig _config;
  bool _isClosed = false;

  static Future<WasteClassifier> load({
    WasteModelConfig config = const WasteModelConfig(),
    AssetBundle? bundle,
  }) async {
    final assetBundle = bundle ?? rootBundle;
    final List<String> labels;
    try {
      labels = (await assetBundle.loadString(config.labelsAsset))
          .split('\n')
          .map((label) => label.trim())
          .where((label) => label.isNotEmpty)
          .toList(growable: false);
    } on FlutterError {
      throw const ModelNotAvailableException();
    }

    if (labels.length != 2) {
      throw const FormatException('Model harus memiliki tepat dua label.');
    }

    try {
      final interpreter = await Interpreter.fromAsset(config.modelAsset);
      final inputTensor = interpreter.getInputTensor(0);
      final inputShape = inputTensor.shape;
      final expectedShape = [1, config.imageSize, config.imageSize, 3];
      if (inputTensor.type != TensorType.float32 ||
          !_sameShape(inputShape, expectedShape)) {
        interpreter.close();
        throw FormatException(
          'Input model harus float32 dengan bentuk $expectedShape; '
          'ditemukan ${inputTensor.type} $inputShape.',
        );
      }

      final outputTensor = interpreter.getOutputTensor(0);
      final outputShape = outputTensor.shape;
      if (outputTensor.type != TensorType.float32) {
        interpreter.close();
        throw FormatException(
          'Output model harus float32; ditemukan ${outputTensor.type}.',
        );
      }
      if (outputShape.fold<int>(1, (size, dimension) => size * dimension) !=
          labels.length) {
        interpreter.close();
        throw FormatException(
          'Output model harus berisi ${labels.length} skor, ditemukan $outputShape.',
        );
      }

      return WasteClassifier._(
        interpreter: interpreter,
        labels: labels,
        config: config,
      );
    } on FlutterError {
      throw const ModelNotAvailableException();
    }
  }

  Future<WastePrediction> classify(Uint8List encodedImage) async {
    if (_isClosed) {
      throw StateError('Classifier sudah ditutup.');
    }

    final pixels = await _toNormalizedRgb(encodedImage, _config.imageSize);
    final input = _nest([1, _config.imageSize, _config.imageSize, 3], pixels);
    final outputShape = _interpreter.getOutputTensor(0).shape;
    final output = _nest(
      outputShape,
      List<double>.filled(
        outputShape.fold<int>(1, (size, dimension) => size * dimension),
        0,
      ),
    );

    _interpreter.run(input, output);
    final scores = _flattenNumbers(output);
    if (scores.length != _labels.length ||
        scores.any((score) => !score.isFinite)) {
      throw const FormatException('Model mengembalikan skor yang tidak valid.');
    }

    final probabilities = _toProbabilities(scores);
    final index = probabilities.indexOf(probabilities.reduce(math.max));
    return WastePrediction(
      label: _labels[index],
      confidence: probabilities[index],
    );
  }

  void close() {
    if (_isClosed) return;
    _interpreter.close();
    _isClosed = true;
  }

  static Future<List<double>> _toNormalizedRgb(
    Uint8List bytes,
    int size,
  ) async {
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: size,
      targetHeight: size,
    );
    try {
      final frame = await codec.getNextFrame();
      final image = frame.image;
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        if (data == null) {
          throw const FormatException('Gambar tidak dapat diproses.');
        }

        final values = <double>[];
        for (var pixel = 0; pixel < size * size; pixel++) {
          final offset = pixel * 4;
          values
            ..add(data.getUint8(offset) / 255.0)
            ..add(data.getUint8(offset + 1) / 255.0)
            ..add(data.getUint8(offset + 2) / 255.0);
        }
        return values;
      } finally {
        image.dispose();
      }
    } finally {
      codec.dispose();
    }
  }

  static List<double> _toProbabilities(List<double> scores) {
    final sum = scores.fold<double>(0, (total, score) => total + score);
    final looksLikeProbabilities =
        scores.every((score) => score >= 0 && score <= 1) &&
        (sum - 1).abs() < 0.02;
    if (looksLikeProbabilities) return scores;

    final maxScore = scores.reduce(math.max);
    final exponentials = scores
        .map((score) => math.exp(score - maxScore))
        .toList(growable: false);
    final total = exponentials.fold<double>(0, (sum, value) => sum + value);
    return exponentials.map((value) => value / total).toList(growable: false);
  }

  static List<double> _flattenNumbers(Object? value) {
    final numbers = <double>[];

    void visit(Object? item) {
      if (item is num) {
        numbers.add(item.toDouble());
      } else if (item is Iterable) {
        for (final child in item) {
          visit(child);
        }
      }
    }

    visit(value);
    return numbers;
  }

  static List<dynamic> _nest(List<int> shape, List<double> values) {
    var index = 0;

    dynamic build(int dimension) {
      if (dimension == shape.length) return values[index++];
      return List<dynamic>.generate(
        shape[dimension],
        (_) => build(dimension + 1),
      );
    }

    return build(0) as List<dynamic>;
  }

  static bool _sameShape(List<int> actual, List<int> expected) {
    if (actual.length != expected.length) return false;
    for (var index = 0; index < actual.length; index++) {
      if (actual[index] != expected[index]) return false;
    }
    return true;
  }
}
