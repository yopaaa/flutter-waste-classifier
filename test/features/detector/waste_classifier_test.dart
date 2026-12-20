import 'package:flutter_test/flutter_test.dart';
import 'package:trash_cv/features/detector/waste_prediction.dart';

void main() {
  group('WastePrediction', () {
    test('stores the predicted label and confidence', () {
      const prediction = WastePrediction(label: 'organik', confidence: 0.92);

      expect(prediction.label, 'organik');
      expect(prediction.confidence, 0.92);
    });
  });
}
