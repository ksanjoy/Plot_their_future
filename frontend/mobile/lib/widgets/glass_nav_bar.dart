import 'dart:ui';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class GlassNavItem {
  final IconData activeIcon;
  final IconData inactiveIcon;
  final String label;

  const GlassNavItem({
    required this.activeIcon,
    required this.inactiveIcon,
    required this.label,
  });
}

class GlassNavBar extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onItemSelected;
  final List<GlassNavItem> items;

  const GlassNavBar({
    super.key,
    required this.selectedIndex,
    required this.onItemSelected,
    required this.items,
  });

  @override
  State<GlassNavBar> createState() => _GlassNavBarState();
}

class _GlassNavBarState extends State<GlassNavBar> {
  bool _isDragging = false;
  double? _dragX;

  void _handleDragUpdate(Offset localPosition, double totalWidth, int count) {
    if (totalWidth <= 0 || count <= 0) return;
    final slotWidth = totalWidth / count;
    final dx = localPosition.dx.clamp(0.0, totalWidth - 0.1);
    final targetIndex = (dx / slotWidth).floor().clamp(0, count - 1);

    setState(() {
      _isDragging = true;
      _dragX = dx;
    });

    if (targetIndex != widget.selectedIndex) {
      HapticFeedback.selectionClick();
      widget.onItemSelected(targetIndex);
    }
  }

  void _handleDragEnd(double totalWidth, int count, [double? velocity]) {
    if (totalWidth <= 0 || count <= 0) {
      setState(() {
        _isDragging = false;
        _dragX = null;
      });
      return;
    }

    final slotWidth = totalWidth / count;
    int targetIndex = widget.selectedIndex;

    // Support quick fling gesture across the navbar
    if (velocity != null && velocity.abs() > 280) {
      if (velocity < -280 && targetIndex < count - 1) {
        targetIndex++;
      } else if (velocity > 280 && targetIndex > 0) {
        targetIndex--;
      }
    } else if (_dragX != null) {
      targetIndex = (_dragX! / slotWidth).floor().clamp(0, count - 1);
    }

    setState(() {
      _isDragging = false;
      _dragX = null;
    });

    if (targetIndex != widget.selectedIndex) {
      HapticFeedback.lightImpact();
      widget.onItemSelected(targetIndex);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      bottom: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        child: Container(
          height: 68,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(40),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2B050E).withValues(alpha: 0.35),
                blurRadius: 24,
                spreadRadius: 1,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.10),
                blurRadius: 6,
                spreadRadius: 0,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(40),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(40),
                  border: Border.all(
                    color: const Color(0xFFF5EBE1).withValues(alpha: 0.35),
                    width: 1.2,
                  ),
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFF5A0D1E),
                      Color(0xFF2B050E),
                    ],
                  ),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final totalWidth = constraints.maxWidth;
                    final totalHeight = constraints.maxHeight;
                    final count = widget.items.length;
                    if (totalWidth <= 0 || count <= 0) return const SizedBox.shrink();

                    final slotWidth = totalWidth / count;
                    final indicatorWidth = slotWidth * 0.88;
                    final indicatorHeight = totalHeight * 0.84;

                    // Calculate indicator left position (tracks finger while dragging, snaps when released)
                    final double targetLeft;
                    if (_isDragging && _dragX != null) {
                      targetLeft = (_dragX! - indicatorWidth / 2)
                          .clamp(0.0, totalWidth - indicatorWidth);
                    } else {
                      targetLeft = widget.selectedIndex * slotWidth + (slotWidth - indicatorWidth) / 2;
                    }

                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (details) {
                        _handleDragEnd(totalWidth, count);
                        final tapIndex = (details.localPosition.dx / slotWidth).floor().clamp(0, count - 1);
                        if (tapIndex != widget.selectedIndex) {
                          HapticFeedback.lightImpact();
                          widget.onItemSelected(tapIndex);
                        }
                      },
                      onHorizontalDragStart: (details) {
                        _handleDragUpdate(details.localPosition, totalWidth, count);
                      },
                      onHorizontalDragUpdate: (details) {
                        _handleDragUpdate(details.localPosition, totalWidth, count);
                      },
                      onHorizontalDragEnd: (details) {
                        _handleDragEnd(totalWidth, count, details.primaryVelocity);
                      },
                      onHorizontalDragCancel: () {
                        setState(() {
                          _isDragging = false;
                          _dragX = null;
                        });
                      },
                      child: Stack(
                        children: [
                          // Smooth Sliding Active Pill Indicator
                          AnimatedPositioned(
                            duration: _isDragging
                                ? const Duration(milliseconds: 60)
                                : const Duration(milliseconds: 320),
                            curve: _isDragging ? Curves.linear : Curves.easeOutCubic,
                            left: targetLeft,
                            top: (totalHeight - indicatorHeight) / 2,
                            width: indicatorWidth,
                            height: indicatorHeight,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(28),
                                color: Colors.white.withValues(alpha: 0.18),
                                border: Border.all(
                                  color: const Color(0xFFF5EBE1).withValues(alpha: 0.35),
                                  width: 1.1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.white.withValues(alpha: 0.10),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          // Tab Icons Row
                          Row(
                            children: List.generate(count, (index) {
                              final item = widget.items[index];
                              final isSelected = index == widget.selectedIndex;

                              return Expanded(
                                child: Center(
                                  child: AnimatedScale(
                                    scale: isSelected ? 1.08 : 1.0,
                                    duration: const Duration(milliseconds: 240),
                                    curve: Curves.easeOutBack,
                                    child: Icon(
                                      isSelected ? item.activeIcon : item.inactiveIcon,
                                      size: isSelected ? 26 : 24,
                                      color: isSelected
                                          ? const Color(0xFFF5EBE1)
                                          : const Color(0xFFF5EBE1).withValues(alpha: 0.60),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
