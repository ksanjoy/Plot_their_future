import 'dart:async';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../core/config.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../data/models.dart';
import '../state/providers.dart';
import '../widgets/architectural_floor_plan.dart';
import '../widgets/common.dart';
import '../widgets/in_app_media_viewer.dart';
import '../widgets/register_marriage_flow.dart';
import '../widgets/glass_nav_bar.dart';
import 'security_faq_screen.dart';
import 'wedding_screen.dart';
import 'why_gift_sqft_screen.dart';

const _roleLabels = {
  'HOST': 'Host',
  'CO_HOST': 'Co-host',
  'LEAD': 'Family lead',
  'VENUE': 'Venue',
  'GUEST': 'Guest',
  'PLATFORM': 'Platform',
};

class HomeScreen extends ConsumerWidget {
  final Session session;

  const HomeScreen({super.key, required this.session});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _HomeScreenBody(session: session);
  }
}

class _HomeScreenBody extends ConsumerStatefulWidget {
  final Session session;

  const _HomeScreenBody({required this.session});

  @override
  ConsumerState<_HomeScreenBody> createState() => _HomeScreenBodyState();
}

class _HomeScreenBodyState extends ConsumerState<_HomeScreenBody> {
  int _selectedIndex = 0;
  PageController? _pageController;

  PageController get _controller => _pageController ??= PageController(initialPage: _selectedIndex);

