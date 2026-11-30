import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../data/models.dart';
import '../state/providers.dart';
import 'common.dart';
import 'voluntary_gifting_disclaimer.dart';

const _relationships = ['Family', 'Cousin', 'Uncle / Aunt', 'Friend', 'Colleague', 'Neighbour', 'Family friend'];

Future<void> showGiftSheet(BuildContext context, {required Microsite site, required RegistryState registry, String? roomKey}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppTheme.ivoryBackground,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.9,
      maxChildSize: 0.95,
      builder: (_, controller) => _GiftForm(site: site, registry: registry, initialRoom: roomKey, controller: controller),
    ),
  );
}

class _GiftForm extends ConsumerStatefulWidget {
  final Microsite site;
  final RegistryState registry;
  final String? initialRoom;
  final ScrollController controller;

  const _GiftForm({required this.site, required this.registry, this.initialRoom, required this.controller});

  @override
  ConsumerState<_GiftForm> createState() => _GiftFormState();
}

class _GiftFormState extends ConsumerState<_GiftForm> {
  late String? _roomKey;
  late int _units;
  String _mode = 'SQFT';
  bool _hideAmount = false;
  final _custom = TextEditingController();
  final _rupees = TextEditingController();
  late final TextEditingController _name;
  final _blessing = TextEditingController();
  String? _relationship;
  bool _anonymous = false;
  bool _acceptedDisclaimer = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final open = widget.registry.rooms.where((r) => r.openSft > 0);
    _roomKey = widget.initialRoom ?? (open.isEmpty ? null : open.first.key);
    final tiers = widget.registry.summary.presetTiers;
    _units = tiers.isEmpty ? 1 : tiers.first;
    _name = TextEditingController(text: widget.site.invitation?.guestName ?? '');
  }

  @override
  void dispose() {
    _custom.dispose();
    _rupees.dispose();
    _name.dispose();
    _blessing.dispose();
    super.dispose();
  }

  int get _selectedUnits => _mode == 'AMOUNT' ? 0 : (_custom.text.isNotEmpty ? (int.tryParse(_custom.text) ?? 0) : _units);

  int get _amountPaise {
    final summary = widget.registry.summary;
    if (_mode == 'AMOUNT') return (int.tryParse(_rupees.text) ?? 0) * 100;
    if (_mode == 'BRICK') return _selectedUnits * summary.brickPrice;
    return _selectedUnits * summary.ratePerSftPaise;
  }

  Future<void> _submit() async {
    final roomKey = _roomKey;
    if (roomKey == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final c = await ref.read(repositoryProvider).lockTiles(
            slug: widget.site.wedding.slug,
            roomKey: roomKey,
            units: _selectedUnits,
            mode: _mode,
            amountPaise: _mode == 'AMOUNT' ? _amountPaise : null,
            hideAmount: _hideAmount,
            donorName: _name.text.trim(),
            relationship: _relationship,
            blessing: _blessing.text.trim(),
            anonymous: _anonymous,
            refLead: widget.site.invitation?.refLead,
          );
      ref.invalidate(registryProvider(widget.site.wedding.slug));
      ref.invalidate(myGiftsProvider(widget.site.wedding.slug));
      if (!mounted) return;
      final container = ProviderScope.containerOf(context);
      final rootCtx = Navigator.of(context).context;
      Navigator.of(context).pop();
      final url = c.links.checkoutUrl;
      final token = url != null ? Uri.tryParse(url)?.queryParameters['t'] : null;
      if (token != null && token.isNotEmpty) {
        await _showDummyPaymentGateway(
          rootCtx,
          container: container,
          slug: widget.site.wedding.slug,
          contributionId: c.id,
          token: token,
          amountPaise: c.amountPaise,
          donorName: _name.text.trim(),
        );
      } else if (url != null) {
        showSnack(rootCtx, 'Square feet reserved. Complete the payment in your browser.');
        await openLink(rootCtx, url);
      }
    } catch (e) {
      setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reg = widget.registry;
    final rate = reg.summary.ratePerSftPaise;
    final room = reg.rooms.where((r) => r.key == _roomKey).firstOrNull;
    final units = _selectedUnits;
    final capacity = _mode == 'BRICK' ? (room?.openSft ?? 0) * reg.summary.brickRatio : (room?.openSft ?? 0);
    final over = _mode == 'AMOUNT' ? _amountPaise < 100 : (room == null || units > capacity || units < 1);
    final label = GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textMuted, letterSpacing: 0.8);

    if (reg.rooms.every((r) => r.openSft <= 0)) {
      return Center(child: Padding(padding: const EdgeInsets.all(32), child: Text('Every square foot has been gifted. Thank you for your love!', textAlign: TextAlign.center, style: GoogleFonts.playfairDisplay(fontSize: 18, color: AppTheme.crimsonMaroon))));
    }

    return ListView(
      controller: widget.controller,
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      children: [
        Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppTheme.deepBurgundy.withValues(alpha: 0.26), borderRadius: BorderRadius.circular(4)))),
        const SizedBox(height: 12),
        Text('Gift square feet', style: GoogleFonts.cinzel(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.crimsonMaroon)),
        const SizedBox(height: 16),
        Text('1. CHOOSE A ROOM', style: label),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final r in reg.rooms)
            ChoiceChip(
              avatar: Icon(roomIcon(r.icon), size: 16, color: _roomKey == r.key ? AppTheme.palePine : AppTheme.crimsonMaroon),
              label: Text('${r.name} • ${r.openSft} open'),
              selected: _roomKey == r.key,
              selectedColor: AppTheme.crimsonMaroon,
              labelStyle: GoogleFonts.outfit(color: _roomKey == r.key ? AppTheme.palePine : AppTheme.textDark, fontSize: 12),
              onSelected: r.openSft > 0 ? (_) => setState(() => _roomKey = r.key) : null,
            ),
        ]),
        const SizedBox(height: 16),
        Text('2. SQUARE FEET, BRICKS, OR AN AMOUNT', style: label),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'SQFT', label: Text('Sq.ft.')),
            ButtonSegment(value: 'BRICK', label: Text('Bricks')),
            ButtonSegment(value: 'AMOUNT', label: Text('Amount')),
          ],
          selected: {_mode},
          onSelectionChanged: (s) => setState(() => _mode = s.first),
        ),
        const SizedBox(height: 8),
        if (_mode == 'AMOUNT')
          TextField(
            controller: _rupees,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Amount in rupees'),
            onChanged: (_) => setState(() {}),
          )
        else ...[
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final t in reg.summary.presetTiers)
              ChoiceChip(
                label: Text(_mode == 'BRICK' ? '$t bricks • ${Formatters.inr(t * reg.summary.brickPrice)}' : '$t sq.ft. • ${Formatters.inr(t * rate)}'),
                selected: _custom.text.isEmpty && _units == t,
                selectedColor: AppTheme.lightGold,
                onSelected: (_) => setState(() {
                  _units = t;
                  _custom.clear();
                }),
              ),
          ]),
          const SizedBox(height: 8),
          TextField(
            controller: _custom,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: _mode == 'BRICK' ? 'Or enter a brick count' : 'Or enter custom sq.ft.'),
            onChanged: (_) => setState(() {}),
          ),
        ],
        if (over && room != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Only ${room.openSft} sq.ft. are still open in the ${room.name}.', style: GoogleFonts.outfit(color: AppTheme.crimsonMaroon, fontSize: 12))),
        const SizedBox(height: 16),
        TextField(controller: _name, maxLength: 80, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Your name on the gift', counterText: '')),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _relationship,
          decoration: const InputDecoration(labelText: 'Relationship to the couple'),
          items: _relationships.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
          onChanged: (v) => setState(() => _relationship = v),
        ),
        const SizedBox(height: 12),
        TextField(controller: _blessing, maxLines: 3, maxLength: 500, decoration: const InputDecoration(labelText: 'Your blessing (optional)')),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          activeThumbColor: AppTheme.crimsonMaroon,
          title: const Text('Gift anonymously'),
          subtitle: const Text('Shown as "A Well-Wisher" on the wall'),
          value: _anonymous,
          onChanged: (v) => setState(() => _anonymous = v),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          activeThumbColor: AppTheme.crimsonMaroon,
          title: const Text('Hide the amount from other guests'),
          subtitle: const Text('The couple can still see it'),
          value: _hideAmount,
          onChanged: (v) => setState(() => _hideAmount = v),
        ),
        const SizedBox(height: 8),
        const VoluntaryGiftingDisclaimerCard(compact: true),
        const SizedBox(height: 8),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          activeColor: AppTheme.deepBurgundy,
          checkColor: AppTheme.palePine,
          value: _acceptedDisclaimer,
          onChanged: (v) => setState(() => _acceptedDisclaimer = v ?? false),
          title: Text(
            'I acknowledge this Registry Notice & Voluntary Gifting Disclaimer (100% voluntary, RBI-regulated escrow, Section 56(2)(x) tax-exempt).',
            style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.deepBurgundy),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(gradient: AppTheme.maroonGradient, borderRadius: BorderRadius.circular(18)),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('YOUR GIFT', style: GoogleFonts.outfit(fontSize: 11, letterSpacing: 2, color: AppTheme.lightGold)),
                Text(Formatters.inr(_amountPaise), style: GoogleFonts.cinzel(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.palePine)),
                Text('${_mode == 'AMOUNT' ? 'Custom amount' : _mode == 'BRICK' ? '$units bricks' : '$units sq.ft.'} • held ${(reg.summary.holdTtlSec / 60).round()} min while you pay', style: GoogleFonts.outfit(fontSize: 11, color: AppTheme.palePine)),
              ]),
            ),
            ElevatedButton(
              style: primaryButton(gold: true),
              onPressed: _busy || over || !_acceptedDisclaimer || (!_anonymous && _name.text.trim().isEmpty) ? null : _submit,
              child: Text(_busy ? 'Reserving…' : 'Reserve & pay'),
            ),
          ]),
        ),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: GoogleFonts.outfit(color: AppTheme.crimsonMaroon))),
      ],
    );
  }
}


