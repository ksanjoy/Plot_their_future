import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';

class VoluntaryGiftingDisclaimerCard extends StatelessWidget {
  final bool compact;

  const VoluntaryGiftingDisclaimerCard({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(compact ? 14 : 16),
      decoration: BoxDecoration(
        color: AppTheme.palePine,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.25), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'A MESSAGE FROM PLOTTHEIRFUTURE',
            style: GoogleFonts.outfit(
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.4,
              color: AppTheme.deepBurgundy.withValues(alpha: 0.72),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Official Registry Notice & Voluntary Gifting Disclaimer',
            style: GoogleFonts.cinzel(
              fontSize: compact ? 14 : 15.5,
              fontWeight: FontWeight.bold,
              color: AppTheme.deepBurgundy,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'PlotTheirFuture is pleased to host this celebration registry on behalf of the couple and their families. We believe that an invited guest\'s presence, warmth, and blessings are always the greatest and most meaningful gifts. Gifting on this platform is completely voluntary, and invitees are under no obligation whatsoever.',
            style: GoogleFonts.outfit(
              fontSize: 12,
              height: 1.45,
              color: AppTheme.deepBurgundy.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 12),
          _pillar('🌸', '1. BLESSINGS FIRST', 'Your presence at the celebrations is cherished above all material tokens.'),
          const SizedBox(height: 8),
          _pillar('🕊', '2. ZERO OBLIGATION', 'This registry is purely optional; every guest is welcomed with open arms.'),
          const SizedBox(height: 8),
          _pillar('🏡', '3. MINDFUL GIFTING', 'If you choose to gift, sponsor a square foot of their first home rather than boxed items.'),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.15)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PLATFORM POLICY & GIFTING DISCLOSURE',
                  style: GoogleFonts.outfit(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.1,
                    color: AppTheme.deepBurgundy,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '• Listed by PlotTheirFuture: This digital registry is an optional alternative created to prevent redundant electronic appliances and misplaced cash envelopes, turning goodwill into lasting home equity.',
                  style: GoogleFonts.outfit(fontSize: 11.5, height: 1.4, color: AppTheme.deepBurgundy.withValues(alpha: 0.8)),
                ),
                const SizedBox(height: 5),
                Text(
                  '• Absolute Free Will: Participation is entirely at your discretion. Any voluntary contribution made on PlotTheirFuture.in is deposited directly into an RBI-regulated bank escrow account for home down payment and is 100% tax-exempt under Section 56(2)(x).',
                  style: GoogleFonts.outfit(fontSize: 11.5, height: 1.4, color: AppTheme.deepBurgundy.withValues(alpha: 0.8)),
                ),
                const SizedBox(height: 8),
                Text(
                  '"Empowering loved ones to lay the foundation for a lifetime of memories."',
                  style: GoogleFonts.playfairDisplay(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.deepBurgundy,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Issued by PlotTheirFuture.in on behalf of the Celebrating Families',
                  style: GoogleFonts.outfit(fontSize: 10.5, color: AppTheme.deepBurgundy.withValues(alpha: 0.65)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pillar(String emoji, String title, String body) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.12)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.outfit(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy)),
                Text(body, style: GoogleFonts.outfit(fontSize: 11.5, color: AppTheme.deepBurgundy.withValues(alpha: 0.78), height: 1.35)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