  static const List<GlassNavItem> _navItems = [
    GlassNavItem(
      activeIcon: Icons.home_rounded,
      inactiveIcon: Icons.home_outlined,
      label: 'Home',
    ),
    GlassNavItem(
      activeIcon: Icons.favorite_rounded,
      inactiveIcon: Icons.favorite_outline_rounded,
      label: 'Register Marriage',
    ),
    GlassNavItem(
      activeIcon: Icons.insert_invitation_rounded,
      inactiveIcon: Icons.insert_invitation_outlined,
      label: 'Invitations',
    ),
    GlassNavItem(
      activeIcon: Icons.person_rounded,
      inactiveIcon: Icons.person_outline_rounded,
      label: 'Profile',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _selectedIndex);
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  void _onTabSelected(int index) {
    if (_selectedIndex == index) return;
    setState(() => _selectedIndex = index);
    if (_controller.hasClients) {
      _controller.animateToPage(
        index,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final user = session.user;

    return Scaffold(
      extendBody: true,
      backgroundColor: Colors.transparent,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Quiet luxury ivory champagne background with blended floral damask texture
          Container(
            color: AppTheme.ivoryBackground,
          ),
          Positioned.fill(
            child: Opacity(
              opacity: 0.35,
              child: Image.asset(
                'assets/images/IvoryFloral.png',
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ),
          // Sliding Tab Pages
          SafeArea(
            bottom: false,
            child: PageView(
              controller: _controller,
              physics: const BouncingScrollPhysics(),
              onPageChanged: (index) {
                if (_selectedIndex != index) {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedIndex = index);
                }
              },
              children: [
                _HomeTab(
                  session: session,
                  onGoToRegister: () => _onTabSelected(1),
                  onGoToInvitations: () => _onTabSelected(2),
                ),
                _RegisterMarriageTab(
                  user: user,
                  onRegistered: () {
                    ref.read(authProvider.notifier).reload();
                    _onTabSelected(2); // Slide to Invitations tab
                  },
                ),
                _InvitationsTab(session: session),
                _ProfileTab(user: user, session: session),
              ],
            ),
          ),
          // Floating Frosted Glass Bottom Navigation Bar with Sliding Indicator
          Align(
            alignment: Alignment.bottomCenter,
            child: GlassNavBar(
              selectedIndex: _selectedIndex,
              onItemSelected: _onTabSelected,
              items: _navItems,
            ),
          ),
        ],
      ),
    );
  }

}

// ---------------------------------------------------------------------------
// BRAND HEADER (Shared across all tabs)
// ---------------------------------------------------------------------------
class _BrandHeader extends StatelessWidget {
  final Widget? trailing;

  const _BrandHeader({this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.deepBurgundy.withValues(alpha: 0.12),
                      blurRadius: 4,
                      offset: const Offset(0, 1.5),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset(
                    'assets/images/app_icon.png',
                    width: 38,
                    height: 38,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppTheme.lightGold.withValues(alpha: 0.20),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.lightGold.withValues(alpha: 0.40)),
                      ),
                      child: const Icon(Icons.home_work_rounded, color: AppTheme.lightGold, size: 20),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PLOT THEIR FUTURE',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cinzel(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.deepBurgundy,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      'Skip the boxed gifts, gift a square foot.',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                        color: AppTheme.deepBurgundy.withValues(alpha: 0.78),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (trailing != null)
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: trailing!,
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 1. HOME TAB
// ---------------------------------------------------------------------------
class _HomeTab extends ConsumerStatefulWidget {
  final Session session;
  final VoidCallback onGoToRegister;
  final VoidCallback onGoToInvitations;

  const _HomeTab({
    required this.session,
    required this.onGoToRegister,
    required this.onGoToInvitations,
  });

  @override
  ConsumerState<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends ConsumerState<_HomeTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final session = widget.session;

    return RefreshIndicator(
      color: AppTheme.deepBurgundy,
      backgroundColor: AppTheme.champagneCream,
      onRefresh: () async {
        await ref.read(authProvider.notifier).reload();
        for (final w in widget.session.weddings) {
          ref.invalidate(registryProvider(w.slug));
          ref.invalidate(micrositeProvider(w.slug));
        }
      },
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        children: [
          // Brand Logo, Title & Caption
          const _BrandHeader(),
          const SizedBox(height: 16),

          // 1. Interactive Image Showcase Carousel
          const _InteractiveShowcase(),
          const SizedBox(height: 16),

          // Tagline & Concept Intro
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(
              children: [
                Center(
                  child: Text(
                    'Celebrate the wedding. Build the future.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 17,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.deepBurgundy,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Skip repetitive boxed gifts that lose value over time. Plot Their Future transforms wedding envelopes into real, tangible square feet of the newlyweds\' dream home.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                    fontSize: 12.5,
                    height: 1.45,
                    color: AppTheme.deepBurgundy.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // App Feature Highlights
          const _AppFeaturesShowcase(),
          const SizedBox(height: 18),

          // 2. Real Approved Wedding Floor Plan (no dummy data)
          _ApprovedFloorPlanSection(session: session),
          const SizedBox(height: 20),

          // Space for floating glass navbar
          const SizedBox(height: 110),
        ],
      ),
    );
  }

}

// ---------------------------------------------------------------------------
// INTERACTIVE SHOWCASE CAROUSEL
// ---------------------------------------------------------------------------
class _InteractiveShowcase extends StatefulWidget {
  const _InteractiveShowcase();

  @override
  State<_InteractiveShowcase> createState() => _InteractiveShowcaseState();
}

class _InteractiveShowcaseState extends State<_InteractiveShowcase> {
  static const int _initialPage = 3000;

  int _activePage = 0;
  PageController? _pageController;
  Timer? _autoScrollTimer;

  PageController get _controller => _pageController ??= PageController(initialPage: _initialPage);

  static const List<({String image, String tag, String title, String desc})> _slides = [
    (
      image: 'assets/images/floor_plan.jpg',
      tag: 'SYMBOLIC REGISTRY',
      title: 'Gift-a-Square-Foot',
      desc: 'Instead of redundant boxed gifts, loved ones fund square feet of a future home. Watch the floor plan fill with blessings.',
    ),
    (
      image: 'assets/images/wedding_couple.png',
      tag: 'PRIVATE MICROSITES',
      title: 'Digital Invites & RSVP',
      desc: 'Couples publish ceremony schedules, send direct WhatsApp invites with personalized QR passes, and manage guest RSVPs.',
    ),
    (
      image: 'assets/images/luxury_apartment.jpg',
      tag: '100% VOLUNTARY & ESCROW',
      title: 'Blessings Come First',
      desc: 'Presence is the greatest gift. Gifting is completely voluntary, tax-exempt under Section 56(2)(x), and backed by RERA escrow.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _initialPage);
    _startAutoScroll();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_autoScrollTimer == null || !_autoScrollTimer!.isActive) {
      _startAutoScroll();
    }
  }

  void _startAutoScroll() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (_controller.hasClients) {
        _controller.nextPage(
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  void _resetTimer() {
    _startAutoScroll();
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _pageController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 200,
          child: PageView.builder(
            controller: _controller,
            physics: const BouncingScrollPhysics(),
            onPageChanged: (index) {
              setState(() => _activePage = index % _slides.length);
              _resetTimer();
            },
            itemBuilder: (context, index) {
              final slide = _slides[index % _slides.length];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Slide Background Image
                      Image.asset(
                        slide.image,
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.medium,
                      ),
                      // Subtle Bottom Gradient Vignette
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.35),
                            ],
                          ),
                        ),
                      ),
                      // Floating Pill Badge
                      Positioned(
                        left: 14,
                        bottom: 14,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.champagneCream,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.30),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Text(
                            slide.tag,
                            style: GoogleFonts.outfit(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.deepBurgundy,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        // Animated Indicator Dots
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_slides.length, (index) {
            final isCurrent = index == _activePage;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              height: 6,
              width: isCurrent ? 22 : 6,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                color: isCurrent ? AppTheme.deepBurgundy : AppTheme.deepBurgundy.withValues(alpha: 0.25),
              ),
            );
          }),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// APP FEATURE HIGHLIGHTS SHOWCASE
// ---------------------------------------------------------------------------
class _AppFeaturesShowcase extends StatelessWidget {
  const _AppFeaturesShowcase();

  static const List<({String icon, String title, String desc})> _features = [
    (
      icon: '🧱',
      title: 'Gift Square Feet',
      desc: 'Fund bricks or entire rooms directly toward their future home equity.',
    ),
    (
      icon: '📐',
      title: 'Interactive Blueprint',
      desc: 'Select rooms on the 3D floor plan to see real-time building progress.',
    ),
    (
      icon: '📺',
      title: 'Live Stage Blessings',
      desc: 'Your photos and wishes are beamed live onto the banquet LED screen.',
    ),
    (
      icon: '🔒',
      title: 'Protected Escrow',
      desc: '100% transparent contributions securely held for direct builder milestones.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 98,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: _features.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final f = _features[index];
              return Container(
                width: 175,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppTheme.deepBurgundy.withValues(alpha: 0.18),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.deepBurgundy.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Text(f.icon, style: const TextStyle(fontSize: 18)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            f.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.deepBurgundy,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      f.desc,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 10.5,
                        height: 1.35,
                        color: AppTheme.deepBurgundy.withValues(alpha: 0.70),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: GestureDetector(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const WhyGiftSqFtScreen()),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Why gift square feet instead of boxed gifts?',
                    style: GoogleFonts.outfit(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.deepBurgundy,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 13,
                    color: AppTheme.deepBurgundy,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// INTERACTIVE ARCHITECTURAL VECTOR FLOOR PLAN & BRICK SELECTOR
// ---------------------------------------------------------------------------
class _FloorPlanRoomDef {
  final String id;
  final String name;
  final String icon;
  final double x; // normalized 0..1
  final double y;
  final double w;
  final double h;
  final int cols;
  final int rows;
  final String description;

  const _FloorPlanRoomDef({
    required this.id,
    required this.name,
    required this.icon,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.cols,
    required this.rows,
    required this.description,
  });

  /// Factory constructor to dynamically parse any house layout uploaded by admin / generated by AI
  factory _FloorPlanRoomDef.fromJson(Map<String, dynamic> json) {
    final wVal = (json['w'] as num?)?.toDouble() ?? 0.25;
    final hVal = (json['h'] as num?)?.toDouble() ?? 0.20;
    return _FloorPlanRoomDef(
      id: json['id']?.toString() ?? json['key']?.toString() ?? 'room',
      name: json['name']?.toString() ?? 'Room',
      icon: json['icon']?.toString() ?? '🏠',
      x: (json['x'] as num?)?.toDouble() ?? 0.0,
      y: (json['y'] as num?)?.toDouble() ?? 0.0,
      w: wVal,
      h: hVal,
      cols: json['cols'] as int? ?? (wVal * 20).round().clamp(2, 12),
      rows: json['rows'] as int? ?? (hVal * 20).round().clamp(2, 12),
      description: json['description']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'icon': icon,
    'x': x,
    'y': y,
    'w': w,
    'h': h,
    'cols': cols,
    'rows': rows,
    'description': description,
  };

  int get totalBricks => cols * rows;
  double get sqFt => totalBricks / 10.0;
}

class _InteractiveFloorPlanDemo extends StatefulWidget {
  final List<_FloorPlanRoomDef>? customRooms;

  const _InteractiveFloorPlanDemo({super.key, this.customRooms});

  @override
  State<_InteractiveFloorPlanDemo> createState() => _InteractiveFloorPlanDemoState();
}

class _InteractiveFloorPlanDemoState extends State<_InteractiveFloorPlanDemo> {
  static const int _pricePerBrick = 150; // 10 bricks = 1 sq.ft. (₹1,500)

  // Architectural Default Room Definitions (fallback when dynamic layout is not provided)
  static const List<_FloorPlanRoomDef> _defaultRooms = [
    _FloorPlanRoomDef(
      id: 'kitchen',
      name: 'Open Kitchen',
      icon: '🍳',
      x: 0.35,
      y: 0.10,
      w: 0.25,
      h: 0.20,
      cols: 5,
      rows: 4,
      description: 'Open modern kitchen with breakfast bar & pantry storage',
    ),
    _FloorPlanRoomDef(
      id: 'dining',
      name: 'Dining Hall',
      icon: '🍽️',
      x: 0.37,
      y: 0.33,
      w: 0.22,
      h: 0.17,
      cols: 4,
      rows: 3,
      description: 'Central 6-seater dining table for wedding celebrations & family meals',
    ),
    _FloorPlanRoomDef(
      id: 'living',
      name: 'Living Room',
      icon: '🛋️',
      x: 0.13,
      y: 0.52,
      w: 0.36,
      h: 0.22,
      cols: 6,
      rows: 4,
      description: 'L-shaped sectional lounge & garden view where family gathers',
    ),
    _FloorPlanRoomDef(
      id: 'sitout',
      name: 'Sitout Patio',
      icon: '🌿',
      x: 0.16,
      y: 0.76,
      w: 0.32,
      h: 0.12,
      cols: 5,
      rows: 2,
      description: 'Welcoming outdoor verandah and entryway steps',
    ),
    _FloorPlanRoomDef(
      id: 'master',
      name: 'Master Suite',
      icon: '🛏️',
      x: 0.08,
      y: 0.28,
      w: 0.25,
      h: 0.22,
      cols: 5,
      rows: 4,
      description: 'Spacious master bedroom with workspace desk, dress & en-suite bath',
    ),
    _FloorPlanRoomDef(
      id: 'master_bath',
      name: 'Master Bath',
      icon: '🚿',
      x: 0.08,
      y: 0.10,
      w: 0.24,
      h: 0.16,
      cols: 4,
      rows: 3,
      description: 'En-suite bath, vanity counter and walk-in wardrobe',
    ),
    _FloorPlanRoomDef(
      id: 'bed2',
      name: 'Guest Bedroom',
      icon: '🛌',
      x: 0.63,
      y: 0.10,
      w: 0.29,
      h: 0.26,
      cols: 5,
      rows: 4,
      description: 'Upper bedroom with walk-in wardrobe, study desk & attached bath',
    ),
    _FloorPlanRoomDef(
      id: 'bed3',
      name: 'Garden Suite',
      icon: '🪴',
      x: 0.63,
      y: 0.39,
      w: 0.29,
      h: 0.23,
      cols: 5,
      rows: 4,
      description: 'Ground bedroom overlooking landscaped courtyard with dress & bath',
    ),
    _FloorPlanRoomDef(
      id: 'porch',
      name: 'Car Porch',
      icon: '🚗',
      x: 0.59,
      y: 0.65,
      w: 0.33,
      h: 0.23,
      cols: 5,
      rows: 4,
      description: 'Covered parking porch and entryway for family vehicles',
    ),
  ];

  List<_FloorPlanRoomDef> get _rooms => widget.customRooms ?? _defaultRooms;

  // Gifted bricks store format: "${roomId}_${col}_${row}"
  final Set<String> _giftedBricks = {};
  final Set<String> _hiddenRoomIds = {}; // Floating room names hidden by user; auto-restored on app reopen
  String _selectedRoomId = 'living';

  @override
  void initState() {
    super.initState();
    _selectedRoomId = _rooms.isNotEmpty ? _rooms.first.id : 'living';
    // Pre-fill starter bricks if using default demo rooms
    if (widget.customRooms == null) {
      for (int c = 0; c < 3; c++) {
        for (int r = 0; r < 3; r++) {
          _giftedBricks.add('living_${c}_$r');
        }
      }
      for (int c = 0; c < 2; c++) {
        _giftedBricks.add('kitchen_${c}_0');
        _giftedBricks.add('master_${c}_1');
      }
    }
  }

  int get _totalHouseBricks => _rooms.fold(0, (sum, r) => sum + r.totalBricks);
  int get _fundedBricksCount => _giftedBricks.length;
  double get _fundedSqFt => _fundedBricksCount / 10.0;
  double get _totalSqFt => _totalHouseBricks / 10.0;
  int get _totalAmount => _fundedBricksCount * _pricePerBrick;
  double get _progress => _totalHouseBricks == 0 ? 0.0 : _fundedBricksCount / _totalHouseBricks;

  int _fundedBricksInRoom(String roomId) {
    return _giftedBricks.where((k) => k.startsWith('${roomId}_')).length;
  }

  void _toggleBrick(String roomId, int col, int row) {
    HapticFeedback.lightImpact();
    final key = '${roomId}_${col}_$row';
    setState(() {
      _selectedRoomId = roomId;
      if (_giftedBricks.contains(key)) {
        _giftedBricks.remove(key);
      } else {
        _giftedBricks.add(key);
      }
    });
  }

  void _fillAll() {
    HapticFeedback.heavyImpact();
    setState(() {
      for (final room in _rooms) {
        for (int c = 0; c < room.cols; c++) {
          for (int r = 0; r < room.rows; r++) {
            _giftedBricks.add('${room.id}_${c}_$r');
          }
        }
      }
    });
  }

  void _reset() {
    HapticFeedback.lightImpact();
    setState(() {
      _giftedBricks.clear();
      _hiddenRoomIds.clear();
      _selectedRoomId = _rooms.isNotEmpty ? _rooms.first.id : 'living';
    });
  }

  void _handleCanvasTap(Offset localOffset, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final normX = localOffset.dx / size.width;
    final normY = localOffset.dy / size.height;

    // Check which room was tapped and toggle the specific brick
    for (final room in _rooms) {
      if (normX >= room.x &&
          normX <= (room.x + room.w) &&
          normY >= room.y &&
          normY <= (room.y + room.h)) {
        final relX = (normX - room.x) / room.w;
        final relY = (normY - room.y) / room.h;
        final col = (relX * room.cols).floor().clamp(0, room.cols - 1);
        final row = (relY * room.rows).floor().clamp(0, room.rows - 1);
        _toggleBrick(room.id, col, row);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.palePine, // Warm luxury ivory matching WhyGiftSqFtScreen
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppTheme.deepBurgundy.withValues(alpha: 0.22),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.deepBurgundy.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Header (Zero overflow)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        const Icon(Icons.architecture_rounded, color: AppTheme.deepBurgundy, size: 18),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Floor Plan Visualizer',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.deepBurgundy,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.deepBurgundy.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.35)),
                    ),
                    child: Text(
                      '$_fundedBricksCount / $_totalHouseBricks bricks',
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.deepBurgundy,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Tap square feet or individual bricks to simulate blessings building their future home:',
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  color: AppTheme.deepBurgundy.withValues(alpha: 0.82),
                ),
              ),
              const SizedBox(height: 14),

              // 2. Vector Architectural Floor Plan Canvas
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAF4EE), // Pure luxury ivory architectural canvas
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.25), width: 1.2),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.deepBurgundy.withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: AspectRatio(
                    aspectRatio: 0.72,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final w = constraints.maxWidth;
                        final h = constraints.maxHeight;
                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            GestureDetector(
                              onTapUp: (details) =>
                                  _handleCanvasTap(details.localPosition, constraints.biggest),
                              child: CustomPaint(
                                size: constraints.biggest,
                                painter: _FloorPlanCanvasPainter(
                                  rooms: _rooms,
                                  giftedBricks: _giftedBricks,
                                  selectedRoomId: _selectedRoomId,
                                ),
                              ),
                            ),
                            // Floating interactive Room Name badges with small close button
                            for (final room in _rooms)
                              if (!_hiddenRoomIds.contains(room.id))
                                Positioned(
                                  left: (room.x + room.w / 2) * w,
                                  top: (room.y + room.h / 2) * h,
                                  child: FractionalTranslation(
                                    translation: const Offset(-0.5, -0.5),
                                    child: _buildFloatingRoomBadge(room, w, h),
                                  ),
                                ),

                            // Top-right restore button if any room names are dismissed
                            if (_hiddenRoomIds.isNotEmpty)
                              Positioned(
                                top: 8,
                                right: 8,
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    setState(() => _hiddenRoomIds.clear());
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFAF4EE).withValues(alpha: 0.95),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.30), width: 0.8),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppTheme.deepBurgundy.withValues(alpha: 0.10),
                                          blurRadius: 4,
                                          offset: const Offset(0, 1.5),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.visibility_outlined, size: 11, color: AppTheme.deepBurgundy),
                                        const SizedBox(width: 3),
                                        Text(
                                          'Show Names',
                                          style: GoogleFonts.outfit(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.bold,
                                            color: AppTheme.deepBurgundy,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Overall Progress Bar
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: _progress.clamp(0.0, 1.0),
                  minHeight: 6,
                  backgroundColor: AppTheme.deepBurgundy.withValues(alpha: 0.12),
                  color: AppTheme.deepBurgundy,
                ),
              ),
              const SizedBox(height: 10),

              // 7. Simulated Gift Total & Global Controls
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total: ${Formatters.inr(_totalAmount * 100)}',
                          style: GoogleFonts.outfit(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.deepBurgundy,
                          ),
                        ),
                        Text(
                          '${_fundedSqFt.toStringAsFixed(1)} / ${_totalSqFt.toStringAsFixed(1)} sq.ft. funded (${(_progress * 100).toInt()}%)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.outfit(
                            fontSize: 10.5,
                            color: AppTheme.deepBurgundy.withValues(alpha: 0.65),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        onTap: _reset,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          child: Text(
                            'Reset',
                            style: GoogleFonts.outfit(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.deepBurgundy.withValues(alpha: 0.70),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: _fillAll,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.deepBurgundy.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.30)),
                          ),
                          child: Text(
                            'Fill All',
                            style: GoogleFonts.outfit(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.deepBurgundy,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
  }

  Widget _buildFloatingRoomBadge(_FloorPlanRoomDef room, double canvasW, double canvasH) {
    final isSelected = room.id == _selectedRoomId;
    final isSmallRoom = (room.w * canvasW < 90);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmallRoom ? 6 : 8,
        vertical: 3.5,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF4EE).withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSelected
              ? AppTheme.deepBurgundy
              : AppTheme.deepBurgundy.withValues(alpha: 0.35),
          width: isSelected ? 1.2 : 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.deepBurgundy.withValues(alpha: 0.16),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              setState(() {
                _selectedRoomId = room.id;
              });
            },
            child: Text(
              room.name,
              style: GoogleFonts.outfit(
                fontSize: isSmallRoom ? 8.5 : 9.8,
                fontWeight: FontWeight.w700,
                color: AppTheme.deepBurgundy,
                letterSpacing: 0.2,
              ),
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              HapticFeedback.lightImpact();
              setState(() {
                _hiddenRoomIds.add(room.id);
              });
            },
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.deepBurgundy.withValues(alpha: 0.12),
              ),
              child: const Icon(
                Icons.close_rounded,
                size: 9.5,
                color: AppTheme.deepBurgundy,
              ),
            ),
          ),
        ],
      ),
    );
  }

}

// ---------------------------------------------------------------------------
// ARCHITECTURAL VECTOR CANVAS PAINTER
// ---------------------------------------------------------------------------
class _FloorPlanCanvasPainter extends CustomPainter {
  final List<_FloorPlanRoomDef> rooms;
  final Set<String> giftedBricks;
  final String selectedRoomId;