Future<void> _showDummyPaymentGateway(
  BuildContext context, {
  required ProviderContainer container,
  required String slug,
  required String contributionId,
  required String token,
  required int amountPaise,
  required String donorName,
}) async {
  String method = 'UPI';
  bool paying = false;
  String? payErr;

  await showModalBottomSheet<void>(
    context: context,
    isDismissible: false,
    backgroundColor: AppTheme.palePine,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Dummy Payment Gateway', style: GoogleFonts.cinzel(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy)),
            const SizedBox(height: 4),
            Text(
              'Test checkout for ${donorName.isEmpty ? 'Guest' : donorName}',
              style: GoogleFonts.outfit(fontSize: 12.5, color: AppTheme.deepBurgundy.withValues(alpha: 0.72)),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  Text('Amount Payable', style: GoogleFonts.outfit(fontSize: 13.5, color: AppTheme.deepBurgundy)),
                  const Spacer(),
                  Text(Formatters.inr(amountPaise), style: GoogleFonts.cinzel(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: ['UPI', 'Card', 'NetBanking'].map((m) {
                final active = method == m;
                return ChoiceChip(
                  label: Text(m, style: GoogleFonts.outfit(fontSize: 12.5, color: active ? AppTheme.palePine : AppTheme.deepBurgundy)),
                  selected: active,
                  selectedColor: AppTheme.deepBurgundy,
                  backgroundColor: Colors.white,
                  onSelected: (_) => setModalState(() => method = m),
                );
              }).toList(),
            ),
            if (payErr != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(payErr!, style: GoogleFonts.outfit(color: const Color(0xFF9B1C1C), fontSize: 12.5)),
              ),
            const SizedBox(height: 16),
            ElevatedButton(
              style: primaryButton(),
              onPressed: paying
                  ? null
                  : () async {
                      setModalState(() {
                        paying = true;
                        payErr = null;
                      });
                      try {
                        await container.read(repositoryProvider).completeMockPayment(contributionId, token, outcome: 'success');
                        container.invalidate(registryProvider(slug));
                        container.invalidate(myGiftsProvider(slug));
                        container.invalidate(donorWallProvider(slug));
                        container.invalidate(dashboardProvider(slug));
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        if (context.mounted) showSnack(context, 'Gift payment successful! Thank you for your blessing.');
                      } catch (e) {
                        setModalState(() {
                          paying = false;
                          payErr = errorText(e);
                        });
                      }
                    },
              child: paying
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.palePine))
                  : Text('Pay ${Formatters.inr(amountPaise)} via $method'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: paying
                  ? null
                  : () async {
                      try {
                        await container.read(repositoryProvider).completeMockPayment(contributionId, token, outcome: 'failure');
                      } catch (_) {}
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
              child: const Text('Cancel / Simulate Failure'),
            ),
          ],
        ),
      ),
    ),
  );
}
