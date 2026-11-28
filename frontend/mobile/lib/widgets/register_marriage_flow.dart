import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../data/indian_cities.dart';
import '../data/models.dart';
import '../state/providers.dart';
import 'common.dart';
import 'osm_location_picker.dart';

const List<String> kDefaultCeremonies = [
  'Engagement',
  'Haldi',
  'Mehendi',
  'Sangeet',
  'Wedding',
  'Reception',
];

class _CeremonyDraft {
  String title;
  DateTime? startsAt;
  String venueName;
  String venueAddress;
  String venueMapsUrl;
  double? venueLat;
  double? venueLng;
  List<String> images;

  _CeremonyDraft({
    required this.title,
    this.startsAt,
    this.venueName = '',
    this.venueAddress = '',
    this.venueMapsUrl = '',
    this.venueLat,
    this.venueLng,
    List<String>? images,
  }) : images = images ?? [];

  Map<String, dynamic> toJson() => {
        'title': title.trim(),
        'startsAt': startsAt!.toUtc().toIso8601String(),
        'venueName': venueName.trim(),
        if (venueAddress.trim().isNotEmpty) 'venueAddress': venueAddress.trim(),
        if (venueMapsUrl.trim().isNotEmpty) 'venueMapsUrl': venueMapsUrl.trim(),
        if (venueLat != null) 'venueLat': venueLat,
        if (venueLng != null) 'venueLng': venueLng,
        if (images.isNotEmpty) 'images': images,
      };
}

class RegisterMarriageFlow extends ConsumerStatefulWidget {
  final String initialPhone;
  final VoidCallback onCompleted;
  final bool includeBottomNavSpacer;

  const RegisterMarriageFlow({
    super.key,
    this.initialPhone = '',
    required this.onCompleted,
    this.includeBottomNavSpacer = false,
  });

  @override
  ConsumerState<RegisterMarriageFlow> createState() => _RegisterMarriageFlowState();
}

class _RegisterMarriageFlowState extends ConsumerState<RegisterMarriageFlow> {
  int _step = 0; // 0: Invitation, 1: Media, 2: Ceremonies, 3: Review
  String? _error;
  bool _submitting = false;
  Json? _submitted;

  // Step 1: Invitation & Couple Details
  String? _cardUrl;
  String? _cardFilename;
  String? _cardMime;
  Uint8List? _cardPreviewBytes;
  double? _cardUploadProgress;
  bool _extracting = false;
  bool _extractedHintShown = false;

  final _bride = TextEditingController();
  final _groom = TextEditingController();
  final _story = TextEditingController();
  late final TextEditingController _mobile = TextEditingController(text: widget.initialPhone);
  String _city = '';

  // Step 2: Optional Couple Media
  String? _coverUrl;
  Uint8List? _coverPreviewBytes;
  double? _coverProgress;

  String? _videoUrl;
  String? _videoFilename;
  int? _videoSizeBytes;
  double? _videoProgress;

  // Step 3: Ceremonies
  final List<_CeremonyDraft> _ceremonies = [];

  @override
  void dispose() {
    _bride.dispose();
    _groom.dispose();
    _story.dispose();
    _mobile.dispose();
    super.dispose();
  }

