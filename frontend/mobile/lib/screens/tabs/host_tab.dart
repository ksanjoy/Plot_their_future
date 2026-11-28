import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../../widgets/common.dart';
import '../../widgets/luxury_card.dart';
import '../live_stage_screen.dart';

class HostTab extends ConsumerWidget {
  final Microsite site;

  const HostTab({super.key, required this.site});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slug = site.wedding.slug;
    final role = site.role;
    return RefreshIndicator(
      color: AppTheme.crimsonMaroon,
      onRefresh: () async {
        if (adminRoles.contains(role)) ref.invalidate(dashboardProvider(slug));
        if (senderRoles.contains(role)) ref.invalidate(dispatchesProvider(slug));
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(children: [
            Expanded(
              child: ElevatedButton.icon(
                style: primaryButton(),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => LiveStageScreen(slug: slug))),
                icon: const Icon(Icons.tv),
                label: const Text('Stage screen'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(shape: const StadiumBorder(), padding: const EdgeInsets.symmetric(vertical: 14)),
                onPressed: () => openLink(context, '${AppConfig.webUrl}/admin/$slug'),
                icon: const Icon(Icons.open_in_new),
                label: const Text('Full console'),
              ),
            ),
          ]),
          if (adminRoles.contains(role)) ...[
            const SizedBox(height: 20),
            _DashboardCard(slug: slug),
            const SizedBox(height: 20),
            _RsvpsReceivedCard(slug: slug),
            const SizedBox(height: 20),
            _GiftsReceivedCard(slug: slug),
          ],
          if (senderRoles.contains(role)) ...[
            const SizedBox(height: 20),
            _DispatchCard(slug: slug, wedding: site.wedding),
          ],
        ],
      ),
    );
  }
}

class _DashboardCard extends ConsumerWidget {
  final String slug;

  const _DashboardCard({required this.slug});

  Widget _stat(String label, String value, [String? sub]) => Expanded(
        child: LuxuryCard(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label.toUpperCase(), style: GoogleFonts.outfit(fontSize: 10, letterSpacing: 1, fontWeight: FontWeight.bold, color: AppTheme.textMuted)),
            const SizedBox(height: 4),
            Text(value, style: GoogleFonts.playfairDisplay(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textDark)),
            if (sub != null) Text(sub, style: GoogleFonts.outfit(fontSize: 11, color: AppTheme.textMuted)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncView(
      value: ref.watch(dashboardProvider(slug)),
      onRetry: () => ref.invalidate(dashboardProvider(slug)),
      builder: (d) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SectionTitle('At a glance'),
        Row(children: [
          _stat('Home gifted', Formatters.percent(d.registry.progress), '${d.registry.fundedSft}/${d.registry.totalSft} sq.ft.'),
          const SizedBox(width: 8),
          _stat('In escrow', Formatters.inrCompact(d.creditedPaise), '${d.contributors} gifts'),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          _stat('Guests', '${d.guests}', '${d.responded} responded'),
          const SizedBox(width: 8),
          _stat('Attending', '${d.attending}', '${d.headcount} people'),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          _stat('Invites sent', '${d.sent}', d.failed > 0 ? '${d.failed} failed' : null),
          const SizedBox(width: 8),
          _stat('Available', Formatters.inrCompact(d.availablePaise), 'to settle'),
        ]),
      ]),
    );
  }
}

class _DispatchCard extends ConsumerStatefulWidget {
  final String slug;
  final Wedding wedding;

  const _DispatchCard({required this.slug, required this.wedding});

  @override
  ConsumerState<_DispatchCard> createState() => _DispatchCardState();
}

class _DispatchCardState extends ConsumerState<_DispatchCard> {
  final Set<String> _cohorts = {};
  final Set<String> _ceremonies = {};
  bool _includeRegistry = true;
  bool _onlyPending = false;
  int? _recipients;
  bool _sending = false;
  List<Json> _guests = const [];
  bool _loadingGuests = false;

  Map<String, dynamic> get _body => {
        if (_cohorts.isNotEmpty) 'cohorts': _cohorts.toList(),
        if (_ceremonies.isNotEmpty) 'ceremonyIds': _ceremonies.toList(),
        'includeRegistry': _includeRegistry,
        'onlyPendingRsvp': _onlyPending,
      };

