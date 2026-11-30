import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../state/providers.dart';

class _IntroFeature {
  final IconData icon;
  final String title;
  final String body;
  const _IntroFeature({required this.icon, required this.title, required this.body});
}

class _IntroSlide {
  final String badge;
  final String title;
  final String subtitle;
  final String? quote;
  final List<_IntroFeature> features;

  const _IntroSlide({
    required this.badge,
    required this.title,
    required this.subtitle,
    this.quote,
    this.features = const [],
  });
}

const List<_IntroSlide> _kIntroSlides = [
  _IntroSlide(
    badge: 'WHAT IS PLOTTHEIRFUTURE?',
    title: 'The wedding gift that becomes their forever.',
    subtitle:
        'PlotTheirFuture is India’s first digital wedding gift registry built around the one dream every couple shares: a home of their own.\n\nWe are redefining the tradition of wedding gifting. Instead of temporary, forgotten presents, we enable your loved ones to contribute toward the permanent foundation of your new beginning. PlotTheirFuture brings your wedding celebration, your guest list, and your future home together into one seamless digital experience.',
    quote: '“Celebrate the wedding. Build the future.”',
  ),
  _IntroSlide(
    badge: 'FOR THE COUPLE',
    title: 'Your wedding, your way. Your future, together.',
    subtitle:
        'Create a personalized digital wedding space, invite your loved ones, and give them a deeply meaningful way to contribute to your first home.',
    features: [
      _IntroFeature(icon: Icons.web_outlined, title: 'Custom Wedding Microsite', body: 'Build and personalize your unique wedding space in minutes.'),
      _IntroFeature(icon: Icons.mail_outline_rounded, title: 'Smart Digital Invites', body: 'Create and share beautiful digital invitation cards and video invites.'),
      _IntroFeature(icon: Icons.how_to_reg_outlined, title: 'Seamless RSVP Manager', body: 'Send digital invites, track RSVPs, and manage guest responses in real time.'),
      _IntroFeature(icon: Icons.hotel_outlined, title: 'Guest Logistics Hub', body: 'Easily collect guest details, stay preferences, and dietary requirements.'),
      _IntroFeature(icon: Icons.grid_view_rounded, title: 'Gift-a-Square-Foot Registry', body: 'Choose your future home and map it out on a digital grid of square feet.'),
      _IntroFeature(icon: Icons.analytics_outlined, title: 'Collective Gifting & Tracking', body: 'Enable loved ones to gift square feet toward your down payment and view contributions live.'),
    ],
  ),
  _IntroSlide(
    badge: 'FOR THE GUEST',
    title: 'Don’t just attend their wedding. Be part of their foundation.',
    subtitle: 'Celebrate the couple you love and leave an indelible mark on the life they are building together.',
    features: [
      _IntroFeature(icon: Icons.card_membership_outlined, title: 'Digital Invitation Access', body: 'Receive invitations and explore the wedding details in one central hub.'),
      _IntroFeature(icon: Icons.home_work_outlined, title: 'Gift-a-Square-Foot', body: 'Directly fund their future home by choosing to gift 1, 5, 10, or more square feet.'),
      _IntroFeature(icon: Icons.architecture_rounded, title: 'Interactive Digital Grid', body: 'Select the exact "square footage" you want to gift and see it unlock on their registry.'),
      _IntroFeature(icon: Icons.favorite_border_rounded, title: 'Personal Blessings & Photos', body: 'Leave warm wishes, digital messages, and upload photos directly to the couple.'),
    ],
    quote: '“Because sometimes, the best wedding gift isn’t something you give them. It’s a home you help them build.”',
  ),
];

class IntroScreen extends ConsumerStatefulWidget {
  final VoidCallback onDone;

  const IntroScreen({super.key, required this.onDone});

