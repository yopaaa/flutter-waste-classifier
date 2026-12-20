Tambahkan model terlatih bernama `waste_classifier.tflite` ke folder ini.

Kontrak input sementara: tensor float32 berukuran `[1, 224, 224, 3]`, warna RGB,
nilai piksel dinormalisasi ke rentang `[0, 1]`. Output: dua skor untuk label
berurutan di `labels.txt`. Samakan ukuran, normalisasi, urutan kanal, dan urutan
label dengan pipeline training sebelum memakai model final.