  @override
  void initState() {
    super.initState();
    _preview();
    _loadGuests();
  }

  Future<void> _loadGuests() async {
    setState(() => _loadingGuests = true);
    try {
      final list = await ref.read(repositoryProvider).guests(widget.slug);
      if (mounted) setState(() => _guests = list);
    } catch (_) {
      // Ignore if role cannot list guests
    } finally {
      if (mounted) setState(() => _loadingGuests = false);
    }
  }

  Future<void> _preview() async {
    setState(() => _recipients = null);
    try {
      final n = await ref.read(repositoryProvider).dispatchPreview(widget.slug, _body);
      if (mounted) setState(() => _recipients = n);
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    }
  }

  String _ceremoniesText(List<Ceremony> allCeremonies, List<dynamic>? guestCeremonyIds) {
    final ids = (guestCeremonyIds ?? const []).map((e) => e.toString()).toSet();
    final list = ids.isEmpty ? allCeremonies : allCeremonies.where((c) => ids.contains(c.id)).toList();
    if (list.isEmpty) return '';
    final lines = list.map((c) {
      final when = Formatters.dateTime(c.startsAt);
      final loc = [c.venueName, if (c.venueAddress != null && c.venueAddress!.isNotEmpty) c.venueAddress].join(', ');
      final map = c.venueMapsUrl != null && c.venueMapsUrl!.isNotEmpty ? '\nMap: ${c.venueMapsUrl}' : '';
      return '• ${c.title}\n  $when\n  $loc$map';
    });
    return '\n\nCeremonies:\n${lines.join('\n\n')}';
  }

  String _invitationMessage(String guestName, String inviteLink, {List<dynamic>? guestCeremonyIds}) {
    final couple = widget.wedding.couple;
    final ceremonies = ref.read(ceremoniesProvider(widget.slug)).value ?? const <Ceremony>[];
    final ceremoniesBlock = _ceremoniesText(ceremonies, guestCeremonyIds);
    final cardUrl = AppConfig.resolveMediaUrl(widget.wedding.cardImageUrl);
    final coverUrl = AppConfig.resolveMediaUrl(widget.wedding.coverPhotoUrl);
    final extras = <String>[
      if (cardUrl != null) 'Invitation Card: $cardUrl',
      if (coverUrl != null) 'Cover Photo: $coverUrl',
    ];
    final extraBlock = extras.isEmpty ? '' : '\n\n${extras.join('\n')}';
    return 'Namaste $guestName! You are warmly invited to celebrate the wedding of $couple.$ceremoniesBlock\n\nOpen in App:\nplottheirfuture://w/${widget.slug}\n\nWeb Link:\n$inviteLink$extraBlock';
  }

  Future<XFile?> _downloadImageForShare(String url, String prefix) async {
    try {
      final cleanPath = Uri.parse(url).path.toLowerCase();
      final ext = cleanPath.endsWith('.png')
          ? 'png'
          : cleanPath.endsWith('.webp')
              ? 'webp'
              : 'jpg';
      final mime = ext == 'png'
          ? 'image/png'
          : ext == 'webp'
              ? 'image/webp'
              : 'image/jpeg';
      final tmp = Directory.systemTemp;
      final file = File('${tmp.path}/${prefix}_${widget.slug}.$ext');
      await Dio().download(
        url,
        file.path,
        options: Options(headers: const {'ngrok-skip-browser-warning': 'true'}),
      );
      return XFile(file.path, mimeType: mime);
    } catch (_) {
      return null;
    }
  }

