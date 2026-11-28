import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../state/providers.dart';

class IntroScreen extends ConsumerStatefulWidget {
  final VoidCallback onDone;

  const IntroScreen({super.key, required this.onDone});

  @override
  ConsumerState<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends ConsumerState<IntroScreen> {
  late final Future<List<({String title, String body})>> _screens = ref.read(repositoryProvider).introScreens();
  int _step = 0;

  Future<void> _finish() async {
    await ref.read(repositoryProvider).api.tokens.markIntroSeen();
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            decoration: const BoxDecoration(gradient: AppTheme.maroonGradient),
          ),
          Opacity(
            opacity: 0.60,
            child: Image.asset(
              'assets/images/floral.jpg',
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            child: FutureBuilder(
              future: _screens,
              builder: (context, snap) {
                final screens = snap.data ?? const [(title: 'The wedding gift that becomes their forever.', body: 'Loved ones contribute toward a couple\'s first home.')];
                final current = screens[_step.clamp(0, screens.length - 1)];
                final last = _step >= screens.length - 1;
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Spacer(),
                    Text('Plot Their Future', style: GoogleFonts.outfit(color: AppTheme.lightGold, letterSpacing: 2, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Text(current.title, style: GoogleFonts.cinzel(fontSize: 28, fontWeight: FontWeight.bold, color: AppTheme.palePine)),
                    const SizedBox(height: 12),
                    Text(current.body, style: GoogleFonts.playfairDisplay(fontSize: 16, color: AppTheme.palePine, height: 1.4)),
                    const Spacer(),
                    Row(children: [
                      TextButton(onPressed: _finish, child: Text('Skip', style: GoogleFonts.outfit(color: AppTheme.palePine))),
                      const Spacer(),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: AppTheme.royalGold, foregroundColor: AppTheme.crimsonMaroon),
                        onPressed: () {
                          if (!last) {
                            setState(() => _step += 1);
                          } else {
                            _finish();
                          }
                        },
                        child: Text(last ? 'Get started' : 'Next'),
                      ),
                    ]),
                  ]),
                );
              },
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