  _FloorPlanCanvasPainter({
    required this.rooms,
    required this.giftedBricks,
    required this.selectedRoomId,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Paints
    final floorPaint = Paint()
      ..color = const Color(0xFFEFE8E1) // Warm soft ivory room floor
      ..style = PaintingStyle.fill;

    final wallShadowPaint = Paint()
      ..color = const Color(0xFF4A0A18).withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final wallPaint = Paint()
      ..color = const Color(0xFF4A0A18) // Crisp 3D extruded deep burgundy walls
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final brickUnselectedPaint = Paint()
      ..color = const Color(0xFFE2D9D0).withValues(alpha: 0.70)
      ..style = PaintingStyle.fill;

    final brickBorderPaint = Paint()
      ..color = const Color(0xFF4A0A18).withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    final brickGiftedPaint = Paint()
      ..color = const Color(0xFF8B122E) // Glowing rich velvet crimson gifted brick
      ..style = PaintingStyle.fill;

    final heartPaint = Paint()
      ..color = const Color(0xFFFAF4EE) // Ivory heart
      ..style = PaintingStyle.fill;

    // 1. Draw Room Floors and Interactive Bricks
    for (final room in rooms) {
      final roomRect = Rect.fromLTWH(room.x * w, room.y * h, room.w * w, room.h * h);

      // Room floor
      canvas.drawRRect(RRect.fromRectAndRadius(roomRect, const Radius.circular(8)), floorPaint);

      // Selected Room Highlight Glow
      if (room.id == selectedRoomId) {
        final highlightPaint = Paint()
          ..color = const Color(0xFF8B122E).withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8;
        canvas.drawRRect(
            RRect.fromRectAndRadius(roomRect.inflate(2), const Radius.circular(9)), highlightPaint);
      }

      // Draw Bricks Grid inside Room
      final brickWidth = roomRect.width / room.cols;
      final brickHeight = roomRect.height / room.rows;
      const padding = 1.2;

      for (int c = 0; c < room.cols; c++) {
        for (int r = 0; r < room.rows; r++) {
          final brickRect = Rect.fromLTWH(
            roomRect.left + c * brickWidth + padding,
            roomRect.top + r * brickHeight + padding,
            brickWidth - padding * 2,
            brickHeight - padding * 2,
          );
          final key = '${room.id}_${c}_$r';
          final isGifted = giftedBricks.contains(key);

          if (isGifted) {
            canvas.drawRRect(
              RRect.fromRectAndRadius(brickRect, const Radius.circular(3)),
              brickGiftedPaint,
            );
            // Draw tiny center dot / heart in gifted brick
            canvas.drawCircle(brickRect.center, 1.8, heartPaint);
          } else {
            canvas.drawRRect(
              RRect.fromRectAndRadius(brickRect, const Radius.circular(3)),
              brickUnselectedPaint,
            );
            canvas.drawRRect(
              RRect.fromRectAndRadius(brickRect, const Radius.circular(3)),
              brickBorderPaint,
            );
          }
        }
      }
    }

    // 4. Draw Architectural 3D Extruded Walls
    // Draw 3D shadow first
    canvas.save();
    canvas.translate(2.5, 3.0);
    _drawWallPaths(canvas, rooms, w, h, wallShadowPaint);
    canvas.restore();

    // Draw main white/champagne walls
    _drawWallPaths(canvas, rooms, w, h, wallPaint);
  }

  void _drawWallPaths(
      Canvas canvas, List<_FloorPlanRoomDef> rooms, double w, double h, Paint paint) {
    for (final room in rooms) {
      final r = Rect.fromLTWH(room.x * w, room.y * h, room.w * w, room.h * h);
      // Leave doorways open by drawing segments
      final path = Path();
      // Top wall
      path.moveTo(r.left, r.top);
      path.lineTo(r.left + r.width * 0.75, r.top);
      // Right wall
      path.moveTo(r.right, r.top);
      path.lineTo(r.right, r.bottom);
      // Bottom wall
      path.moveTo(r.right, r.bottom);
      path.lineTo(r.left + r.width * 0.35, r.bottom);
      // Left wall
      path.moveTo(r.left, r.bottom);
      path.lineTo(r.left, r.top + r.height * 0.30);

      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _FloorPlanCanvasPainter old) {
    return old.giftedBricks != giftedBricks || old.selectedRoomId != selectedRoomId;
  }
}

// ---------------------------------------------------------------------------
// 2. REGISTER MARRIAGE TAB
// ---------------------------------------------------------------------------
class _RegisterMarriageTab extends StatelessWidget {
  final User user;
  final VoidCallback onRegistered;

  const _RegisterMarriageTab({required this.user, required this.onRegistered});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(18, 12, 18, 0),
          child: _BrandHeader(),
        ),
        Expanded(
          child: RegisterMarriageFlow(
            initialPhone: user.phone,
            includeBottomNavSpacer: true,
            onCompleted: onRegistered,
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 3. INVITATIONS TAB
// ---------------------------------------------------------------------------
class _InvitationsTab extends ConsumerStatefulWidget {
  final Session session;

  const _InvitationsTab({required this.session});

  @override
  ConsumerState<_InvitationsTab> createState() => _InvitationsTabState();
}

class _InvitationsTabState extends ConsumerState<_InvitationsTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final session = ref.watch(authProvider).value ?? widget.session;
    final user = session.user;
    final weddings = session.weddings;

    return RefreshIndicator(
      color: AppTheme.deepBurgundy,
      backgroundColor: AppTheme.champagneCream,
      onRefresh: () async {
        await ref.read(authProvider.notifier).reload();
        final currentWeddings = ref.read(authProvider).value?.weddings ?? widget.session.weddings;
        for (final w in currentWeddings) {
          ref.invalidate(registryProvider(w.slug));
          ref.invalidate(micrositeProvider(w.slug));
        }
      },
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        children: [
          const _BrandHeader(),
          const SizedBox(height: 12),

          // Refined Page Header
          Row(
            children: [
              Container(
                width: 3.5,
                height: 15,
                decoration: BoxDecoration(
                  color: AppTheme.deepBurgundy,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Invitations & Celebrations',
                style: GoogleFonts.cinzel(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.deepBurgundy,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Padding(
            padding: const EdgeInsets.only(left: 11.5),
            child: Text(
              'Weddings you are invited to or participating in',
              style: GoogleFonts.outfit(
                color: AppTheme.deepBurgundy.withValues(alpha: 0.65),
                fontSize: 11.5,
              ),
            ),
          ),
          const SizedBox(height: 14),

          if (weddings.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 32),
              decoration: BoxDecoration(
                color: AppTheme.palePine,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.22), width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.deepBurgundy.withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  const Icon(Icons.mail_outline_rounded, color: AppTheme.deepBurgundy, size: 48),
                  const SizedBox(height: 14),
                  Text(
                    'No invitations yet',
                    style: GoogleFonts.playfairDisplay(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Celebrations will appear here once the couple adds ${user.phone} to their guest list.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(color: AppTheme.deepBurgundy.withValues(alpha: 0.72), fontSize: 13, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Pull down to refresh anytime.',
                    style: GoogleFonts.outfit(color: AppTheme.deepBurgundy, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            )
          else
            ...weddings.map((w) => _WeddingCard(wedding: w)),

          // Space for floating glass navbar
          const SizedBox(height: 110),
        ],
      ),
    );
  }

}

// ---------------------------------------------------------------------------
// 4. PROFILE TAB
// ---------------------------------------------------------------------------
class _ProfileTab extends ConsumerStatefulWidget {
  final User user;
  final Session session;

  const _ProfileTab({required this.user, required this.session});

  @override
  ConsumerState<_ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends ConsumerState<_ProfileTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  String get _initials {
    final name = widget.user.name?.trim();
    if (name == null || name.isEmpty) return 'U';
    final parts = name.split(' ');
    if (parts.length >= 2 && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts[0][0].toUpperCase();
  }

  void _showSignOutDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF4A0A18),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppTheme.lightGold.withValues(alpha: 0.35)),
        ),
        title: Text('Sign out', style: GoogleFonts.cinzel(color: AppTheme.lightGold, fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to sign out?', style: GoogleFonts.outfit(color: AppTheme.palePine)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cancel', style: GoogleFonts.outfit(color: AppTheme.palePine.withValues(alpha: 0.70))),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              ref.read(authProvider.notifier).signOut();
            },
            child: Text('Sign out', style: GoogleFonts.outfit(color: const Color(0xFFFF8A80), fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF4A0A18),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppTheme.lightGold.withValues(alpha: 0.35)),
        ),
        title: Text('Plot Their Future', style: GoogleFonts.cinzel(color: AppTheme.lightGold, fontWeight: FontWeight.bold)),
        content: Text(
          'Skip boxed gifts, gift a square foot!\nPrivate wedding microsites with RSVPs, WhatsApp invitations, and an escrow-backed home registry.',
          style: GoogleFonts.outfit(color: AppTheme.palePine.withValues(alpha: 0.85), height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('OK', style: GoogleFonts.outfit(color: AppTheme.lightGold, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final user = widget.user;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      children: [
        const _BrandHeader(),
        const SizedBox(height: 18),

        // 1. Minimized, Modern & Minimal Profile Card (with integrated Logout, no verified badge)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppTheme.palePine, // Warm luxury ivory card
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.22), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: AppTheme.deepBurgundy.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              // Compact Avatar
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF8B1538), Color(0xFF4A0A18)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.35), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.deepBurgundy.withValues(alpha: 0.15),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  _initials,
                  style: GoogleFonts.cinzel(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.palePine,
                  ),
                ),
              ),
              const SizedBox(width: 14),

              // Name & Phone
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      user.name ?? 'Guest User',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.deepBurgundy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.phone,
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        color: AppTheme.deepBurgundy.withValues(alpha: 0.70),
                      ),
                    ),
                  ],
                ),
              ),

              // Logout Button inside Profile Card
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _showSignOutDialog(context),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD32F2F).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFD32F2F).withValues(alpha: 0.35),
                        width: 1.0,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.logout_rounded, color: Color(0xFFD32F2F), size: 14),
                        const SizedBox(width: 4),
                        Text(
                          'Logout',
                          style: GoogleFonts.outfit(
                            color: const Color(0xFFD32F2F),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 2. Single Unified Menu Card (All 3 items combined in one card)
        Container(
          decoration: BoxDecoration(
            color: AppTheme.palePine, // Warm luxury ivory card
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.22), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: AppTheme.deepBurgundy.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              _ProfileMenuItem(
                icon: Icons.lightbulb_outline_rounded,
                title: 'Why gift a square foot',
                subtitle: 'Learn about registry, escrow & symbolic gifting',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WhyGiftSqFtScreen())),
              ),
              Divider(
                height: 1,
                thickness: 0.8,
                color: AppTheme.deepBurgundy.withValues(alpha: 0.10),
                indent: 56,
                endIndent: 16,
              ),
              _ProfileMenuItem(
                icon: Icons.security_rounded,
                title: 'Escrow, tax & privacy FAQ',
                subtitle: 'Bank-grade safety, donor privacy & legal structure',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SecurityFaqScreen())),
              ),
              Divider(
                height: 1,
                thickness: 0.8,
                color: AppTheme.deepBurgundy.withValues(alpha: 0.10),
                indent: 56,
                endIndent: 16,
              ),
              _ProfileMenuItem(
                icon: Icons.info_outline_rounded,
                title: 'About Plot Their Future',
                subtitle: 'v1.0.0 • The wedding gift that becomes their forever',
                onTap: () => _showAboutDialog(context),
              ),
            ],
          ),
        ),

        // Space for floating glass navbar
        const SizedBox(height: 110),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// PROFILE MENU ITEM (Row inside unified menu card)
