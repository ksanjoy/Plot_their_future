import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../data/models.dart';
import '../state/providers.dart';
import 'register_screen.dart';
import 'security_faq_screen.dart';
import 'wedding_screen.dart';
import 'why_gift_sqft_screen.dart';

const _roleLabels = {'HOST': 'Host', 'CO_HOST': 'Co-host', 'LEAD': 'Family lead', 'VENUE': 'Venue', 'GUEST': 'Guest', 'PLATFORM': 'Platform'};

class HomeScreen extends ConsumerWidget {
  final Session session;

  const HomeScreen({super.key, required this.session});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = session.user;
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Plot Their Future',
          style: GoogleFonts.playfairDisplay(
            fontStyle: FontStyle.italic,
            fontWeight: FontWeight.bold,
            color: AppTheme.lightGold,
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: AppTheme.lightGold),
            color: const Color(0xFF4A0A18),
            onSelected: (v) {
              switch (v) {
                case 'why':
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WhyGiftSqFtScreen()));
                case 'faq':
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SecurityFaqScreen()));
                case 'logout':
                  ref.read(authProvider.notifier).signOut();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'why',
                child: Text('Why gift a sq.ft.', style: GoogleFonts.outfit(color: AppTheme.palePine)),
              ),
              PopupMenuItem(
                value: 'faq',
                child: Text('Escrow, tax & privacy FAQ', style: GoogleFonts.outfit(color: AppTheme.palePine)),
              ),
              PopupMenuItem(
                value: 'logout',
                child: Text('Sign out', style: GoogleFonts.outfit(color: const Color(0xFFFF8A80))),
              ),
            ],
          ),
        ],
      ),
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
            child: RefreshIndicator(
              color: AppTheme.lightGold,
              backgroundColor: const Color(0xFF4A0A18),
              onRefresh: () => ref.read(authProvider.notifier).reload(),
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                children: [
                  Text(
                    'Namaste${user.name != null ? ', ${user.name!.split(' ').first}' : ''}',
                    style: GoogleFonts.cinzel(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.lightGold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    user.phone,
                    style: GoogleFonts.outfit(color: AppTheme.palePine.withValues(alpha: 0.65), fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Celebrate the wedding. Build the future.',
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 18,
                      fontStyle: FontStyle.italic,
                      color: AppTheme.palePine,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF8B1538), Color(0xFF5A081A)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      border: Border.all(color: AppTheme.lightGold.withValues(alpha: 0.45), width: 1.2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.25),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        foregroundColor: AppTheme.palePine,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                      ),
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RegisterScreen())),
                      icon: const Icon(Icons.favorite_rounded, color: AppTheme.lightGold, size: 20),
                      label: Text(
                        'Register a marriage',
                        style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.palePine),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const _HowCard(title: 'Gift-a-Square-Foot', body: 'Guests fund square feet, or smaller bricks, and the floor plan fills in as blessings arrive.'),
                  const _HowCard(title: 'Invites and RSVP', body: 'After approval, add guests, choose ceremonies, and send the wedding link on WhatsApp.'),
                  const _HowCard(title: 'Voluntary, always', body: 'Presence comes first. Gifting is optional and a square foot is not ownership of the home.'),
                  const SizedBox(height: 8),
                  if (session.weddings.isEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
                          decoration: BoxDecoration(
                            color: AppTheme.palePine.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: AppTheme.lightGold.withValues(alpha: 0.22), width: 1.0),
                          ),
                          child: Column(children: [
                            const Icon(Icons.mail_outline_rounded, color: AppTheme.lightGold, size: 40),
                            const SizedBox(height: 10),
                            Text(
                              'No invitations yet',
                              style: GoogleFonts.playfairDisplay(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.palePine),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Celebrations appear here once the couple adds ${user.phone} to their guest list. Pull down to refresh.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.outfit(color: AppTheme.palePine.withValues(alpha: 0.72), fontSize: 13, height: 1.4),
                            ),
                          ]),
                        ),
                      ),
                    )
                  else
                    ...session.weddings.map((w) => _WeddingCard(wedding: w)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HowCard extends StatelessWidget {
  final String title;
  final String body;

  const _HowCard({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(
              color: AppTheme.palePine.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.lightGold.withValues(alpha: 0.20), width: 1.0),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                title,
                style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.lightGold),
              ),
              const SizedBox(height: 5),
              Text(
                body,
                style: GoogleFonts.outfit(fontSize: 13, color: AppTheme.palePine.withValues(alpha: 0.85), height: 1.35),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _WeddingCard extends StatelessWidget {
  final AccessibleWedding wedding;

  const _WeddingCard({required this.wedding});

  @override
  Widget build(BuildContext context) {
    final cover = wedding.coverPhotoUrl;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.palePine.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppTheme.lightGold.withValues(alpha: 0.22), width: 1.0),
            ),
            child: InkWell(
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => WeddingScreen(slug: wedding.slug))),
              borderRadius: BorderRadius.circular(22),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
                  child: SizedBox(
                    height: 150,
                    child: cover != null
                        ? Image.network(cover, fit: BoxFit.cover, errorBuilder: (_, _, _) => Image.asset('assets/images/couple_portrait.jpg', fit: BoxFit.cover))
                        : Image.asset('assets/images/couple_portrait.jpg', fit: BoxFit.cover),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(
                          wedding.couple,
                          style: GoogleFonts.playfairDisplay(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.lightGold),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          wedding.weddingDate != null ? Formatters.dateLong(wedding.weddingDate!) : 'Date to be announced',
                          style: GoogleFonts.outfit(color: AppTheme.palePine.withValues(alpha: 0.75), fontSize: 13),
                        ),
                        if (wedding.approvalStatus != null && wedding.approvalStatus != 'APPROVED') ...[
                          const SizedBox(height: 2),
                          Text(
                            wedding.approvalStatus!.replaceAll('_', ' '),
                            style: GoogleFonts.outfit(fontSize: 12, color: AppTheme.lightGold, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ]),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.lightGold,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _roleLabels[wedding.role] ?? wedding.role,
                        style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy),
                      ),
                    ),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
