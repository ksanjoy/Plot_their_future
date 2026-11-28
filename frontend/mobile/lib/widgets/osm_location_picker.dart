import 'dart:async';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';

class PickedLocation {
  final String name;
  final String address;
  final double lat;
  final double lng;

  const PickedLocation({
    required this.name,
    required this.address,
    required this.lat,
    required this.lng,
  });

  String get osmUrl => 'https://www.openstreetmap.org/?mlat=$lat&mlon=$lng#map=16/$lat/$lng';
}

Future<PickedLocation?> showOsmLocationPicker(
  BuildContext context, {
  PickedLocation? initial,
}) {
  return showModalBottomSheet<PickedLocation>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppTheme.palePine,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _OsmLocationPickerSheet(initial: initial),
  );
}

class _OsmSearchResult {
  final String displayName;
  final String shortName;
  final double lat;
  final double lng;

  const _OsmSearchResult({
    required this.displayName,
    required this.shortName,
    required this.lat,
    required this.lng,
  });
}

class _OsmLocationPickerSheet extends StatefulWidget {
  final PickedLocation? initial;
  const _OsmLocationPickerSheet({this.initial});

  @override
  State<_OsmLocationPickerSheet> createState() => _OsmLocationPickerSheetState();
}

class _OsmLocationPickerSheetState extends State<_OsmLocationPickerSheet> {
  final _dio = Dio(BaseOptions(
    headers: const {'User-Agent': 'PlotTheirFutureApp/1.0 (https://plottheirfuture.in)'},
    connectTimeout: const Duration(seconds: 8),
    receiveTimeout: const Duration(seconds: 8),
  ));
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  Timer? _panReverseDebounce;

  late double _lat;
  late double _lng;
  int _zoom = 15;
  String _selectedName = '';
  String _selectedAddress = '';
  bool _searching = false;
  bool _reversing = false;
  bool _locating = false;
  List<_OsmSearchResult> _results = const [];

