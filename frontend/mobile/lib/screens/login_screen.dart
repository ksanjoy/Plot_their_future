import 'dart:async';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme/app_theme.dart';
import '../data/models.dart';
import '../state/providers.dart';
import '../widgets/common.dart';
import 'security_faq_screen.dart';
import 'why_gift_sqft_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _phone = TextEditingController();
  final _otp = TextEditingController();
  final _name = TextEditingController();
  final _password = TextEditingController();
  bool _usePassword = false;
  bool _obscurePassword = true;
  OtpRequest? _request;
  bool _busy = false;
  String? _error;
  int _resendIn = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _phone.dispose();
    _otp.dispose();
    _name.dispose();
    _password.dispose();
    super.dispose();
  }

  void _startCooldown(int seconds) {
    _timer?.cancel();
    setState(() => _resendIn = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _resendIn = _resendIn > 0 ? _resendIn - 1 : 0);
      if (_resendIn == 0) t.cancel();
    });
  }

  Future<void> _sendOtp() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final req = await ref.read(authProvider.notifier).requestOtp(_phone.text.trim());
      setState(() => _request = req);
      _startCooldown(req.resendAfterSec);
    } catch (e) {
      setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _passwordLogin() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authProvider.notifier).loginPassword(_phone.text.trim(), _password.text);
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verify() async {
    final req = _request;
    if (req == null) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authProvider.notifier).verify(req.phone, _otp.text.trim());
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _buildArrowButton({required VoidCallback? onTap}) {
    return InkWell(
      onTap: _busy ? null : onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppTheme.lightGold, width: 1.8),
          color: Colors.transparent,
        ),
        child: Center(
          child: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.lightGold),
                )
              : const Icon(
                  Icons.arrow_forward_rounded,
                  color: AppTheme.lightGold,
                  size: 22,
                ),
        ),
      ),
    );
  }

  Widget _buildPhoneField({Key? key, required VoidCallback onSubmitted}) {
    return TextField(
      key: key,
      controller: _phone,
      keyboardType: TextInputType.phone,
      autofillHints: const [AutofillHints.telephoneNumber],
      style: GoogleFonts.outfit(color: AppTheme.palePine, fontSize: 16),
      decoration: InputDecoration(
        hintText: 'Mobile number',
        hintStyle: GoogleFonts.outfit(color: AppTheme.palePine.withValues(alpha: 0.5), fontSize: 15),
        prefixIcon: const Padding(
          padding: EdgeInsets.only(right: 8),
          child: Icon(Icons.phone_rounded, color: AppTheme.lightGold, size: 21),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 30, minHeight: 24),
        border: UnderlineInputBorder(
          borderSide: BorderSide(color: AppTheme.palePine.withValues(alpha: 0.18)),
        ),
        enabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: AppTheme.palePine.withValues(alpha: 0.18), width: 1.0),
        ),
        focusedBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: AppTheme.lightGold.withValues(alpha: 0.45), width: 1.2),
        ),
        filled: false,
        contentPadding: const EdgeInsets.symmetric(vertical: 10),
      ),
      onSubmitted: (_) => onSubmitted(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final req = _request;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      resizeToAvoidBottomInset: false,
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
            left: false,
            right: false,
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Plot Their Future',
                      style: GoogleFonts.cinzel(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.lightGold,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Skip the boxed gifts, gift a square foot.',
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        color: AppTheme.palePine.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 100),
              Transform.scale(
                scale: 1.05,
                child: Image.asset(
                  'assets/images/hands_holding.png',
                  width: double.infinity,
                  fit: BoxFit.fitWidth,
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    clipBehavior: Clip.none,
                    padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
                                decoration: BoxDecoration(
                                  color: AppTheme.palePine.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(24),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.25),
                                      blurRadius: 30,
                                      offset: const Offset(0, 10),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      req == null ? 'Sign in' : 'Verify Code',
                                      style: GoogleFonts.outfit(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 18,
                                        letterSpacing: 0.5,
                                        color: AppTheme.palePine,
                                      ),
                                    ),
                                    if (req != null) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        'Sent via ${req.channel == 'whatsapp' ? 'WhatsApp' : 'SMS'} to ${req.maskedPhone}',
                                        style: GoogleFonts.outfit(fontSize: 12, color: AppTheme.palePine.withValues(alpha: 0.8)),
                                      ),
                                    ],
                                    const SizedBox(height: 18),
                                    if (req == null) ...[
                                      AnimatedSize(
                                        duration: const Duration(milliseconds: 280),
                                        curve: Curves.easeInOut,
                                        alignment: Alignment.topCenter,
                                        child: _usePassword
                                            ? Column(
                                                key: const ValueKey('two_fields'),
                                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  _buildPhoneField(
                                                    key: const ValueKey('phone_double_field'),
                                                    onSubmitted: _passwordLogin,
                                                  ),
                                                  const SizedBox(height: 14),
                                                  TextField(
                                                    controller: _password,
                                                    obscureText: _obscurePassword,
                                                    style: GoogleFonts.outfit(color: AppTheme.palePine),
                                                    decoration: InputDecoration(
                                                      hintText: 'Password',
                                                      hintStyle: GoogleFonts.outfit(color: AppTheme.palePine.withValues(alpha: 0.5), fontSize: 15),
                                                      prefixIcon: const Padding(
                                                        padding: EdgeInsets.only(right: 8),
                                                        child: Icon(Icons.key_rounded, color: AppTheme.lightGold, size: 20),
                                                      ),
                                                      prefixIconConstraints: const BoxConstraints(minWidth: 30, minHeight: 24),
                                                      suffixIcon: IconButton(
                                                        splashRadius: 18,
                                                        padding: EdgeInsets.zero,
                                                        constraints: const BoxConstraints(minWidth: 32, minHeight: 24),
                                                        icon: Image.asset(
                                                          _obscurePassword ? 'assets/images/eye_closed.png' : 'assets/images/eye_open.png',
                                                          width: 20,
                                                          height: 20,
                                                          color: AppTheme.lightGold.withValues(alpha: 0.85),
                                                        ),
                                                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                                      ),
                                                      suffixIconConstraints: const BoxConstraints(minWidth: 32, minHeight: 24),
                                                      border: UnderlineInputBorder(
                                                        borderSide: BorderSide(color: AppTheme.palePine.withValues(alpha: 0.18)),
                                                      ),
                                                      enabledBorder: UnderlineInputBorder(
                                                        borderSide: BorderSide(color: AppTheme.palePine.withValues(alpha: 0.18), width: 1.0),
                                                      ),
                                                      focusedBorder: UnderlineInputBorder(
                                                        borderSide: BorderSide(color: AppTheme.lightGold.withValues(alpha: 0.45), width: 1.2),
                                                      ),
                                                      filled: false,
                                                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                                                    ),
                                                    onSubmitted: (_) => _passwordLogin(),
                                                  ),
                                                  const SizedBox(height: 18),
                                                  Row(
                                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                    crossAxisAlignment: CrossAxisAlignment.center,
                                                    children: [
                                                      TextButton(
                                                        onPressed: () => setState(() => _usePassword = false),
                                                        style: TextButton.styleFrom(
                                                          padding: EdgeInsets.zero,
                                                          minimumSize: Size.zero,
                                                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                                        ),
                                                        child: Text(
                                                          'Use one-time code instead',
                                                          style: GoogleFonts.outfit(
                                                            color: AppTheme.palePine.withValues(alpha: 0.75),
                                                            fontSize: 13,
                                                            fontWeight: FontWeight.w400,
                                                          ),
                                                        ),
                                                      ),
                                                      _buildArrowButton(onTap: _passwordLogin),
                                                    ],
                                                  ),
                                                ],
                                              )
                                            : Column(
                                                key: const ValueKey('one_field'),
                                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Row(
                                                    crossAxisAlignment: CrossAxisAlignment.center,
                                                    children: [
                                                      Expanded(
                                                        child: _buildPhoneField(
                                                          key: const ValueKey('phone_single_field'),
                                                          onSubmitted: _sendOtp,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 14),
                                                      _buildArrowButton(onTap: _sendOtp),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 14),
                                                  Align(
                                                    alignment: Alignment.centerLeft,
                                                    child: TextButton(
                                                      onPressed: () => setState(() => _usePassword = true),
                                                      style: TextButton.styleFrom(
                                                        padding: EdgeInsets.zero,
                                                        minimumSize: Size.zero,
                                                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                                      ),
                                                      child: Text(
                                                        'Sign in with password',
                                                        style: GoogleFonts.outfit(
                                                          color: AppTheme.palePine.withValues(alpha: 0.75),
                                                          fontSize: 13,
                                                          fontWeight: FontWeight.w400,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                      ),
                                    ] else ...[
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.center,
                                        children: [
                                          Expanded(
                                            child: TextField(
                                              controller: _otp,
                                              keyboardType: TextInputType.number,
                                              maxLength: 6,
                                              autofillHints: const [AutofillHints.oneTimeCode],
                                              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                              style: GoogleFonts.outfit(fontSize: 22, letterSpacing: 8, fontWeight: FontWeight.bold, color: AppTheme.lightGold),
                                              decoration: InputDecoration(
                                                hintText: '------',
                                                hintStyle: GoogleFonts.outfit(color: AppTheme.palePine.withValues(alpha: 0.3), letterSpacing: 8),
                                                counterText: '',
                                                border: UnderlineInputBorder(
                                                  borderSide: BorderSide(color: AppTheme.palePine.withValues(alpha: 0.18)),
                                                ),
                                                enabledBorder: UnderlineInputBorder(
                                                  borderSide: BorderSide(color: AppTheme.palePine.withValues(alpha: 0.18), width: 1.0),
                                                ),
                                                focusedBorder: UnderlineInputBorder(
                                                  borderSide: BorderSide(color: AppTheme.lightGold.withValues(alpha: 0.45), width: 1.2),
                                                ),
                                                filled: false,
                                                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                                              ),
                                              onChanged: (val) {
                                                if (val.trim().length == 6 && !_busy) {
                                                  _verify();
                                                }
                                              },
                                              onSubmitted: (_) => _verify(),
                                            ),
                                          ),
                                          const SizedBox(width: 14),
                                          InkWell(
                                            onTap: _busy ? null : _verify,
                                            borderRadius: BorderRadius.circular(24),
                                            child: Container(
                                              width: 44,
                                              height: 44,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                border: Border.all(color: AppTheme.lightGold, width: 1.8),
                                                color: Colors.transparent,
                                              ),
                                              child: Center(
                                                child: _busy
                                                    ? const SizedBox(
                                                        width: 18,
                                                        height: 18,
                                                        child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.lightGold),
                                                      )
                                                    : const Icon(
                                                        Icons.arrow_forward_rounded,
                                                        color: AppTheme.lightGold,
                                                        size: 22,
                                                      ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (req.devOtp != null)
                                        Padding(
                                          padding: const EdgeInsets.only(top: 10),
                                          child: GestureDetector(
                                            onTap: _busy
                                                ? null
                                                : () {
                                                    _otp.text = req.devOtp!;
                                                    _verify();
                                                  },
                                            child: Text(
                                              'Development code: ${req.devOtp}',
                                              style: GoogleFonts.outfit(
                                                fontSize: 12,
                                                color: AppTheme.lightGold,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                    if (_error != null)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 10),
                                        child: Text(_error!, style: GoogleFonts.outfit(color: const Color(0xFFFF8A80), fontSize: 13)),
                                      ),
                                    if (req != null)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 10),
                                        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                                          TextButton(
                                            onPressed: () => setState(() => _request = null),
                                            style: TextButton.styleFrom(
                                              padding: EdgeInsets.zero,
                                              minimumSize: Size.zero,
                                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                            ),
                                            child: Text('Change number', style: GoogleFonts.outfit(color: AppTheme.palePine.withValues(alpha: 0.8), fontSize: 12)),
                                          ),
                                          TextButton(
                                            onPressed: _resendIn > 0 || _busy ? null : _sendOtp,
                                            style: TextButton.styleFrom(
                                              padding: EdgeInsets.zero,
                                              minimumSize: Size.zero,
                                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                            ),
                                            child: Text(_resendIn > 0 ? 'Resend in ${_resendIn}s' : 'Resend code', style: GoogleFonts.outfit(color: AppTheme.lightGold, fontSize: 12)),
                                          ),
                                        ]),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              AnimatedOpacity(
                opacity: bottomInset > 0 ? 0.0 : 1.0,
                duration: const Duration(milliseconds: 150),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WhyGiftSqFtScreen())),
                        child: Text('Why gift a sq.ft.?', style: GoogleFonts.outfit(color: AppTheme.lightGold)),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SecurityFaqScreen())),
                        child: Text('Escrow & security', style: GoogleFonts.outfit(color: AppTheme.lightGold)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
  }
}