// ---------------------------------------------------------------------------
class _ProfileMenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ProfileMenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppTheme.deepBurgundy.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppTheme.deepBurgundy, size: 20),
      ),
      title: Text(
        title,
        style: GoogleFonts.outfit(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppTheme.deepBurgundy,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: GoogleFonts.outfit(
          fontSize: 12,
          color: AppTheme.deepBurgundy.withValues(alpha: 0.65),
        ),
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: AppTheme.deepBurgundy.withValues(alpha: 0.40),
        size: 20,
      ),
    );
  }

}

// ---------------------------------------------------------------------------
// SHARED CARDS
// ---------------------------------------------------------------------------

class _WeddingCard extends StatelessWidget {
  final AccessibleWedding wedding;

  const _WeddingCard({required this.wedding});

  @override
  Widget build(BuildContext context) {
    final cover = AppConfig.resolveMediaUrl(wedding.coverPhotoUrl);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: AppTheme.palePine,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => WeddingScreen(slug: wedding.slug)),
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.22), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.deepBurgundy.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
              child: SizedBox(
                height: 150,
                child: cover != null
                    ? Image.network(
                        cover,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _fallbackCover(wedding),
                      )
                    : _fallbackCover(wedding),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          wedding.couple,
                          style: GoogleFonts.playfairDisplay(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          wedding.weddingDate != null ? Formatters.dateLong(wedding.weddingDate!) : 'Date to be announced',
                          style: GoogleFonts.outfit(color: AppTheme.deepBurgundy.withValues(alpha: 0.70), fontSize: 13),
                        ),
                        if (wedding.approvalStatus != null && wedding.approvalStatus != 'APPROVED') ...[
                          const SizedBox(height: 2),
                          Text(
                            wedding.approvalStatus!.replaceAll('_', ' '),
                            style: GoogleFonts.outfit(fontSize: 12, color: AppTheme.deepBurgundy, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.deepBurgundy.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.28)),
                    ),
                    child: Text(
                      _roleLabels[wedding.role] ?? wedding.role,
                      style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    ),
    );
  }

  Widget _fallbackCover(AccessibleWedding w) {
    return Container(
      decoration: const BoxDecoration(gradient: AppTheme.maroonGradient),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.favorite_rounded, color: AppTheme.champagneCream, size: 28),
            const SizedBox(height: 6),
            Text(
              w.couple,
              style: GoogleFonts.cinzel(fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.palePine),
            ),
          ],
        ),
      ),
    );
  }
}


