# Pilah Sampah

Flutter Android app scaffold for classifying a photo as organic or inorganic
waste. The app supports taking a photo or choosing one from the gallery. Image
classification runs on-device with LiteRT (TensorFlow Lite) once a trained model
is added.

## Run and test

```sh
flutter pub get
flutter run
flutter test
```

## Add the trained model

Place `waste_classifier.tflite` in `assets/models/`. The current classifier
expects the following contract; update the preprocessing and configuration if
the exported model differs:

- Input: float32 tensor with shape `[1, 224, 224, 3]`
- Pixels: RGB values normalized to `[0, 1]`
- Output: float32 scores for two classes
- Label order: one label per line in `assets/models/labels.txt`

The model has not been added yet, so the app intentionally reports that
classification is unavailable instead of displaying a mock prediction.