  Future<void> _shareWithCoverToAll() async {
    final couple = widget.wedding.couple;
    final publicLink = '${AppConfig.webUrl}/w/${widget.slug}';
    final cardUrl = AppConfig.resolveMediaUrl(widget.wedding.cardImageUrl);
    final coverUrl = AppConfig.resolveMediaUrl(widget.wedding.coverPhotoUrl);

    final ceremonies = ref.read(ceremoniesProvider(widget.slug)).value ?? const <Ceremony>[];
    final ceremoniesBlock = _ceremoniesText(ceremonies, _ceremonies.isEmpty ? null : _ceremonies.toList());

    final lines = <String>[
      'Namaste! You are warmly invited to celebrate the wedding of $couple.$ceremoniesBlock',
      '',
      'Open in App:',
      'plottheirfuture://w/${widget.slug}',
      '',
      'Web Link:',
      publicLink,
      if (cardUrl != null) ...['', 'Invitation Card:', cardUrl],
    ];
    final text = lines.join('\n');

    final files = <XFile>[];
    if (coverUrl != null) {
      final f = await _downloadImageForShare(coverUrl, 'cover');
      if (f != null) files.add(f);
    }
    if (cardUrl != null && !cardUrl.toLowerCase().endsWith('.pdf') && cardUrl != coverUrl) {
      final f = await _downloadImageForShare(cardUrl, 'card');
      if (f != null) files.add(f);
    }

    if (files.isNotEmpty) {
      await SharePlus.instance.share(ShareParams(files: files, text: text, subject: '$couple Wedding Invitation'));
      return;
    }
    await SharePlus.instance.share(ShareParams(text: text, subject: '$couple Wedding Invitation'));
  }

  Future<bool> _sendViaMyWhatsApp(Json guest) async {
    final phone = (guest['phone'] as String? ?? '').replaceAll(RegExp(r'\D'), '');
    if (phone.isEmpty) return false;
    final guestName = guest['guestName'] as String? ?? 'Friend';
    final inviteLink = guest['inviteLink'] as String? ?? '${AppConfig.webUrl}/w/${widget.slug}';
    final msg = _invitationMessage(
      guestName,
      inviteLink,
      guestCeremonyIds: (guest['ceremonyIds'] as List?) ?? (_ceremonies.isEmpty ? null : _ceremonies.toList()),
    );
    final encoded = Uri.encodeComponent(msg);

    final waScheme = Uri.parse('whatsapp://send?phone=$phone&text=$encoded');
    if (await canLaunchUrl(waScheme)) {
      if (await launchUrl(waScheme, mode: LaunchMode.externalApplication)) return true;
    }
    final waWeb = Uri.parse('https://wa.me/$phone?text=$encoded');
    if (await launchUrl(waWeb, mode: LaunchMode.externalApplication)) return true;

    if (mounted) showSnack(context, 'Could not open WhatsApp on this device.', error: true);
    return false;
  }

