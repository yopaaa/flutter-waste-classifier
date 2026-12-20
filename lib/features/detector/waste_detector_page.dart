import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'waste_classifier.dart';
import 'waste_prediction.dart';

class WasteDetectorPage extends StatefulWidget {
  const WasteDetectorPage({super.key});

  @override
  State<WasteDetectorPage> createState() => _WasteDetectorPageState();
}

class _WasteDetectorPageState extends State<WasteDetectorPage> {
  final ImagePicker _picker = ImagePicker();
  XFile? _selectedImage;
  WastePrediction? _prediction;
  String? _errorMessage;
  bool _isAnalyzing = false;

  Future<void> _pickImage(ImageSource source) async {
    try {
      final image = await _picker.pickImage(source: source, imageQuality: 90);
      if (!mounted || image == null) return;
      setState(() {
        _selectedImage = image;
        _prediction = null;
        _errorMessage = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Foto tidak dapat dibuka. Coba pilih gambar lain.';
      });
    }
  }

  Future<void> _showImageSourcePicker() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pilih sumber foto',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Ambil foto'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Pilih dari galeri'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _analyzeImage() async {
    final image = _selectedImage;
    if (image == null || _isAnalyzing) return;

    setState(() {
      _isAnalyzing = true;
      _prediction = null;
      _errorMessage = null;
    });

    WasteClassifier? classifier;
    try {
      classifier = await WasteClassifier.load();
      final prediction = await classifier.classify(await image.readAsBytes());
      if (mounted) setState(() => _prediction = prediction);
    } on ModelNotAvailableException {
      if (mounted) {
        setState(() {
          _errorMessage =
              'Model belum ditambahkan. Letakkan waste_classifier.tflite '
              'di folder assets/models setelah model selesai dilatih.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Gambar belum dapat dianalisis. Periksa format dan kontrak model.';
        });
      }
    } finally {
      classifier?.close();
      if (mounted) setState(() => _isAnalyzing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.eco_outlined, size: 23),
            SizedBox(width: 9),
            Text('Pilah Sampah'),
          ],
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
          children: [
            Text(
              'Kenali sampahmu,\nmulai pilah dari sekarang.',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                height: 1.15,
                letterSpacing: -0.7,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Ambil atau pilih foto untuk mengetahui jenis sampah.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            _ImagePreview(image: _selectedImage),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _showImageSourcePicker,
              icon: const Icon(Icons.add_a_photo_outlined),
              label: Text(_selectedImage == null ? 'Pilih foto' : 'Ganti foto'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _selectedImage == null || _isAnalyzing
                  ? null
                  : _analyzeImage,
              icon: _isAnalyzing
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome_outlined),
              label: Text(_isAnalyzing ? 'Menganalisis...' : 'Analisis sampah'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            if (_prediction != null) ...[
              const SizedBox(height: 20),
              _PredictionCard(prediction: _prediction!),
            ],
            if (_errorMessage != null) ...[
              const SizedBox(height: 16),
              _MessageCard(
                icon: Icons.info_outline,
                message: _errorMessage!,
                isError: true,
              ),
            ],
            if (_prediction == null && _errorMessage == null) ...[
              const SizedBox(height: 20),
              const _MessageCard(
                icon: Icons.memory_outlined,
                message:
                    'Model LiteRT belum dipasang. Alur foto sudah siap; '
                    'prediksi aktif setelah model hasil training ditambahkan.',
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ImagePreview extends StatelessWidget {
  const _ImagePreview({required this.image});

  final XFile? image;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: AspectRatio(
        aspectRatio: 1.15,
        child: image == null
            ? ColoredBox(
                color: const Color(0xFFE6EFE8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.delete_outline_rounded,
                      size: 68,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Foto sampah tampil di sini',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              )
            : Image.file(
                File(image!.path),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const ColoredBox(
                  color: Color(0xFFE6EFE8),
                  child: Center(child: Icon(Icons.broken_image_outlined)),
                ),
              ),
      ),
    );
  }
}

class _PredictionCard extends StatelessWidget {
  const _PredictionCard({required this.prediction});

  final WastePrediction prediction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final normalizedLabel = prediction.label.toLowerCase();
    final isOrganic =
        normalizedLabel.contains('organik') &&
        !normalizedLabel.contains('anorganik');
    final color = isOrganic ? const Color(0xFF287A5A) : const Color(0xFF9A6725);

    return Card(
      elevation: 0,
      color: color.withValues(alpha: 0.09),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.14),
              foregroundColor: color,
              child: Icon(isOrganic ? Icons.eco_outlined : Icons.recycling),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Hasil klasifikasi', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 3),
                  Text(
                    prediction.label,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '${(prediction.confidence * 100).toStringAsFixed(1)}%',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({
    required this.icon,
    required this.message,
    this.isError = false,
  });

  final IconData icon;
  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final color = isError
        ? Theme.of(context).colorScheme.error
        : Theme.of(context).colorScheme.primary;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(child: Text(message)),
        ],
      ),
    );
  }
}
