import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/theme/app_theme.dart';
import '../state/providers.dart';

class _PermissionItem {
  final String key;
  final String title;
  final String description;
  final IconData icon;
  final List<Permission> permissions;
  bool selected;
  bool granted;
  bool permanentlyDenied;

  _PermissionItem({
    required this.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.permissions,
    this.selected = true,
    this.granted = false,
    this.permanentlyDenied = false,
  });
}

class PermissionsScreen extends ConsumerStatefulWidget {
  final VoidCallback onDone;

  const PermissionsScreen({super.key, required this.onDone});

  @override
  ConsumerState<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends ConsumerState<PermissionsScreen> {
  bool _busy = false;
  late final List<_PermissionItem> _items = [
    _PermissionItem(
      key: 'media',
      title: 'Photos, Videos & Files',
      description: 'Upload wedding invitations (JPG, PNG, PDF), couple cover photos, and videos.',
      icon: Icons.photo_library_outlined,
      permissions: [Permission.photos, Permission.videos],
    ),
    _PermissionItem(
      key: 'camera',
      title: 'Camera',
      description: 'Capture wedding moments and ceremony photos directly.',
      icon: Icons.camera_alt_outlined,
      permissions: [Permission.camera],
    ),
    _PermissionItem(
      key: 'location',
      title: 'Location',
      description: 'Center the OpenStreetMap picker and pin ceremony venues accurately.',
      icon: Icons.location_on_outlined,
      permissions: [Permission.locationWhenInUse],
    ),
    _PermissionItem(
      key: 'notifications',
      title: 'Notifications',
      description: 'Get instant alerts for admin approval, guest RSVPs, and gifts.',
      icon: Icons.notifications_outlined,
      permissions: [Permission.notification],
    ),
    _PermissionItem(
      key: 'contacts',
      title: 'Contacts',
      description: 'Import family and friends directly from your phone to send invitations.',
      icon: Icons.contacts_outlined,
      permissions: [Permission.contacts],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _refreshStatuses();
  }

  Future<void> _refreshStatuses() async {
    if (kIsWeb) return;
    for (final item in _items) {
      bool allGranted = true;
      bool anyPermDenied = false;
      for (final p in item.permissions) {
        try {
          final status = await p.status;
          if (!status.isGranted && !status.isLimited) {
            allGranted = false;
          }
          if (status.isPermanentlyDenied) {
            anyPermDenied = true;
          }
        } catch (_) {
          // Some platforms do not support every permission (e.g. macOS/web)
        }
      }
      item.granted = allGranted;
      item.permanentlyDenied = anyPermDenied;
    }
    if (mounted) setState(() {});
  }

  Future<void> _requestItem(_PermissionItem item) async {
    if (kIsWeb) {
      setState(() {
        item.granted = true;
        item.selected = true;
      });
      return;
    }
    if (item.permanentlyDenied) {
      await openAppSettings();
      await _refreshStatuses();
      return;
    }
    for (final p in item.permissions) {
      try {
        await p.request();
      } catch (_) {}
    }
    await _refreshStatuses();
  }

  Future<void> _enableAndContinue() async {
    setState(() => _busy = true);
    try {
      if (!kIsWeb) {
        final toRequest = <Permission>[];
        for (final item in _items) {
          if (item.selected && !item.granted) {
            toRequest.addAll(item.permissions);
          }
        }
        if (toRequest.isNotEmpty) {
          try {
            await toRequest.request();
          } catch (_) {}
          await _refreshStatuses();
        }
      }
      await ref.read(repositoryProvider).api.tokens.markPermissionsSeen();
      if (mounted) widget.onDone();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final allChecked = _items.every((i) => i.selected);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Container(decoration: const BoxDecoration(gradient: AppTheme.maroonGradient)),
          Opacity(
            opacity: 0.55,
            child: Image.asset('assets/images/floral.jpg', fit: BoxFit.cover),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'APP PERMISSIONS',
                    style: GoogleFonts.cinzel(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.lightGold,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Enable these permissions so you can upload invitations, pin ceremony locations, and receive updates.',
                    style: GoogleFonts.outfit(
                      color: AppTheme.palePine.withValues(alpha: 0.85),
                      fontSize: 13.5,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        setState(() {
                          final target = !allChecked;
                          for (final item in _items) {
                            item.selected = target;
                          }
                        });
                      },
                      child: Text(
                        allChecked ? 'Unselect All' : 'Select All',
                        style: GoogleFonts.outfit(color: AppTheme.lightGold, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView.separated(
                      itemCount: _items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = _items[index];
                        return InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () async {
                            setState(() => item.selected = !item.selected);
                            if (item.selected && !item.granted) {
                              await _requestItem(item);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppTheme.palePine,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: item.selected ? AppTheme.deepBurgundy : AppTheme.deepBurgundy.withValues(alpha: 0.2),
                                width: item.selected ? 1.4 : 1.0,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Checkbox(
                                  value: item.selected,
                                  activeColor: AppTheme.deepBurgundy,
                                  checkColor: AppTheme.palePine,
                                  onChanged: (v) async {
                                    setState(() => item.selected = v ?? false);
                                    if (item.selected && !item.granted) {
                                      await _requestItem(item);
                                    }
                                  },
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(item.icon, size: 18, color: AppTheme.deepBurgundy),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              item.title,
                                              style: GoogleFonts.outfit(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15,
                                                color: AppTheme.deepBurgundy,
                                              ),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: item.granted
                                                  ? const Color(0xFFD1FAE5)
                                                  : AppTheme.champagneCream,
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              item.granted
                                                  ? 'Enabled'
                                                  : (item.permanentlyDenied ? 'Settings' : 'Required'),
                                              style: GoogleFonts.outfit(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w600,
                                                color: item.granted ? const Color(0xFF065F46) : AppTheme.deepBurgundy,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        item.description,
                                        style: GoogleFonts.outfit(
                                          fontSize: 12.5,
                                          color: AppTheme.deepBurgundy.withValues(alpha: 0.72),
                                          height: 1.35,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.royalGold,
                      foregroundColor: AppTheme.deepBurgundy,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                    ),
                    onPressed: _busy ? null : _enableAndContinue,
                    child: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.deepBurgundy),
                          )
                        : Text(
                            'Enable & Continue',
                            style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