  Future<void> _send() async {
    final visibleGuests = _cohorts.isEmpty
        ? _guests
        : _guests.where((g) => _cohorts.contains(g['cohort'] as String? ?? 'FAMILY')).toList();
    if (visibleGuests.isEmpty) {
      showSnack(context, 'Add or import guests first.', error: true);
      return;
    }

    final sentIds = <String>{};
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.palePine,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => DraggableScrollableSheet(
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.92,
          expand: false,
          builder: (_, scrollCtrl) => Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: AppTheme.deepBurgundy.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 12),
                Text('Send via Your WhatsApp', style: GoogleFonts.cinzel(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy)),
                const SizedBox(height: 6),
                ElevatedButton.icon(
                  style: primaryButton(),
                  onPressed: _shareWithCoverToAll,
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: const Text('Share Cover Photo & Invite to All'),
                ),
                const SizedBox(height: 6),
                Text(
                  'Pick WhatsApp in the share menu to select multiple contacts or groups at once with your cover photo, or send personalised links below:',
                  style: GoogleFonts.outfit(fontSize: 12, color: AppTheme.deepBurgundy.withValues(alpha: 0.75)),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.separated(
                    controller: scrollCtrl,
                    itemCount: visibleGuests.length,
                    separatorBuilder: (_, __) => Divider(height: 1, color: AppTheme.deepBurgundy.withValues(alpha: 0.1)),
                    itemBuilder: (_, i) {
                      final g = visibleGuests[i];
                      final gid = (g['id'] as String?) ?? '${g['phone']}';
                      final done = sentIds.contains(gid);
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(g['guestName'] as String? ?? 'Guest', style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: AppTheme.deepBurgundy)),
                        subtitle: Text(g['phone'] as String? ?? '', style: GoogleFonts.outfit(fontSize: 12, color: AppTheme.deepBurgundy.withValues(alpha: 0.7))),
                        trailing: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: done ? const Color(0xFF15803D) : AppTheme.deepBurgundy,
                            foregroundColor: AppTheme.palePine,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            shape: const StadiumBorder(),
                          ),
                          onPressed: () async {
                            final ok = await _sendViaMyWhatsApp(g);
                            if (ok) setModalState(() => sentIds.add(gid));
                          },
                          icon: Icon(done ? Icons.check_rounded : Icons.send_rounded, size: 15),
                          label: Text(done ? 'Opened' : 'Send', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Done'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _importContacts() async {
    final granted = await FlutterContacts.requestPermission(readonly: true);
    if (!granted) {
      if (mounted) showSnack(context, 'Contacts permission is required to import guests.', error: true);
      return;
    }
    final contacts = await FlutterContacts.getContacts(withProperties: true);
    final withPhones = contacts.where((c) => c.phones.isNotEmpty).toList();
    if (!mounted) return;
    if (withPhones.isEmpty) {
      showSnack(context, 'No contacts with phone numbers found.', error: true);
      return;
    }

    final selectedIds = <String>{};
    String cohort = 'FAMILY';
    final selectedCeremonies = Set<String>.from(_ceremonies);
    final ceremonies = ref.read(ceremoniesProvider(widget.slug)).value ?? const <Ceremony>[];
    String search = '';
    bool importing = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.palePine,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final q = search.trim().toLowerCase();
          final filtered = q.isEmpty
              ? withPhones
              : withPhones.where((c) => c.displayName.toLowerCase().contains(q) || c.phones.first.number.contains(q)).toList();

          return DraggableScrollableSheet(
            initialChildSize: 0.85,
            minChildSize: 0.55,
            maxChildSize: 0.95,
            expand: false,
            builder: (_, scrollCtrl) => Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: AppTheme.deepBurgundy.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Text('Import Contacts', style: GoogleFonts.cinzel(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy)),
                      const Spacer(),
                      Text('${selectedIds.length} selected', style: GoogleFonts.outfit(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppTheme.deepBurgundy)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    style: GoogleFonts.outfit(color: AppTheme.deepBurgundy, fontSize: 14),
                    onChanged: (v) => setModalState(() => search = v),
                    decoration: InputDecoration(
                      hintText: 'Search contacts by name or number…',
                      hintStyle: GoogleFonts.outfit(color: AppTheme.deepBurgundy.withValues(alpha: 0.5)),
                      prefixIcon: const Icon(Icons.search, size: 20, color: AppTheme.deepBurgundy),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppTheme.deepBurgundy.withValues(alpha: 0.2))),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: cohortLabels.entries.map((e) {
                        final active = cohort == e.key;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(e.value, style: GoogleFonts.outfit(fontSize: 12, color: active ? AppTheme.palePine : AppTheme.deepBurgundy)),
                            selected: active,
                            selectedColor: AppTheme.deepBurgundy,
                            backgroundColor: Colors.white,
                            onSelected: (_) => setModalState(() => cohort = e.key),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (ceremonies.isNotEmpty) ...[
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: ceremonies.map((c) {
                          final active = selectedCeremonies.contains(c.id);
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: FilterChip(
                              label: Text(c.title, style: GoogleFonts.outfit(fontSize: 12, color: active ? AppTheme.palePine : AppTheme.deepBurgundy)),
                              selected: active,
                              selectedColor: AppTheme.deepBurgundy,
                              backgroundColor: Colors.white,
                              onSelected: (v) => setModalState(() {
                                if (v) {
                                  selectedCeremonies.add(c.id);
                                } else {
                                  selectedCeremonies.remove(c.id);
                                }
                              }),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],
                  Expanded(
                    child: ListView.separated(
                      controller: scrollCtrl,
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => Divider(height: 1, color: AppTheme.deepBurgundy.withValues(alpha: 0.08)),
                      itemBuilder: (_, i) {
                        final c = filtered[i];
                        final checked = selectedIds.contains(c.id);
                        return CheckboxListTile(
                          value: checked,
                          activeColor: AppTheme.deepBurgundy,
                          checkColor: AppTheme.palePine,
                          onChanged: (v) => setModalState(() {
                            if (v == true) {
                              selectedIds.add(c.id);
                            } else {
                              selectedIds.remove(c.id);
                            }
                          }),
                          title: Text(c.displayName, style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: AppTheme.deepBurgundy)),
                          subtitle: Text(c.phones.first.number, style: GoogleFonts.outfit(fontSize: 12, color: AppTheme.deepBurgundy.withValues(alpha: 0.7))),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    style: primaryButton(),
                    onPressed: importing || selectedIds.isEmpty
                        ? null
                        : () async {
                            setModalState(() => importing = true);
                            int added = 0;
                            String? lastErr;
                            final repo = ref.read(repositoryProvider);
                            for (final c in withPhones.where((x) => selectedIds.contains(x.id))) {
                              try {
                                await repo.addGuest(
                                  widget.slug,
                                  name: c.displayName,
                                  phone: c.phones.first.number,
                                  cohort: cohort,
                                  ceremonyIds: selectedCeremonies.isEmpty ? ceremonies.map((e) => e.id).toList() : selectedCeremonies.toList(),
                                );
                                added++;
                              } catch (e) {
                                lastErr = errorText(e);
                              }
                            }
                            if (ctx.mounted) Navigator.of(ctx).pop();
                            if (mounted) {
                              if (added > 0) {
                                showSnack(context, 'Imported $added contact(s) to guest list.');
                                ref.invalidate(dashboardProvider(widget.slug));
                                _preview();
                                _loadGuests();
                              } else if (lastErr != null) {
                                showSnack(context, lastErr, error: true);
                              }
                            }
                          },
                    child: importing
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.palePine))
                        : Text('Import ${selectedIds.length} Guest(s)'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _addManualGuest() async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    String cohort = _cohorts.length == 1 ? _cohorts.first : 'FAMILY';
    final selectedCeremonies = Set<String>.from(_ceremonies);
    final ceremonies = ref.read(ceremoniesProvider(widget.slug)).value ?? const <Ceremony>[];
    bool saving = false;
    String? modalErr;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.palePine,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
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
              const SizedBox(height: 12),
              Text('Add Guest Manually', style: GoogleFonts.cinzel(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy)),
              const SizedBox(height: 14),
              TextField(
                controller: nameCtrl,
                textCapitalization: TextCapitalization.words,
                style: GoogleFonts.outfit(color: AppTheme.deepBurgundy),
                decoration: InputDecoration(
                  labelText: 'Guest Name *',
                  prefixIcon: const Icon(Icons.person_outline, color: AppTheme.deepBurgundy, size: 19),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                style: GoogleFonts.outfit(color: AppTheme.deepBurgundy),
                decoration: InputDecoration(
                  labelText: 'Mobile Number * (e.g. +91 98765 43210)',
                  prefixIcon: const Icon(Icons.phone_outlined, color: AppTheme.deepBurgundy, size: 19),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: cohortLabels.entries.map((e) {
                  final active = cohort == e.key;
                  return ChoiceChip(
                    label: Text(e.value, style: GoogleFonts.outfit(fontSize: 12, color: active ? AppTheme.palePine : AppTheme.deepBurgundy)),
                    selected: active,
                    selectedColor: AppTheme.deepBurgundy,
                    backgroundColor: Colors.white,
                    onSelected: (_) => setModalState(() => cohort = e.key),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              if (ceremonies.isNotEmpty) ...[
                Text('Ceremonies invited to (none = all)', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.deepBurgundy)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: ceremonies.map((c) {
                    final active = selectedCeremonies.contains(c.id);
                    return FilterChip(
                      label: Text(c.title, style: GoogleFonts.outfit(fontSize: 12, color: active ? AppTheme.palePine : AppTheme.deepBurgundy)),
                      selected: active,
                      selectedColor: AppTheme.deepBurgundy,
                      backgroundColor: Colors.white,
                      onSelected: (v) => setModalState(() {
                        if (v) {
                          selectedCeremonies.add(c.id);
                        } else {
                          selectedCeremonies.remove(c.id);
                        }
                      }),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
              ],
              if (modalErr != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(modalErr!, style: GoogleFonts.outfit(color: const Color(0xFF9B1C1C), fontSize: 12.5)),
                ),
              const SizedBox(height: 16),
              ElevatedButton(
                style: primaryButton(),
                onPressed: saving
                    ? null
                    : () async {
                        if (nameCtrl.text.trim().isEmpty || phoneCtrl.text.trim().length < 6) {
                          setModalState(() => modalErr = 'Enter a valid name and mobile number.');
                          return;
                        }
                        setModalState(() {
                          saving = true;
                          modalErr = null;
                        });
                        try {
                          await ref.read(repositoryProvider).addGuest(
                                widget.slug,
                                name: nameCtrl.text.trim(),
                                phone: phoneCtrl.text.trim(),
                                cohort: cohort,
                                ceremonyIds: selectedCeremonies.isEmpty ? ceremonies.map((e) => e.id).toList() : selectedCeremonies.toList(),
                              );
                          if (ctx.mounted) Navigator.of(ctx).pop();
                          if (mounted) {
                            showSnack(context, 'Guest added to list.');
                            ref.invalidate(dashboardProvider(widget.slug));
                            _preview();
                            _loadGuests();
                          }
                        } catch (e) {
                          setModalState(() {
                            saving = false;
                            modalErr = errorText(e);
                          });
                        }
                      },
                child: saving
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.palePine))
                    : const Text('Add Guest'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ceremonies = ref.watch(ceremoniesProvider(widget.slug)).value ?? const [];
    final history = ref.watch(dispatchesProvider(widget.slug));
    final visibleGuests = _cohorts.isEmpty
        ? _guests
        : _guests.where((g) => _cohorts.contains(g['cohort'] as String? ?? 'FAMILY')).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SectionTitle('WhatsApp invitations', subtitle: 'Each guest gets a private, personalised link'),
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.deepBurgundy,
                side: BorderSide(color: AppTheme.deepBurgundy.withValues(alpha: 0.5)),
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
              onPressed: _importContacts,
              icon: const Icon(Icons.contacts_outlined, size: 16),
              label: Text('Import Contacts', style: GoogleFonts.outfit(fontSize: 12.5, fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.deepBurgundy,
                side: BorderSide(color: AppTheme.deepBurgundy.withValues(alpha: 0.5)),
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
              onPressed: _addManualGuest,
              icon: const Icon(Icons.person_add_alt_1_outlined, size: 16),
              label: Text('Add Manually', style: GoogleFonts.outfit(fontSize: 12.5, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      LuxuryCard(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Cohorts (none = everyone)', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textMuted)),
          Wrap(spacing: 6, children: [
            for (final e in cohortLabels.entries)
              FilterChip(
                label: Text(e.value),
                selected: _cohorts.contains(e.key),
                selectedColor: AppTheme.lightGold,
                onSelected: (v) {
                  setState(() => v ? _cohorts.add(e.key) : _cohorts.remove(e.key));
                  _preview();
                },
              ),
          ]),
          if (ceremonies.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Invited to (none = any)', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textMuted)),
            Wrap(spacing: 6, children: [
              for (final c in ceremonies)
                FilterChip(
                  label: Text(c.title),
                  selected: _ceremonies.contains(c.id),
                  selectedColor: AppTheme.lightGold,
                  onSelected: (v) {
                    setState(() => v ? _ceremonies.add(c.id) : _ceremonies.remove(c.id));
                    _preview();
                  },
                ),
            ]),
          ],
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: AppTheme.palePine,
            activeTrackColor: AppTheme.deepBurgundy,
            inactiveThumbColor: AppTheme.deepBurgundy,
            inactiveTrackColor: AppTheme.champagneCream,
            title: Text('Mention the home gift registry', style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w500, color: AppTheme.deepBurgundy)),
            value: _includeRegistry,
            onChanged: (v) {
              setState(() => _includeRegistry = v);
              _preview();
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: AppTheme.palePine,
            activeTrackColor: AppTheme.deepBurgundy,
            inactiveThumbColor: AppTheme.deepBurgundy,
            inactiveTrackColor: AppTheme.champagneCream,
            title: Text('Only guests who haven\'t replied', style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w500, color: AppTheme.deepBurgundy)),
            value: _onlyPending,
            onChanged: (v) {
              setState(() => _onlyPending = v);
              _preview();
            },
          ),
          const SizedBox(height: 8),
          ElevatedButton.icon(
            style: primaryButton(),
            onPressed: _sending || (_recipients ?? 0) == 0 ? null : _send,
            icon: const Icon(Icons.send),
            label: Text(_recipients == null ? 'Counting…' : 'Send to $_recipients guests'),
          ),
        ]),
      ),
      const SizedBox(height: 12),
      LuxuryCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Guest List (${visibleGuests.length})',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.deepBurgundy),
                ),
                const Spacer(),
                if (_loadingGuests)
                  const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.deepBurgundy)),
              ],
            ),
            const SizedBox(height: 8),
            if (visibleGuests.isEmpty)
              Text(
                _cohorts.isEmpty ? 'No guests added yet. Import contacts or add manually above.' : 'No guests in the selected cohort(s).',
                style: GoogleFonts.outfit(fontSize: 12.5, color: AppTheme.deepBurgundy.withValues(alpha: 0.65)),
              )
            else
              ...visibleGuests.take(15).map((g) {
                final cKey = g['cohort'] as String? ?? 'FAMILY';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(g['guestName'] as String? ?? 'Guest', style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 13.5, color: AppTheme.deepBurgundy)),
                            Text(g['phone'] as String? ?? '', style: GoogleFonts.outfit(fontSize: 11.5, color: AppTheme.deepBurgundy.withValues(alpha: 0.7))),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: AppTheme.champagneCream, borderRadius: BorderRadius.circular(10)),
                        child: Text(cohortLabels[cKey] ?? cKey, style: GoogleFonts.outfit(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppTheme.deepBurgundy)),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip: 'Send via WhatsApp',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _sendViaMyWhatsApp(g),
                        icon: const Icon(Icons.send_rounded, size: 18, color: Color(0xFF15803D)),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
      const SizedBox(height: 12),
      AsyncView(
        value: history,
        builder: (list) => Column(
          children: list
              .map((d) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.history, color: AppTheme.crimsonMaroon),
                    title: Text(Formatters.dateTime(d.createdAt), style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
                    subtitle: Text('${d.sent}/${d.total} sent • ${d.queued} queued • ${d.failed} failed${d.cohorts.isEmpty ? '' : '\n${d.cohorts.map((c) => cohortLabels[c] ?? c).join(', ')}'}'),
                  ))
              .toList(),
        ),
      ),
    ]);
  }
}


class _GiftsReceivedCard extends ConsumerWidget {
  final String slug;

  const _GiftsReceivedCard({required this.slug});

  Widget _giftRow(Json g) {
    final donor = (g['anonymous'] == true) ? 'Anonymous' : (g['donorName'] as String? ?? 'Guest');
    final rel = g['relationship'] as String?;
    final room = g['roomName'] as String? ?? g['roomKey'] as String? ?? '';
    final sft = g['sftCount'] ?? g['units'] ?? 0;
    final amountPaise = (g['amountPaise'] as num?)?.toInt() ?? 0;
    final status = g['status'] as String? ?? '';
    final blessing = g['blessing'] as String?;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.card_giftcard_rounded, color: AppTheme.deepBurgundy, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$donor${rel != null && rel.isNotEmpty ? ' ($rel)' : ''}',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13.5, color: AppTheme.deepBurgundy),
                ),
                Text(
                  '$sft sq.ft.${room.isNotEmpty ? ' in $room' : ''} • ${Formatters.inr(amountPaise)} • $status',
                  style: GoogleFonts.outfit(fontSize: 12, color: AppTheme.deepBurgundy.withValues(alpha: 0.75)),
                ),
                if (blessing != null && blessing.isNotEmpty)
                  Text(
                    '“$blessing”',
                    style: GoogleFonts.playfairDisplay(fontSize: 12, fontStyle: FontStyle.italic, color: AppTheme.deepBurgundy),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAll(BuildContext context, List<Json> items) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.palePine,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        expand: false,
        builder: (_, ctrl) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('All Gifts (${items.length})', style: GoogleFonts.cinzel(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy)),
              const SizedBox(height: 12),
              Expanded(
                child: ListView(controller: ctrl, children: items.map(_giftRow).toList()),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<List<Json>>(
      future: ref.read(repositoryProvider).weddingContributions(slug),
      builder: (context, snap) {
        final items = snap.data ?? const [];
        final preview = items.take(2).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: SectionTitle('Who gifted (${items.length})', subtitle: 'Contributions received for your future home')),
                if (items.isNotEmpty)
                  TextButton(
                    onPressed: () => _showAll(context, items),
                    child: Text('View all', style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: AppTheme.deepBurgundy)),
                  ),
              ],
            ),
            LuxuryCard(
              padding: const EdgeInsets.all(14),
              child: snap.connectionState == ConnectionState.waiting
                  ? const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(color: AppTheme.deepBurgundy)))
                  : items.isEmpty
                      ? Text(
                          'No gifts received yet.',
                          style: GoogleFonts.outfit(fontSize: 13, color: AppTheme.deepBurgundy.withValues(alpha: 0.7)),
                        )
                      : Column(children: preview.map(_giftRow).toList()),
            ),
          ],
        );
      },
    );
  }
}

class _RsvpsReceivedCard extends ConsumerWidget {
  final String slug;

  const _RsvpsReceivedCard({required this.slug});

  Widget _rsvpRow(Json r) {
    final inv = r['invitation'] as Map<String, dynamic>?;
    final name = (inv?['guestName'] as String?) ?? (r['guestName'] as String?) ?? 'Guest';
    final phone = (inv?['phone'] as String?) ?? (r['phone'] as String?);
    final status = r['status'] as String? ?? 'PENDING';
    final adults = (r['adults'] as num?)?.toInt() ?? 0;
    final children = (r['children'] as num?)?.toInt() ?? 0;
    final infants = (r['infants'] as num?)?.toInt() ?? 0;
    final food = r['foodPreference'] as String?;
    final allergies = r['allergies'] as String?;
    final arrival = r['arrivalMode'] as String?;
    final note = r['note'] as String?;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.how_to_reg_rounded, color: AppTheme.deepBurgundy, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13.5, color: AppTheme.deepBurgundy),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: status == 'ATTENDING' ? const Color(0xFFD1FAE5) : AppTheme.champagneCream,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        status,
                        style: GoogleFonts.outfit(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: status == 'ATTENDING' ? const Color(0xFF065F46) : AppTheme.deepBurgundy,
                        ),
                      ),
                    ),
                  ],
                ),
                if (phone != null && phone.isNotEmpty)
                  Text(phone, style: GoogleFonts.outfit(fontSize: 11.5, color: AppTheme.deepBurgundy.withValues(alpha: 0.7))),
                if (status != 'DECLINED')
                  Text(
                    'Party: $adults adults${children > 0 ? ', $children children' : ''}${infants > 0 ? ', $infants infants' : ''}${food != null ? ' • $food' : ''}${arrival != null ? ' • By $arrival' : ''}',
                    style: GoogleFonts.outfit(fontSize: 12, color: AppTheme.deepBurgundy.withValues(alpha: 0.8)),
                  ),
                if (allergies != null && allergies.isNotEmpty)
                  Text('Allergies: $allergies', style: GoogleFonts.outfit(fontSize: 11.5, color: AppTheme.deepBurgundy.withValues(alpha: 0.7))),
                if (note != null && note.isNotEmpty)
                  Text('“$note”', style: GoogleFonts.playfairDisplay(fontSize: 12, fontStyle: FontStyle.italic, color: AppTheme.deepBurgundy)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAll(BuildContext context, List<Json> items) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.palePine,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        expand: false,
        builder: (_, ctrl) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('All RSVPs (${items.length})', style: GoogleFonts.cinzel(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy)),
              const SizedBox(height: 12),
              Expanded(
                child: ListView(controller: ctrl, children: items.map(_rsvpRow).toList()),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<List<Json>>(
      future: ref.read(repositoryProvider).rsvps(slug),
      builder: (context, snap) {
        final items = snap.data ?? const [];
        final preview = items.take(2).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: SectionTitle('RSVPs Received (${items.length})', subtitle: 'Guest responses and preferences')),
                if (items.isNotEmpty)
                  TextButton(
                    onPressed: () => _showAll(context, items),
                    child: Text('View all', style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: AppTheme.deepBurgundy)),
                  ),
              ],
            ),
            LuxuryCard(
              padding: const EdgeInsets.all(14),
              child: snap.connectionState == ConnectionState.waiting
                  ? const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(color: AppTheme.deepBurgundy)))
                  : items.isEmpty
                      ? Text(
                          'No RSVPs received yet.',
                          style: GoogleFonts.outfit(fontSize: 13, color: AppTheme.deepBurgundy.withValues(alpha: 0.7)),
                        )
                      : Column(children: preview.map(_rsvpRow).toList()),
            ),
          ],
        );
      },
    );
  }
}