  @override
  void initState() {
    super.initState();
    _lat = widget.initial?.lat ?? 17.3850;
    _lng = widget.initial?.lng ?? 78.4867;
    _selectedName = widget.initial?.name ?? '';
    _selectedAddress = widget.initial?.address ?? '';
    if (widget.initial == null) {
      _goToLiveLocation();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _panReverseDebounce?.cancel();
    _searchCtrl.dispose();
    _dio.close();
    super.dispose();
  }

  Future<void> _goToLiveLocation() async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        if (mounted) setState(() => _locating = false);
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        if (mounted) setState(() => _locating = false);
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 8)),
      );
      if (!mounted) return;
      setState(() {
        _lat = pos.latitude;
        _lng = pos.longitude;
        _zoom = 16;
        _results = const [];
      });
      await _reverseGeocode(pos.latitude, pos.longitude);
    } catch (_) {
      // Keep fallback coordinates if GPS is unavailable
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    final trimmed = query.trim();
    if (trimmed.length < 2) {
      setState(() => _results = const []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 450), () => _searchPlaces(trimmed));
  }

  Future<void> _searchPlaces(String query) async {
    setState(() => _searching = true);
    try {
      final res = await _dio.get<List<dynamic>>(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: {
          'format': 'json',
          'addressdetails': 1,
          'countrycodes': 'in',
          'limit': 6,
          'q': query,
        },
      );
      final items = (res.data ?? const []).map((raw) {
        final m = raw as Map<String, dynamic>;
        final display = m['display_name'] as String? ?? '';
        final parts = display.split(',');
        final shortName = (m['name'] as String?)?.trim().isNotEmpty == true
            ? (m['name'] as String).trim()
            : parts.first.trim();
        return _OsmSearchResult(
          displayName: display,
          shortName: shortName,
          lat: double.tryParse(m['lat']?.toString() ?? '') ?? _lat,
          lng: double.tryParse(m['lon']?.toString() ?? '') ?? _lng,
        );
      }).toList();
      if (mounted) setState(() => _results = items);
    } catch (_) {
      // Keep UI responsive even if offline
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _reverseGeocode(double lat, double lng) async {
    setState(() => _reversing = true);
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {'format': 'json', 'lat': lat, 'lon': lng},
      );
      final data = res.data;
      if (data != null && mounted) {
        final display = data['display_name'] as String? ?? '';
        final name = (data['name'] as String?)?.trim();
        setState(() {
          _selectedName = (name != null && name.isNotEmpty) ? name : display.split(',').first.trim();
          _selectedAddress = display;
        });
      }
    } catch (_) {
      if (mounted && _selectedAddress.isEmpty) {
        setState(() {
          _selectedName = 'Pinned Location';
          _selectedAddress = '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}';
        });
      }
    } finally {
      if (mounted) setState(() => _reversing = false);
    }
  }

  ({double tx, double ty}) _latLngToTile(double lat, double lng, int zoom) {
    final n = math.pow(2.0, zoom).toDouble();
    final tx = (lng + 180.0) / 360.0 * n;
    final latRad = lat * math.pi / 180.0;
    final ty = (1.0 - math.log(math.tan(latRad) + 1.0 / math.cos(latRad)) / math.pi) / 2.0 * n;
    return (tx: tx, ty: ty);
  }

  ({double lat, double lng}) _tileToLatLng(double tx, double ty, int zoom) {
    final n = math.pow(2.0, zoom).toDouble();
    final lng = tx / n * 360.0 - 180.0;
    final latRad = math.atan(0.5 * (math.exp(math.pi * (1.0 - 2.0 * ty / n)) - math.exp(-math.pi * (1.0 - 2.0 * ty / n))));
    return (lat: latRad * 180.0 / math.pi, lng: lng);
  }

  void _onMapTap(TapUpDetails details, double width, double height) {
    final center = _latLngToTile(_lat, _lng, _zoom);
    const tileSize = 256.0;
    final dxTiles = (details.localPosition.dx - width / 2) / tileSize;
    final dyTiles = (details.localPosition.dy - height / 2) / tileSize;
    final tapped = _tileToLatLng(center.tx + dxTiles, center.ty + dyTiles, _zoom);
    setState(() {
      _lat = tapped.lat;
      _lng = tapped.lng;
      _results = const [];
    });
    _reverseGeocode(tapped.lat, tapped.lng);
  }

  void _onMapPan(DragUpdateDetails details) {
    final center = _latLngToTile(_lat, _lng, _zoom);
    const tileSize = 256.0;
    final next = _tileToLatLng(
      center.tx - details.delta.dx / tileSize,
      center.ty - details.delta.dy / tileSize,
      _zoom,
    );
    setState(() {
      _lat = next.lat.clamp(-85.0, 85.0);
      _lng = next.lng.clamp(-180.0, 180.0);
    });
    _panReverseDebounce?.cancel();
    _panReverseDebounce = Timer(const Duration(milliseconds: 500), () {
      if (mounted) _reverseGeocode(_lat, _lng);
    });
  }

  @override
  Widget build(BuildContext context) {
    final centerTile = _latLngToTile(_lat, _lng, _zoom);
    final baseTileX = centerTile.tx.floor();
    final baseTileY = centerTile.ty.floor();
    final fracX = centerTile.tx - baseTileX;
    final fracY = centerTile.ty - baseTileY;

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.6,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, _) => Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.deepBurgundy.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
            child: Row(
              children: [
                Text(
                  'Pick Location',
                  style: GoogleFonts.cinzel(fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, color: AppTheme.deepBurgundy),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _onSearchChanged,
              style: GoogleFonts.outfit(color: AppTheme.deepBurgundy, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Search venue, area, or landmark…',
                hintStyle: GoogleFonts.outfit(color: AppTheme.deepBurgundy.withValues(alpha: 0.5), fontSize: 13.5),
                prefixIcon: Icon(Icons.search_rounded, color: AppTheme.deepBurgundy.withValues(alpha: 0.7), size: 20),
                suffixIcon: _searching
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.deepBurgundy)),
                      )
                    : (_searchCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _results = const []);
                            },
                          )
                        : null),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppTheme.deepBurgundy.withValues(alpha: 0.2))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppTheme.deepBurgundy.withValues(alpha: 0.2))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppTheme.deepBurgundy, width: 1.4)),
              ),
            ),
          ),
          if (_results.isNotEmpty)
            Container(
              constraints: const BoxConstraints(maxHeight: 170),
              margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.18)),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _results.length,
                separatorBuilder: (_, __) => Divider(height: 1, color: AppTheme.deepBurgundy.withValues(alpha: 0.08)),
                itemBuilder: (context, i) {
                  final r = _results[i];
                  return ListTile(
                    dense: true,
                    leading: const Icon(Icons.place_outlined, color: AppTheme.deepBurgundy, size: 18),
                    title: Text(r.shortName, style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: AppTheme.deepBurgundy, fontSize: 13.5)),
                    subtitle: Text(r.displayName, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.outfit(fontSize: 11.5, color: AppTheme.deepBurgundy.withValues(alpha: 0.65))),
                    onTap: () {
                      setState(() {
                        _lat = r.lat;
                        _lng = r.lng;
                        _selectedName = r.shortName;
                        _selectedAddress = r.displayName;
                        _results = const [];
                        _searchCtrl.text = r.shortName;
                      });
                    },
                  );
                },
              ),
            ),
          const SizedBox(height: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final w = constraints.maxWidth;
                    final h = constraints.maxHeight;
                    const tileSize = 256.0;
                    final offsetX = w / 2 - fracX * tileSize;
                    final offsetY = h / 2 - fracY * tileSize;

                    return GestureDetector(
                      onTapUp: (details) => _onMapTap(details, w, h),
                      onPanUpdate: _onMapPan,
                      child: Stack(
                        children: [
                          Container(color: const Color(0xFFEAE3DA)),
                          for (int dx = -1; dx <= 1; dx++)
                            for (int dy = -1; dy <= 1; dy++)
                              Positioned(
                                left: offsetX + dx * tileSize,
                                top: offsetY + dy * tileSize,
                                width: tileSize,
                                height: tileSize,
                                child: Image.network(
                                  'https://tile.openstreetmap.org/$_zoom/${baseTileX + dx}/${baseTileY + dy}.png',
                                  headers: const {'User-Agent': 'PlotTheirFutureApp/1.0'},
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    color: const Color(0xFFEAE3DA),
                                  ),
                                ),
                              ),
                          Center(
                            child: Transform.translate(
                              offset: const Offset(0, -18),
                              child: const Icon(Icons.location_pin, color: AppTheme.deepBurgundy, size: 42),
                            ),
                          ),
                          Positioned(
                            top: 10,
                            left: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: AppTheme.palePine.withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.2)),
                              ),
                              child: Text(
                                _locating ? 'Finding your live location…' : 'Drag or tap map to pin',
                                style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.deepBurgundy),
                              ),
                            ),
                          ),
                          Positioned(
                            right: 10,
                            bottom: 10,
                            child: Column(
                              children: [
                                _mapBtn(
                                  Icons.my_location_rounded,
                                  _goToLiveLocation,
                                  loading: _locating,
                                ),
                                const SizedBox(height: 8),
                                _mapBtn(Icons.add, () => setState(() => _zoom = (_zoom + 1).clamp(4, 18))),
                                const SizedBox(height: 6),
                                _mapBtn(Icons.remove, () => setState(() => _zoom = (_zoom - 1).clamp(4, 18))),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.16)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.pin_drop_rounded, color: AppTheme.deepBurgundy, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _reversing
                                  ? 'Fetching address…'
                                  : (_selectedName.isNotEmpty ? _selectedName : 'Selected Pin'),
                              style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: AppTheme.deepBurgundy, fontSize: 13.5),
                            ),
                            Text(
                              _selectedAddress.isNotEmpty
                                  ? _selectedAddress
                                  : '${_lat.toStringAsFixed(5)}, ${_lng.toStringAsFixed(5)}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(color: AppTheme.deepBurgundy.withValues(alpha: 0.65), fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.deepBurgundy,
                    foregroundColor: AppTheme.palePine,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () {
                    Navigator.of(context).pop(
                      PickedLocation(
                        name: _selectedName.isNotEmpty ? _selectedName : 'Selected Venue',
                        address: _selectedAddress.isNotEmpty
                            ? _selectedAddress
                            : '${_lat.toStringAsFixed(5)}, ${_lng.toStringAsFixed(5)}',
                        lat: _lat,
                        lng: _lng,
                      ),
                    );
                  },
                  child: Text('Confirm Location', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _mapBtn(IconData icon, VoidCallback onTap, {bool loading = false}) {
    return Material(
      color: AppTheme.palePine,
      elevation: 2,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: loading ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.deepBurgundy),
                )
              : Icon(icon, size: 18, color: AppTheme.deepBurgundy),
        ),
      ),
    );
  }
}
