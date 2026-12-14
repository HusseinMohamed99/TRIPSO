import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/services/landmark_lens.dart';
import 'package:tripso/shared/services/near_me.dart';

/// Landmark Lens: on-device generic labels (ML Kit) matched against
/// a small verified catalog, cross-checked with GPS for fresh camera
/// photos. Not a landmark recogniser — when it is not sure, it says
/// so, and it shows the generic labels it actually saw.
class LandmarkLensScreen extends StatefulWidget {
  const LandmarkLensScreen({super.key});
  static const String routeName = 'LandmarkLensScreen';

  @override
  State<LandmarkLensScreen> createState() => _LandmarkLensScreenState();
}

class _LandmarkLensScreenState extends State<LandmarkLensScreen> {
  File? _image;
  LensMatch? _match;
  CaptureSource? _source;
  Position? _position;
  String? _locationNote;
  bool _busy = false;
  bool _locating = false;

  bool get _ar => Localizations.maybeLocaleOf(context)?.languageCode == 'ar';

  Future<Position?> _locate() async {
    final ar = _ar;
    setState(() {
      _locating = true;
      _locationNote = null;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        setState(
          () => _locationNote = ar
              ? 'خدمة الموقع مقفولة، فهنعتمد على الصورة بس.'
              : 'Location services are off, so we rely on the photo alone.',
        );
        return null;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(
          () => _locationNote = ar
              ? 'من غير إذن الموقع هنعتمد على الصورة بس، ومش هنخمّن مكانك.'
              : 'Without location permission we rely on the photo alone and will not guess where you are.',
        );
        return null;
      }
      final pos = await Geolocator.getCurrentPosition();
      if (mounted) setState(() => _position = pos);
      return pos;
    } catch (_) {
      if (mounted) {
        setState(
          () => _locationNote = ar
              ? 'معرفناش نحدد موقعك، فهنعتمد على الصورة بس.'
              : 'Could not get your location, so we rely on the photo alone.',
        );
      }
      return null;
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _pick(ImageSource source) async {
    if (_busy) return;
    final picked = await ImagePicker().pickImage(source: source);
    if (picked == null || !mounted) return;
    final captureSource = source == ImageSource.camera
        ? CaptureSource.camera
        : CaptureSource.gallery;
    setState(() {
      _image = File(picked.path);
      _source = captureSource;
      _busy = true;
      _match = null;
      if (captureSource == CaptureSource.gallery) {
        // Gallery photos may have been taken anywhere; GPS now says
        // nothing about them, so it is not used as context.
        _position = null;
        _locationNote = _ar
            ? 'صورة من المعرض: موقعها الأصلي غير معروف هنا، فمش هنستخدم موقعك الحالي كدليل.'
            : 'Gallery photo: where it was taken is unknown here, so your current location is not used as evidence.';
      }
    });
    // GPS context only for a photo taken just now.
    final pos = captureSource == CaptureSource.camera ? await _locate() : null;
    final labeler = ImageLabeler(
      options: ImageLabelerOptions(confidenceThreshold: 0.4),
    );
    try {
      final labels = await labeler.processImage(
        InputImage.fromFilePath(picked.path),
      );
      final map = {for (final l in labels) l.label.toLowerCase(): l.confidence};
      if (!mounted) return;
      setState(
        () => _match = matchLandmark(
          map,
          context: CaptureContext(
            source: captureSource,
            lat: pos?.latitude,
            lng: pos?.longitude,
            accuracyMeters: pos?.accuracy,
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(
          () => _match = matchLandmark(
            const {},
            context: CaptureContext(source: captureSource),
          ),
        );
      }
    } finally {
      await labeler.close();
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = _ar;
    final theme = Theme.of(context);
    final match = _match;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('landmark_lens'))),
      body: BlocBuilder<TripsoCubit, TripsoStates>(
        builder: (context, state) {
          final cubit = TripsoCubit.get(context);
          final pos = _position;
          final nearest = pos == null
              ? null
              : () {
                  final points = NearMe.verifiedPoints(
                    places: [...cubit.place, ...cubit.popularPlace],
                    areaName: cubit.cityModel?.name ?? '',
                  );
                  if (points.isEmpty) return null;
                  return NearMe.rankAll(
                    points,
                    lat: pos.latitude,
                    lng: pos.longitude,
                  ).first;
                }();
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                ar
                    ? 'عدسة المعالم بتقرا وصف عام للصورة على الجهاز نفسه (زي «هرم» أو «تمثال») وتقارنه بكتالوج صغير موثق، ولو الصورة متاخدة دلوقتي بتقارن موقعك بالمكان. دي مش أداة تعرّف أكيدة — لو مش متأكدين هنقول كده.'
                    : 'Landmark Lens reads generic on-device labels for your photo (like “pyramid” or “statue”), matches them against a small verified catalog, and for a photo taken now cross-checks your GPS. It is not a certain identifier — if we are not sure, we say so.',
              ),
              const SizedBox(height: 16),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FilledButton.icon(
                      onPressed: _busy ? null : () => _pick(ImageSource.camera),
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: Text(ar ? 'صوّر دلوقتي' : 'Take photo now'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _pick(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined),
                      label: Text(ar ? 'من المعرض' : 'From gallery'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                    ),
                  ],
                ),
              ),
              if (_locating) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        ar
                            ? 'بنحدد موقعك عشان نقارنه بالمكان...'
                            : 'Getting your location to cross-check the site...',
                      ),
                    ),
                  ],
                ),
              ],
              if (_locationNote != null) ...[
                const SizedBox(height: 12),
                Text(_locationNote!, style: theme.textTheme.bodySmall),
              ],
              if (pos != null && _source == CaptureSource.camera) ...[
                const SizedBox(height: 12),
                Text(
                  ar
                      ? 'دقة الموقع حوالي ${pos.accuracy.round()} متر${nearest == null ? '' : ' · أقرب مكان موثق: ${nearest.point.name(true)} على بعد ${NearMe.formatDistance(nearest.distanceMetersValue, ar: true)}'}'
                      : 'Location accuracy about ${pos.accuracy.round()} m${nearest == null ? '' : ' · nearest verified place: ${nearest.point.name(false)}, ${NearMe.formatDistance(nearest.distanceMetersValue, ar: false)} away'}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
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
                _MatchCard(match: match, ar: ar),
                if (match.topLabels.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    ar
                        ? 'الوصف العام اللي شافه الجهاز:'
                        : 'Generic labels the device actually saw:',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final (label, confidence) in match.topLabels)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 8),
                            child: Chip(
                              label: Text(
                                '$label · ${(confidence * 100).round()}%',
                              ),
                              visualDensity: const VisualDensity(vertical: 2),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}

class _MatchCard extends StatelessWidget {
  const _MatchCard({required this.match, required this.ar});
  final LensMatch match;
  final bool ar;

  @override
  Widget build(BuildContext context) {
    final entry = match.entry;
    final (icon, title, body) = switch (match.verdict) {
      LensVerdict.sure => (
        Icons.change_history,
        entry!.name(ar),
        '${entry.history(ar)}\n${ar ? 'ثقة الوصف العام' : 'Generic-label confidence'}: ${(match.confidence * 100).round()}%'
            '${match.locationAgrees == true ? (ar ? '\nوموقعك متوافق مع ${entry.siteName(true)}.' : '\nAnd your location agrees with ${entry.siteName(false)}.') : ''}',
      ),
      LensVerdict.possible => (
        Icons.help_outline,
        ar
            ? 'ممكن يكون: ${entry!.name(true)}'
            : 'Possibly: ${entry!.name(false)}',
        match.locationAgrees == false
            ? (ar
                  ? 'الوصف العام بيقول كده، بس موقعك بعيد عن ${entry.siteName(true)}، فده ممكن يكون شبيه أو صورة لصورة. مش هنأكد التحديد.'
                  : 'The generic label suggests it, but your location is far from ${entry.siteName(false)}, so this may be a lookalike or a photo of a photo. We will not confirm it.')
            : (ar
                  ? 'الوصف العام مش قوي كفاية للتأكيد (${(match.confidence * 100).round()}٪). جرّب صورة أقرب وأوضح.'
                  : 'The generic label is not strong enough to confirm (${(match.confidence * 100).round()}%). Try a closer, clearer photo.'),
      ),
      LensVerdict.notSure => (
        Icons.help_outline,
        ar ? 'مش متأكدين' : 'Not sure',
        ar
            ? 'الصورة مش واضحة كفاية أو بره الكتالوج الحالي. جرّب صورة أقرب أو استخدم الجولة الإرشادية بالموقع.'
            : 'The photo is not clear enough or outside the current catalog. Try a closer photo or the location guided tour.',
      ),
    };
    return Card(
      child: ListTile(
        leading: Icon(icon, size: 36),
        title: Text(title),
        subtitle: Text(body),
      ),
    );
  }
}