  String _mimeForExt(String? ext) {
    switch ((ext ?? '').toLowerCase()) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'pdf':
        return 'application/pdf';
      case 'mp4':
        return 'video/mp4';
      case 'webm':
        return 'video/webm';
      case 'mov':
        return 'video/quicktime';
      default:
        return 'application/octet-stream';
    }
  }

  Future<Uint8List?> _readPickedBytes(PlatformFile file) async {
    try {
      return await file.readAsBytes();
    } catch (_) {
      return null;
    }
  }

  Future<void> _pickInvitation() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
    );
    if (file == null) return;
    final bytes = await _readPickedBytes(file);
    if (bytes == null) {
      setState(() => _error = 'Could not read the selected file.');
      return;
    }
    if (bytes.length > 15 * 1024 * 1024) {
      setState(() => _error = 'Invitation file must be under 15 MB.');
      return;
    }
    final mime = _mimeForExt(file.extension);
    setState(() {
      _error = null;
      _cardUploadProgress = 0.05;
      _cardFilename = file.name;
      _cardMime = mime;
      _cardPreviewBytes = mime.startsWith('image/') ? bytes : null;
    });

    try {
      final repo = ref.read(repositoryProvider);
      final uploaded = await repo.uploadRegistrationMedia(
        'card',
        bytes: bytes,
        filename: file.name,
        contentType: mime,
        onProgress: (p) {
          if (mounted) setState(() => _cardUploadProgress = p);
        },
      );
      if (!mounted) return;
      setState(() {
        _cardUrl = uploaded['url'] as String?;
        _cardUploadProgress = null;
        _extracting = true;
      });

      final extractedRes = await repo.extractInvitation(
        bytes: bytes,
        filename: file.name,
        contentType: mime,
      );
      if (!mounted) return;
      final ex = (extractedRes['extracted'] as Map<String, dynamic>?) ?? const {};
      setState(() {
        _extracting = false;
        if (_bride.text.trim().isEmpty && (ex['brideName'] as String?)?.isNotEmpty == true) {
          _bride.text = ex['brideName'] as String;
        }
        if (_groom.text.trim().isEmpty && (ex['groomName'] as String?)?.isNotEmpty == true) {
          _groom.text = ex['groomName'] as String;
        }
        if (_city.isEmpty && (ex['city'] as String?)?.isNotEmpty == true) {
          final matched = kIndianCities.firstWhere(
            (c) => c.toLowerCase().startsWith((ex['city'] as String).toLowerCase()),
            orElse: () => ex['city'] as String,
          );
          _city = matched;
        }
        if (_story.text.trim().isEmpty && (ex['welcomeNote'] as String?)?.isNotEmpty == true) {
          _story.text = ex['welcomeNote'] as String;
        }
        _extractedHintShown = true;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _cardUploadProgress = null;
          _extracting = false;
          _error = errorText(e);
        });
      }
    }
  }

  Future<void> _pickCoverPhoto() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
    );
    if (file == null) return;
    final bytes = await _readPickedBytes(file);
    if (bytes == null) return;
    if (bytes.length > 10 * 1024 * 1024) {
      setState(() => _error = 'Cover photo must be under 10 MB.');
      return;
    }
    final mime = _mimeForExt(file.extension);
    setState(() {
      _error = null;
      _coverProgress = 0.05;
      _coverPreviewBytes = bytes;
    });
    try {
      final uploaded = await ref.read(repositoryProvider).uploadRegistrationMedia(
            'cover',
            bytes: bytes,
            filename: file.name,
            contentType: mime,
            onProgress: (p) {
              if (mounted) setState(() => _coverProgress = p);
            },
          );
      if (mounted) {
        setState(() {
          _coverUrl = uploaded['url'] as String?;
          _coverProgress = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _coverProgress = null;
          _coverPreviewBytes = null;
          _error = errorText(e);
        });
      }
    }
  }

  Future<void> _pickVideo() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['mp4', 'webm', 'mov'],
    );
    if (file == null) return;
    final bytes = await _readPickedBytes(file);
    if (bytes == null) return;
    if (bytes.length > 50 * 1024 * 1024) {
      setState(() => _error = 'Wedding video must be under 50 MB.');
      return;
    }
    final mime = _mimeForExt(file.extension);
    setState(() {
      _error = null;
      _videoProgress = 0.05;
      _videoFilename = file.name;
      _videoSizeBytes = bytes.length;
    });
    try {
      final uploaded = await ref.read(repositoryProvider).uploadRegistrationMedia(
            'video',
            bytes: bytes,
            filename: file.name,
            contentType: mime,
            onProgress: (p) {
              if (mounted) setState(() => _videoProgress = p);
            },
          );
      if (mounted) {
        setState(() {
          _videoUrl = uploaded['url'] as String?;
          _videoProgress = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _videoProgress = null;
          _videoFilename = null;
          _videoSizeBytes = null;
          _error = errorText(e);
        });
      }
    }
  }

  Future<void> _openCeremonyEditor({_CeremonyDraft? existing, int? index, String? presetTitle}) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? presetTitle ?? '');
    final venueCtrl = TextEditingController(text: existing?.venueName ?? '');
    final addrCtrl = TextEditingController(text: existing?.venueAddress ?? '');
    DateTime? startsAt = existing?.startsAt;
    double? lat = existing?.venueLat;
    double? lng = existing?.venueLng;
    String mapsUrl = existing?.venueMapsUrl ?? '';
    final images = List<String>.from(existing?.images ?? const []);
    bool uploadingImg = false;
    String? modalError;

    final saved = await showModalBottomSheet<_CeremonyDraft>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.palePine,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: AppTheme.deepBurgundy.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  existing != null ? 'Edit Ceremony' : 'Add Ceremony',
                  style: GoogleFonts.cinzel(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: titleCtrl,
                  style: GoogleFonts.outfit(color: AppTheme.deepBurgundy),
                  decoration: _inputDeco('Ceremony Name (e.g. Haldi, Sangeet)', icon: Icons.celebration_outlined),
                ),
                const SizedBox(height: 12),
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () async {
                    final now = DateTime.now();
                    final day = await showDatePicker(
                      context: ctx,
                      firstDate: now,
                      lastDate: now.add(const Duration(days: 900)),
                      initialDate: startsAt ?? now.add(const Duration(days: 30)),
                    );
                    if (day == null || !ctx.mounted) return;
                    final time = await showTimePicker(
                      context: ctx,
                      initialTime: startsAt != null ? TimeOfDay.fromDateTime(startsAt!) : const TimeOfDay(hour: 11, minute: 0),
                    );
                    if (time == null) return;
                    setModalState(() => startsAt = DateTime(day.year, day.month, day.day, time.hour, time.minute));
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.event_available_rounded, color: AppTheme.deepBurgundy.withValues(alpha: 0.7), size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            startsAt == null ? 'Select Date & Time *' : Formatters.dateTime(startsAt!),
                            style: GoogleFonts.outfit(
                              color: startsAt == null ? AppTheme.deepBurgundy.withValues(alpha: 0.55) : AppTheme.deepBurgundy,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: AppTheme.deepBurgundy),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.deepBurgundy,
                    side: BorderSide(color: AppTheme.deepBurgundy.withValues(alpha: 0.45)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.map_outlined, size: 19),
                  label: Text(
                    lat != null ? 'Update Location' : 'Pick Location',
                    style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                  ),
                  onPressed: () async {
                    final picked = await showOsmLocationPicker(
                      ctx,
                      initial: lat != null && lng != null
                          ? PickedLocation(name: venueCtrl.text, address: addrCtrl.text, lat: lat!, lng: lng!)
                          : null,
                    );
                    if (picked != null) {
                      setModalState(() {
                        if (venueCtrl.text.trim().isEmpty) venueCtrl.text = picked.name;
                        addrCtrl.text = picked.address;
                        lat = picked.lat;
                        lng = picked.lng;
                        mapsUrl = picked.osmUrl;
                      });
                    }
                  },
                ),
                if (lat != null && lng != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Pinned: ${lat!.toStringAsFixed(5)}, ${lng!.toStringAsFixed(5)}',
                      style: GoogleFonts.outfit(fontSize: 11.5, color: AppTheme.deepBurgundy.withValues(alpha: 0.7)),
                    ),
                  ),
                const SizedBox(height: 12),
                TextField(
                  controller: venueCtrl,
                  style: GoogleFonts.outfit(color: AppTheme.deepBurgundy),
                  decoration: _inputDeco('Venue Name *', icon: Icons.apartment_rounded),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: addrCtrl,
                  maxLines: 2,
                  style: GoogleFonts.outfit(color: AppTheme.deepBurgundy),
                  decoration: _inputDeco('Venue Address', icon: Icons.place_outlined),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text('Ceremony Images (optional)', style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.deepBurgundy)),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: uploadingImg || images.length >= 6
                          ? null
                          : () async {
                              final f = await FilePicker.pickFile(
                                type: FileType.custom,
                                allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
                              );
                              if (f == null) return;
                              final bytes = await _readPickedBytes(f);
                              if (bytes == null) return;
                              setModalState(() => uploadingImg = true);
                              try {
                                final up = await ref.read(repositoryProvider).uploadRegistrationMedia(
                                      'ceremony',
                                      bytes: bytes,
                                      filename: f.name,
                                      contentType: _mimeForExt(f.extension),
                                    );
                                final url = up['url'] as String?;
                                if (url != null) setModalState(() => images.add(url));
                              } catch (e) {
                                setModalState(() => modalError = errorText(e));
                              } finally {
                                setModalState(() => uploadingImg = false);
                              }
                            },
                      icon: uploadingImg
                          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.add_photo_alternate_outlined, size: 18),
                      label: const Text('Add photo'),
                    ),
                  ],
                ),
                if (images.isNotEmpty)
                  SizedBox(
                    height: 68,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: images.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, i) => Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.network(images[i], width: 68, height: 68, fit: BoxFit.cover),
                          ),
                          Positioned(
                            top: 2,
                            right: 2,
                            child: InkWell(
                              onTap: () => setModalState(() => images.removeAt(i)),
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                                child: const Icon(Icons.close, size: 14, color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (modalError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(modalError!, style: GoogleFonts.outfit(color: const Color(0xFF9B1C1C), fontSize: 12.5)),
                  ),
                const SizedBox(height: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.deepBurgundy,
                    foregroundColor: AppTheme.palePine,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () {
                    if (titleCtrl.text.trim().isEmpty) {
                      setModalState(() => modalError = 'Enter a ceremony name.');
                      return;
                    }
                    if (startsAt == null) {
                      setModalState(() => modalError = 'Select date and time.');
                      return;
                    }
                    if (venueCtrl.text.trim().isEmpty) {
                      setModalState(() => modalError = 'Enter or pick a venue name.');
                      return;
                    }
                    Navigator.of(ctx).pop(
                      _CeremonyDraft(
                        title: titleCtrl.text.trim(),
                        startsAt: startsAt,
                        venueName: venueCtrl.text.trim(),
                        venueAddress: addrCtrl.text.trim(),
                        venueMapsUrl: mapsUrl,
                        venueLat: lat,
                        venueLng: lng,
                        images: images,
                      ),
                    );
                  },
                  child: Text(existing != null ? 'Save Ceremony' : 'Add Ceremony', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (saved != null && mounted) {
      setState(() {
        if (index != null) {
          _ceremonies[index] = saved;
        } else {
          _ceremonies.add(saved);
        }
      });
    }
  }

  void _nextStep() {
    setState(() => _error = null);
    if (_step == 0) {
      if (_bride.text.trim().isEmpty || _groom.text.trim().isEmpty) {
        setState(() => _error = 'Please enter both bride and groom names.');
        return;
      }
      if (_city.trim().isEmpty) {
        setState(() => _error = 'Please select your city.');
        return;
      }
      if (_mobile.text.trim().length < 6) {
        setState(() => _error = 'Please enter a valid contact mobile number.');
        return;
      }
    } else if (_step == 2) {
      if (_ceremonies.isEmpty) {
        setState(() => _error = 'Please add at least one wedding ceremony.');
        return;
      }
    }
    setState(() => _step = (_step + 1).clamp(0, 3));
  }

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final result = await ref.read(repositoryProvider).registerWedding({
        'brideName': _bride.text.trim(),
        'groomName': _groom.text.trim(),
        if (_story.text.trim().isNotEmpty) 'welcomeNote': _story.text.trim(),
        if (_city.trim().isNotEmpty) 'city': _city.trim(),
        'contactMobile': _mobile.text.trim(),
        if (_cardUrl != null) 'cardImageUrl': _cardUrl,
        if (_coverUrl != null) 'coverPhotoUrl': _coverUrl,
        if (_videoUrl != null) 'videoInviteUrl': _videoUrl,
        'ceremonies': _ceremonies.map((c) => c.toJson()).toList(),
      });
      if (!mounted) return;
      setState(() {
        _submitted = result;
        _submitting = false;
      });
      showSnack(context, 'Registration submitted for Admin Approval!');
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = errorText(e);
        });
      }
    }
  }

  InputDecoration _inputDeco(String label, {IconData? icon}) {
    return InputDecoration(
      labelText: label,
      labelStyle: GoogleFonts.outfit(color: AppTheme.deepBurgundy.withValues(alpha: 0.70), fontSize: 13.5),
      prefixIcon: icon != null ? Icon(icon, color: AppTheme.deepBurgundy.withValues(alpha: 0.65), size: 19) : null,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppTheme.deepBurgundy.withValues(alpha: 0.20))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppTheme.deepBurgundy.withValues(alpha: 0.20))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppTheme.deepBurgundy, width: 1.3)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_submitted != null) {
      return _buildSubmittedView();
    }

    const titles = ['Invitation & Couple', 'Couple Media', 'Ceremonies', 'Review & Submit'];

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      children: [
        Row(
          children: [
            Container(
              width: 3.5,
              height: 16,
              decoration: BoxDecoration(color: AppTheme.deepBurgundy, borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(width: 8),
            Text(
              'Register Marriage',
              style: GoogleFonts.cinzel(fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy, letterSpacing: 0.6),
            ),
            const Spacer(),
            Text(
              'Step ${_step + 1} of 4',
              style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.deepBurgundy.withValues(alpha: 0.7)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Progress stepper
        Row(
          children: List.generate(4, (i) {
            final active = i == _step;
            final done = i < _step;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: i < 3 ? 6 : 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      height: 5,
                      decoration: BoxDecoration(
                        color: done || active ? AppTheme.deepBurgundy : AppTheme.deepBurgundy.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      titles[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 10.5,
                        fontWeight: active ? FontWeight.bold : FontWeight.w500,
                        color: active ? AppTheme.deepBurgundy : AppTheme.deepBurgundy.withValues(alpha: 0.55),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 16),
        if (_step == 0) _buildStep1(),
        if (_step == 1) _buildStep2(),
        if (_step == 2) _buildStep3(),
        if (_step == 3) _buildStep4(),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFDE8E8),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE02424).withValues(alpha: 0.35)),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline, color: Color(0xFF9B1C1C), size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(_error!, style: GoogleFonts.outfit(color: const Color(0xFF9B1C1C), fontSize: 13))),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        Row(
          children: [
            if (_step > 0) ...[
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.deepBurgundy,
                    side: const BorderSide(color: AppTheme.deepBurgundy),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  ),
                  onPressed: _submitting ? null : () => setState(() => _step -= 1),
                  child: Text('Back', style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              flex: 2,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.deepBurgundy,
                  foregroundColor: AppTheme.palePine,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
                onPressed: _submitting ? null : (_step < 3 ? _nextStep : _submit),
                child: _submitting
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.palePine))
                    : Text(
                        _step < 3 ? 'Next' : 'Submit for Approval',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
              ),
            ),
          ],
        ),
        if (widget.includeBottomNavSpacer) const SizedBox(height: 110),
      ],
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.palePine,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.22), width: 1.2),
        boxShadow: [
          BoxShadow(color: AppTheme.deepBurgundy.withValues(alpha: 0.07), blurRadius: 14, offset: const Offset(0, 4)),
        ],
      ),
      child: child,
    );
  }

  Widget _buildStep1() {
    return Column(
      children: [
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Wedding Invitation Card', style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy)),
              const SizedBox(height: 4),
              Text(
                'Upload JPG, PNG, WEBP, or PDF. We will extract details for you to review.',
                style: GoogleFonts.outfit(fontSize: 12, color: AppTheme.deepBurgundy.withValues(alpha: 0.68)),
              ),
              const SizedBox(height: 12),
              if (_cardPreviewBytes != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.memory(_cardPreviewBytes!, height: 170, width: double.infinity, fit: BoxFit.cover),
                )
              else if (_cardFilename != null)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.picture_as_pdf_rounded, color: AppTheme.deepBurgundy, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(_cardFilename!, style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: AppTheme.deepBurgundy)),
                      ),
                    ],
                  ),
                ),
              if (_cardUploadProgress != null) ...[
                const SizedBox(height: 10),
                LinearProgressIndicator(value: _cardUploadProgress, color: AppTheme.deepBurgundy),
              ],
              if (_extracting) ...[
                const SizedBox(height: 8),
                Text('Extracting invitation details…', style: GoogleFonts.outfit(fontSize: 12, color: AppTheme.deepBurgundy)),
              ],
              if (_extractedHintShown) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: AppTheme.champagneCream, borderRadius: BorderRadius.circular(10)),
                  child: Row(
                    children: [
                      const Icon(Icons.auto_awesome, size: 15, color: AppTheme.deepBurgundy),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Invitation uploaded. Please review and edit the details below.',
                          style: GoogleFonts.outfit(fontSize: 11.5, color: AppTheme.deepBurgundy),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.deepBurgundy,
                  side: BorderSide(color: AppTheme.deepBurgundy.withValues(alpha: 0.45)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _pickInvitation,
                icon: const Icon(Icons.upload_file_rounded, size: 18),
                label: Text(_cardUrl == null ? 'Upload Invitation (JPG, PNG, PDF)' : 'Replace Invitation'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Couple Details', style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy)),
              const SizedBox(height: 14),
              TextField(controller: _bride, style: GoogleFonts.outfit(color: AppTheme.deepBurgundy), decoration: _inputDeco('Bride Name *', icon: Icons.person_outline_rounded)),
              const SizedBox(height: 12),
              TextField(controller: _groom, style: GoogleFonts.outfit(color: AppTheme.deepBurgundy), decoration: _inputDeco('Groom Name *', icon: Icons.person_outline_rounded)),
              const SizedBox(height: 12),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () async {
                  final picked = await showIndianCityPicker(context, initialCity: _city);
                  if (picked != null && mounted) setState(() => _city = picked);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.location_city_rounded, color: AppTheme.deepBurgundy.withValues(alpha: 0.65), size: 19),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _city.isEmpty ? 'Select City (India) *' : _city,
                          style: GoogleFonts.outfit(
                            color: _city.isEmpty ? AppTheme.deepBurgundy.withValues(alpha: 0.6) : AppTheme.deepBurgundy,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      const Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.deepBurgundy),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _mobile,
                keyboardType: TextInputType.phone,
                style: GoogleFonts.outfit(color: AppTheme.deepBurgundy),
                decoration: _inputDeco('Contact Mobile for Admin *', icon: Icons.phone_outlined),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _story,
                maxLines: 3,
                style: GoogleFonts.outfit(color: AppTheme.deepBurgundy),
                decoration: _inputDeco('Your Story / Welcome Note', icon: Icons.favorite_border_rounded),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStep2() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Couple Media (Optional)', style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy)),
          const SizedBox(height: 4),
          Text(
            'Add a cover photo or a short wedding invite video. Both are optional.',
            style: GoogleFonts.outfit(fontSize: 12, color: AppTheme.deepBurgundy.withValues(alpha: 0.68)),
          ),
          const SizedBox(height: 16),
          Text('Couple Cover Photo', style: GoogleFonts.outfit(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppTheme.deepBurgundy)),
          const SizedBox(height: 8),
          if (_coverPreviewBytes != null)
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.memory(_coverPreviewBytes!, height: 170, width: double.infinity, fit: BoxFit.cover),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: Colors.black54),
                    onPressed: () => setState(() {
                      _coverUrl = null;
                      _coverPreviewBytes = null;
                    }),
                    icon: const Icon(Icons.close, color: Colors.white, size: 18),
                  ),
                ),
              ],
            ),
          if (_coverProgress != null) ...[
            const SizedBox(height: 8),
            LinearProgressIndicator(value: _coverProgress, color: AppTheme.deepBurgundy),
          ],
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _pickCoverPhoto,
            icon: const Icon(Icons.add_a_photo_outlined, size: 18),
            label: Text(_coverUrl == null ? 'Upload Cover Photo' : 'Change Cover Photo'),
          ),
          const SizedBox(height: 20),
          Text('Wedding Video (Optional)', style: GoogleFonts.outfit(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppTheme.deepBurgundy)),
          const SizedBox(height: 8),
          if (_videoFilename != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.videocam_rounded, color: AppTheme.deepBurgundy),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_videoFilename!, style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: AppTheme.deepBurgundy, fontSize: 13)),
                        if (_videoSizeBytes != null)
                          Text('${(_videoSizeBytes! / (1024 * 1024)).toStringAsFixed(1)} MB', style: GoogleFonts.outfit(fontSize: 11, color: AppTheme.deepBurgundy.withValues(alpha: 0.65))),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: AppTheme.deepBurgundy),
                    onPressed: () => setState(() {
                      _videoUrl = null;
                      _videoFilename = null;
                      _videoSizeBytes = null;
                    }),
                  ),
                ],
              ),
            ),
          if (_videoProgress != null) ...[
            const SizedBox(height: 8),
            LinearProgressIndicator(value: _videoProgress, color: AppTheme.deepBurgundy),
          ],
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _pickVideo,
            icon: const Icon(Icons.video_library_outlined, size: 18),
            label: Text(_videoUrl == null ? 'Upload Wedding Video (MP4/MOV)' : 'Replace Video'),
          ),
        ],
      ),
    );
  }

  Widget _buildStep3() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Wedding Ceremonies', style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy)),
          const SizedBox(height: 4),
          Text(
            'Tap a suggestion or add a custom ceremony with its date, location, and optional photos.',
            style: GoogleFonts.outfit(fontSize: 12, color: AppTheme.deepBurgundy.withValues(alpha: 0.68)),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ...kDefaultCeremonies.map(
                (name) => ActionChip(
                  avatar: const Icon(Icons.add, size: 16, color: AppTheme.deepBurgundy),
                  label: Text(name, style: GoogleFonts.outfit(color: AppTheme.deepBurgundy, fontWeight: FontWeight.w500)),
                  backgroundColor: Colors.white,
                  side: BorderSide(color: AppTheme.deepBurgundy.withValues(alpha: 0.25)),
                  onPressed: () => _openCeremonyEditor(presetTitle: name),
                ),
              ),
              ActionChip(
                avatar: const Icon(Icons.edit_calendar_outlined, size: 16, color: AppTheme.palePine),
                label: Text('Custom Ceremony', style: GoogleFonts.outfit(color: AppTheme.palePine, fontWeight: FontWeight.w600)),
                backgroundColor: AppTheme.deepBurgundy,
                onPressed: () => _openCeremonyEditor(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_ceremonies.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.15)),
              ),
              child: Center(
                child: Text(
                  'No ceremonies added yet. Tap any suggestion above to add one.',
                  style: GoogleFonts.outfit(color: AppTheme.deepBurgundy.withValues(alpha: 0.6), fontSize: 13),
                ),
              ),
            )
          else
            ..._ceremonies.asMap().entries.map((entry) {
              final i = entry.key;
              final c = entry.value;
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.18)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(c.title, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.deepBurgundy)),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 19, color: AppTheme.deepBurgundy),
                          onPressed: () => _openCeremonyEditor(existing: c, index: i),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 19, color: Color(0xFF9B1C1C)),
                          onPressed: () => setState(() => _ceremonies.removeAt(i)),
                        ),
                      ],
                    ),
                    if (c.startsAt != null)
                      Text(Formatters.dateTime(c.startsAt!), style: GoogleFonts.outfit(fontSize: 12.5, color: AppTheme.deepBurgundy.withValues(alpha: 0.78))),
                    const SizedBox(height: 4),
                    Text(c.venueName, style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.deepBurgundy)),
                    if (c.venueAddress.isNotEmpty)
                      Text(c.venueAddress, maxLines: 2, overflow: TextOverflow.ellipsis, style: GoogleFonts.outfit(fontSize: 11.5, color: AppTheme.deepBurgundy.withValues(alpha: 0.65))),
                    if (c.images.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text('${c.images.length} photo(s) attached', style: GoogleFonts.outfit(fontSize: 11, color: AppTheme.deepBurgundy)),
                      ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildStep4() {
    return Column(
      children: [
        _reviewSection(
          title: 'Invitation & Couple',
          onEdit: () => setState(() => _step = 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${_bride.text.trim()} & ${_groom.text.trim()}', style: GoogleFonts.cinzel(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.deepBurgundy)),
              const SizedBox(height: 4),
              Text('City: $_city', style: GoogleFonts.outfit(fontSize: 13, color: AppTheme.deepBurgundy)),
              Text('Mobile: ${_mobile.text.trim()}', style: GoogleFonts.outfit(fontSize: 13, color: AppTheme.deepBurgundy)),
              if (_story.text.trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(_story.text.trim(), style: GoogleFonts.outfit(fontSize: 12.5, color: AppTheme.deepBurgundy.withValues(alpha: 0.75))),
                ),
              if (_cardFilename != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('Invitation: $_cardFilename', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.deepBurgundy)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _reviewSection(
          title: 'Couple Media',
          onEdit: () => setState(() => _step = 1),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Cover Photo: ${_coverUrl != null ? 'Uploaded' : 'Not provided (optional)'}', style: GoogleFonts.outfit(fontSize: 13, color: AppTheme.deepBurgundy)),
              Text('Wedding Video: ${_videoFilename ?? 'Not provided (optional)'}', style: GoogleFonts.outfit(fontSize: 13, color: AppTheme.deepBurgundy)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _reviewSection(
          title: 'Ceremonies (${_ceremonies.length})',
          onEdit: () => setState(() => _step = 2),
          child: Column(
            children: _ceremonies
                .map(
                  (c) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.event_note_rounded, size: 18, color: AppTheme.deepBurgundy),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.title, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy)),
                              if (c.startsAt != null) Text(Formatters.dateTime(c.startsAt!), style: GoogleFonts.outfit(fontSize: 12, color: AppTheme.deepBurgundy.withValues(alpha: 0.75))),
                              Text('${c.venueName}${c.venueAddress.isNotEmpty ? ' — ${c.venueAddress}' : ''}', style: GoogleFonts.outfit(fontSize: 12, color: AppTheme.deepBurgundy.withValues(alpha: 0.75))),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }

  Widget _reviewSection({required String title, required VoidCallback onEdit, required Widget child}) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(title, style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy)),
              const Spacer(),
              TextButton(onPressed: onEdit, child: const Text('Edit')),
            ],
          ),
          const Divider(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _buildSubmittedView() {
    final status = _submitted?['approvalStatus'] as String? ?? 'PENDING';
    final slug = _submitted?['slug'] as String? ?? '';
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _card(
          child: Column(
            children: [
              const Icon(Icons.hourglass_top_rounded, size: 48, color: AppTheme.deepBurgundy),
              const SizedBox(height: 12),
              Text(
                'Submitted for Admin Approval',
                textAlign: TextAlign.center,
                style: GoogleFonts.cinzel(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(color: AppTheme.champagneCream, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.3))),
                child: Text('Status: $status', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.deepBurgundy)),
              ),
              const SizedBox(height: 12),
              Text(
                'Your marriage registration${slug.isNotEmpty ? ' ($slug)' : ''} is now under review. We will notify you on ${_mobile.text.trim()} once an admin approves it.',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(fontSize: 13.5, color: AppTheme.deepBurgundy.withValues(alpha: 0.78), height: 1.45),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.deepBurgundy,
                  foregroundColor: AppTheme.palePine,
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
                onPressed: widget.onCompleted,
                child: Text('Done', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