class _ApprovedFloorPlanSection extends StatelessWidget {
  final Session session;

  const _ApprovedFloorPlanSection({required this.session});

  @override
  Widget build(BuildContext context) {
    final approved = session.weddings.where((w) => w.approvalStatus == 'APPROVED' || w.approvalStatus == null).toList();
    if (approved.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppTheme.palePine,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.22), width: 1.2),
        ),
        child: Row(
          children: [
            const Icon(Icons.hourglass_top_rounded, color: AppTheme.deepBurgundy, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Floor Plan Pending Approval',
                    style: GoogleFonts.cinzel(fontSize: 14.5, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Once an admin approves your marriage registration and assigns a flat, your live floor plan will appear here.',
                    style: GoogleFonts.outfit(fontSize: 12, color: AppTheme.deepBurgundy.withValues(alpha: 0.72), height: 1.35),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        for (int i = 0; i < approved.length; i++) ...[
          if (i > 0) const SizedBox(height: 20),
          _SingleWeddingFloorPlanCard(wedding: approved[i]),
        ],
      ],
    );
  }
}

class _SingleWeddingFloorPlanCard extends ConsumerWidget {
  final AccessibleWedding wedding;

  const _SingleWeddingFloorPlanCard({required this.wedding});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final registryAsync = ref.watch(registryProvider(wedding.slug));
    final micrositeAsync = ref.watch(micrositeProvider(wedding.slug));
    final site = micrositeAsync.value;

