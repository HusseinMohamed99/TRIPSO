import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tripso/shared/services/photo_id.dart';

class PhotoIdScreen extends StatefulWidget {
  const PhotoIdScreen({super.key});
  static const String routeName = 'PhotoIdScreen';
  @override
  State<PhotoIdScreen> createState() => _PhotoIdScreenState();
}

class _PhotoIdScreenState extends State<PhotoIdScreen> {
  File? _image;
  PhotoMatch? _match;
  bool _busy = false;

  Future<void> _pick(ImageSource source) async {
    final picked = await ImagePicker().pickImage(source: source);
    if (picked == null) return;
    setState(() {
      _image = File(picked.path);
      _busy = true;
      _match = null;
    });
    final labeler = ImageLabeler(
      options: ImageLabelerOptions(confidenceThreshold: 0.4),
    );
    try {
      final labels = await labeler.processImage(
        InputImage.fromFilePath(picked.path),
      );
      final map = {for (final l in labels) l.label.toLowerCase(): l.confidence};
      setState(() => _match = matchPhoto(map));
    } catch (_) {
      setState(() => _match = const PhotoMatch(null, 0));
    } finally {
      await labeler.close();
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    final match = _match;
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'دي إيه؟' : 'What is this?')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            ar
                ? 'صوّر مكان أو قطعة أثرية وهنحاول نتعرف عليها من كتالوج محدود ومتحقق منه. لو مش متأكدين هنقول كده بصراحة.'
                : 'Photograph a place or artifact and we try to identify it from a small verified catalog. If we are not sure, we say so.',
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilledButton.icon(
                  onPressed: _busy ? null : () => _pick(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(ar ? 'صوّر' : 'Take photo'),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(ar ? 'من المعرض' : 'From gallery'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                  ),
                ),
              ],
            ),
          ),
          if (_image != null) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.file(_image!, height: 260, fit: BoxFit.cover),
            ),
          ],
          if (_busy)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (match != null) ...[
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: Icon(
                  match.isSure ? Icons.change_history : Icons.help_outline,
                  size: 36,
                ),
                title: Text(
                  match.isSure
                      ? (ar ? match.entry!.nameAr : match.entry!.nameEn)
                      : (ar ? 'مش متأكدين' : 'Not sure'),
                ),
                subtitle: Text(
                  match.isSure
                      ? '${ar ? match.entry!.historyAr : match.entry!.historyEn}\n${(match.confidence * 100).round()}%'
                      : (ar
                            ? 'الصورة مش واضحة كفاية أو بره الكتالوج الحالي. جرّب صورة أقرب أو استخدم الجولة الإرشادية بالموقع.'
                            : 'The photo is not clear enough or outside the current catalog. Try a closer photo or the location guided tour.'),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