  @override
  ConsumerState<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends ConsumerState<IntroScreen> {
  int _step = 0;

  Future<void> _finish() async {
    await ref.read(repositoryProvider).api.tokens.markIntroSeen();
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final current = _kIntroSlides[_step];
    final last = _step >= _kIntroSlides.length - 1;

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
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Text(
                        'PLOT THEIR FUTURE',
                        style: GoogleFonts.cinzel(color: AppTheme.lightGold, letterSpacing: 1.6, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      const Spacer(),
                      Row(
                        children: List.generate(
                          _kIntroSlides.length,
                          (i) => AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            margin: const EdgeInsets.only(left: 6),
                            width: i == _step ? 20 : 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: i == _step ? AppTheme.royalGold : AppTheme.palePine.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.palePine.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppTheme.lightGold.withValues(alpha: 0.35)),
                            ),
                            child: Text(
                              current.badge,
                              style: GoogleFonts.outfit(color: AppTheme.lightGold, fontSize: 10.5, fontWeight: FontWeight.bold, letterSpacing: 1.4),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            current.title,
                            style: GoogleFonts.cinzel(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.palePine, height: 1.25),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            current.subtitle,
                            style: GoogleFonts.outfit(fontSize: 14, color: AppTheme.palePine.withValues(alpha: 0.9), height: 1.5),
                          ),
                          if (current.features.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            ...current.features.map(
                              (f) => Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppTheme.palePine.withValues(alpha: 0.96),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: AppTheme.deepBurgundy.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(f.icon, size: 18, color: AppTheme.deepBurgundy),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(f.title, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13.5, color: AppTheme.deepBurgundy)),
                                          const SizedBox(height: 2),
                                          Text(f.body, style: GoogleFonts.outfit(fontSize: 12, color: AppTheme.deepBurgundy.withValues(alpha: 0.78), height: 1.35)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                          if (current.quote != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppTheme.palePine.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppTheme.lightGold.withValues(alpha: 0.3)),
                              ),
                              child: Text(
                                current.quote!,
                                style: GoogleFonts.playfairDisplay(fontSize: 14.5, fontStyle: FontStyle.italic, color: AppTheme.lightGold, height: 1.4),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      if (_step > 0)
                        TextButton(
                          onPressed: () => setState(() => _step -= 1),
                          child: Text('Back', style: GoogleFonts.outfit(color: AppTheme.palePine)),
                        )
                      else
                        TextButton(
                          onPressed: _finish,
                          child: Text('Skip', style: GoogleFonts.outfit(color: AppTheme.palePine)),
                        ),
                      const Spacer(),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.royalGold,
                          foregroundColor: AppTheme.crimsonMaroon,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                        ),
                        onPressed: () {
                          if (!last) {
                            setState(() => _step += 1);
                          } else {
                            _finish();
                          }
                        },
                        child: Text(last ? 'Get started' : 'Next', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
                      ),
                    ],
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

class CompleteProfileScreen extends ConsumerStatefulWidget {
  const CompleteProfileScreen({super.key});

  @override
  ConsumerState<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends ConsumerState<CompleteProfileScreen> {
  final _name = TextEditingController();
  final _occupation = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _occupation.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authProvider.notifier).completeProfile(name: _name.text.trim(), occupation: _occupation.text.trim(), password: _password.text);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  InputDecoration _fieldDecoration({required String hint, required IconData icon, Widget? suffixIcon}) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: AppTheme.champagneCream.withValues(alpha: 0.45), width: 1),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.outfit(color: AppTheme.deepBurgundy.withValues(alpha: 0.5), fontSize: 15),
      prefixIcon: Icon(icon, color: AppTheme.deepBurgundy.withValues(alpha: 0.72), size: 20),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: AppTheme.palePine,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: border,
      enabledBorder: border,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppTheme.deepBurgundy, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text('Your profile', style: GoogleFonts.cinzel(color: AppTheme.lightGold, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: const IconThemeData(color: AppTheme.lightGold),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Container(decoration: const BoxDecoration(gradient: AppTheme.maroonGradient)),
          Opacity(
            opacity: 0.60,
            child: Image.asset('assets/images/floral.jpg', fit: BoxFit.cover),
          ),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                Text(
                  'Name, occupation and a password. Next time you can sign in with the password or a one-time code.',
                  style: GoogleFonts.outfit(color: AppTheme.palePine.withValues(alpha: 0.85), fontSize: 14, height: 1.45),
                ),
                const SizedBox(height: 22),
                TextField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  cursorColor: AppTheme.deepBurgundy,
                  style: GoogleFonts.outfit(color: AppTheme.deepBurgundy, fontSize: 15, fontWeight: FontWeight.w500),
                  decoration: _fieldDecoration(hint: 'Full name', icon: Icons.person_outline_rounded),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _occupation,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  cursorColor: AppTheme.deepBurgundy,
                  style: GoogleFonts.outfit(color: AppTheme.deepBurgundy, fontSize: 15, fontWeight: FontWeight.w500),
                  decoration: _fieldDecoration(hint: 'Occupation', icon: Icons.work_outline_rounded),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _password,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _busy ? null : _save(),
                  cursorColor: AppTheme.deepBurgundy,
                  style: GoogleFonts.outfit(color: AppTheme.deepBurgundy, fontSize: 15, fontWeight: FontWeight.w500),
                  decoration: _fieldDecoration(
                    hint: 'Password (8+ characters)',
                    icon: Icons.lock_outline_rounded,
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      icon: Icon(
                        _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        color: AppTheme.deepBurgundy.withValues(alpha: 0.65),
                        size: 20,
                      ),
                    ),
                  ),
                ),
                if (_error != null)
                  Container(
                    margin: const EdgeInsets.only(top: 14),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3A0611).withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFF8A80).withValues(alpha: 0.5)),
                    ),
                    child: Text(_error!, style: GoogleFonts.outfit(color: const Color(0xFFFFB4AB), fontSize: 13)),
                  ),
                const SizedBox(height: 24),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.royalGold,
                    foregroundColor: AppTheme.crimsonMaroon,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: _busy ? null : _save,
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.crimsonMaroon),
                        )
                      : Text('Continue', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