    Widget? coupleShowcase;
    if (site != null) {
      final w = site.wedding;
      final coverUrl = AppConfig.resolveMediaUrl(
        w.coverPhotoUrl ?? (w.cardImageUrl != null && !w.cardImageUrl!.toLowerCase().endsWith('.pdf') ? w.cardImageUrl : null),
      );
      final videoUrl = AppConfig.resolveMediaUrl(w.videoInviteUrl);
      final cardUrl = AppConfig.resolveMediaUrl(w.cardImageUrl);

      coupleShowcase = Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: AppTheme.palePine,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.22), width: 1.2),
          boxShadow: [
            BoxShadow(color: AppTheme.deepBurgundy.withValues(alpha: 0.08), blurRadius: 14, offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (coverUrl != null)
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(21)),
                child: SizedBox(
                  height: 190,
                  child: Image.network(
                    coverUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          w.couple,
                          style: GoogleFonts.cinzel(fontSize: 19, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy),
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => WeddingScreen(slug: wedding.slug)),
                        ),
                        child: Text('Open', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy)),
                      ),
                    ],
                  ),
                  if (w.city != null || w.weddingDate != null)
                    Text(
                      [
                        if (w.weddingDate != null) Formatters.dateLong(w.weddingDate!),
                        if (w.city != null && w.city!.isNotEmpty) w.city!,
                      ].join(' • '),
                      style: GoogleFonts.outfit(fontSize: 12.5, color: AppTheme.deepBurgundy.withValues(alpha: 0.72)),
                    ),
                  if (w.welcomeNote != null && w.welcomeNote!.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      w.welcomeNote!,
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 13.5,
                        fontStyle: FontStyle.italic,
                        height: 1.45,
                        color: AppTheme.deepBurgundy.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                  if (videoUrl != null || cardUrl != null) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (videoUrl != null)
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.deepBurgundy,
                              foregroundColor: AppTheme.palePine,
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            ),
                            onPressed: () => showInAppVideoPlayer(context, videoUrl, title: '${w.firstNames} • Video'),
                            icon: const Icon(Icons.play_circle_outline, size: 18),
                            label: Text('Watch Video', style: GoogleFonts.outfit(fontSize: 12.5, fontWeight: FontWeight.w600)),
                          ),
                        if (cardUrl != null)
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.deepBurgundy,
                              side: BorderSide(color: AppTheme.deepBurgundy.withValues(alpha: 0.5)),
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            ),
                            onPressed: () => showInAppInvitationCard(context, cardUrl, title: '${w.firstNames} • Invitation'),
                            icon: const Icon(Icons.card_membership_outlined, size: 17),
                            label: Text('Invitation Card', style: GoogleFonts.outfit(fontSize: 12.5, fontWeight: FontWeight.w600)),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (coupleShowcase != null) coupleShowcase,
        registryAsync.when(
      loading: () => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.palePine,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.2)),
        ),
        child: const Center(child: CircularProgressIndicator(color: AppTheme.deepBurgundy)),
      ),
      error: (_, __) => const SizedBox.shrink(),
      data: (reg) {
        if (reg.rooms.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.palePine,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppTheme.deepBurgundy.withValues(alpha: 0.22), width: 1.2),
            ),
            child: Row(
              children: [
                const Icon(Icons.architecture_rounded, color: AppTheme.deepBurgundy, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${wedding.couple} • Floor Plan Setting Up',
                        style: GoogleFonts.cinzel(fontSize: 14.5, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Your flat layout is being configured. Pull down to refresh.',
                        style: GoogleFonts.outfit(fontSize: 12, color: AppTheme.deepBurgundy.withValues(alpha: 0.72), height: 1.35),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh_rounded, color: AppTheme.deepBurgundy),
                  tooltip: 'Refresh floor plan',
                  onPressed: () => ref.invalidate(registryProvider(wedding.slug)),
                ),
              ],
            ),
          );
        }

        return ArchitecturalFloorPlanWidget(
          rooms: reg.rooms,
          title: '${wedding.couple} • Floor Plan',
          subtitle: 'Live room-by-room gift progress',
          onRoomTap: (_) => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => WeddingScreen(slug: wedding.slug)),
          ),
        );
      },
    ),
    ],
    );
  }
}
