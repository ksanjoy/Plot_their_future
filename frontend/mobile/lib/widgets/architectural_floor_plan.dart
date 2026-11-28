import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../data/models.dart';

class ArchitecturalFloorPlanWidget extends StatelessWidget {
  final List<RoomState> rooms;
  final String title;
  final String? subtitle;
  final void Function(RoomState room)? onRoomTap;

  const ArchitecturalFloorPlanWidget({
    super.key,
    required this.rooms,
    this.title = 'Floor Plan Visualizer',
    this.subtitle,
    this.onRoomTap,
  });

  @override
  Widget build(BuildContext context) {
    final totalSft = rooms.fold<int>(0, (s, r) => s + r.sft);
    final totalFunded = rooms.fold<int>(0, (s, r) => s + r.fundedSft);
    final progress = totalSft > 0 ? (totalFunded / totalSft).clamp(0.0, 1.0) : 0.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.palePine,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.22), width: 1.2),
        boxShadow: [
          BoxShadow(color: AppTheme.deepBurgundy.withValues(alpha: 0.08), blurRadius: 14, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.architecture_rounded, color: AppTheme.deepBurgundy, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.cinzel(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.25)),
                ),
                child: Text(
                  '$totalFunded / $totalSft sq.ft.',
                  style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy),
                ),
              ),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle!, style: GoogleFonts.outfit(fontSize: 12, color: AppTheme.deepBurgundy.withValues(alpha: 0.72))),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFAF4EE),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.2)),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final halfWidth = (constraints.maxWidth - 10) / 2;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: rooms.map((room) {
                    final isWide = room.sft >= 260 || rooms.length == 1;
                    final width = isWide ? constraints.maxWidth : halfWidth;
                    return SizedBox(
                      width: width,
                      child: _RoomTileBox(
                        room: room,
                        isWide: isWide,
                        onTap: onRoomTap != null && room.openSft > 0 ? () => onRoomTap!(room) : null,
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: AppTheme.deepBurgundy.withValues(alpha: 0.12),
              color: AppTheme.deepBurgundy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${(progress * 100).round()}% gifted ($totalFunded of $totalSft sq.ft.)',
            style: GoogleFonts.outfit(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppTheme.deepBurgundy.withValues(alpha: 0.75)),
          ),
        ],
      ),
    );
  }
}

class _RoomTileBox extends StatelessWidget {
  final RoomState room;
  final bool isWide;
  final VoidCallback? onTap;

  const _RoomTileBox({required this.room, required this.isWide, this.onTap});

  @override
  Widget build(BuildContext context) {
    final totalCells = (room.sft / 10).round().clamp(6, isWide ? 24 : 12);
    final cols = isWide ? 6 : 4;
    final fundedRatio = room.sft > 0 ? room.fundedSft / room.sft : 0.0;
    final heldRatio = room.sft > 0 ? (room.fundedSft + room.heldSft) / room.sft : 0.0;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFFFDF9F3),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF580A1C), width: 2),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: totalCells,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                crossAxisSpacing: 4,
                mainAxisSpacing: 4,
              ),
              itemBuilder: (_, i) {
                final ratio = (i + 0.5) / totalCells;
                final isFunded = ratio <= fundedRatio;
                final isHeld = !isFunded && ratio <= heldRatio;
                return Container(
                  decoration: BoxDecoration(
                    color: isFunded
                        ? const Color(0xFF6B0E23)
                        : isHeld
                          ? const Color(0xFFFEC40B)
                          : const Color(0xFFEAE1D8),
                    borderRadius: BorderRadius.circular(4),
                    border: isFunded || isHeld ? null : Border.all(color: const Color(0xFFD7C9BC)),
                  ),
                  child: isFunded
                      ? Center(
                          child: Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              color: AppTheme.palePine.withValues(alpha: 0.85),
                              shape: BoxShape.circle,
                            ),
                          ),
                        )
                      : null,
                );
              },
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.16)),
                boxShadow: [
                  BoxShadow(color: AppTheme.deepBurgundy.withValues(alpha: 0.14), blurRadius: 8, offset: const Offset(0, 2)),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    room.name,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy),
                  ),
                  Text(
                    room.fundedSft > 0 ? '${room.fundedSft}/${room.sft} sf' : '${room.sft} sf',
                    style: GoogleFonts.outfit(fontSize: 9.5, fontWeight: FontWeight.w600, color: AppTheme.deepBurgundy.withValues(alpha: 0.72)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
