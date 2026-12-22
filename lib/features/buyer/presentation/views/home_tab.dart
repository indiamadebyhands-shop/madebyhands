import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:madebyhands/features/buyer/domain/entities/product.dart';
import 'package:madebyhands/features/buyer/domain/entities/saved_address.dart';
import 'package:madebyhands/features/buyer/presentation/bloc/buyer_bloc.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/arch_backdrop.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/product_card.dart';
import 'package:madebyhands/features/stories/presentation/stories_section.dart';

class HomeTab extends StatefulWidget {
  final String userName;
  final String userId;
  final ValueChanged<Product> onProductTap;
  final VoidCallback onBrowseAll;
  final ValueChanged<String>? onSearchSubmitted;
  final ValueChanged<String>? onCategoryTap;
  final SavedAddress? selectedAddress;
  final VoidCallback? onAddressTap;
  final VoidCallback? onProfileTap;
  final int unreadNotificationCount;
  final VoidCallback onNotificationsTap;

  /// Point the first-time tour at the search bar and the bell.
  final GlobalKey? searchKey;
  final GlobalKey? notificationsKey;

  const HomeTab({
    super.key,
    this.searchKey,
    this.notificationsKey,
    required this.userName,
    required this.userId,
    required this.onProductTap,
    required this.onBrowseAll,
    this.onSearchSubmitted,
    this.onCategoryTap,
    this.selectedAddress,
    this.onAddressTap,
    this.onProfileTap,
    required this.unreadNotificationCount,
    required this.onNotificationsTap,
  });

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  static const List<String> _homeCategoryOrder = [
    'Paintings, Drawing, Fine Art & Traditional Art',
    'Digital Art, Illustration, Design & Photography',
    'Pottery, Ceramics, Clay & Sculpture',
    'Textile, Fiber, Embroidery, Toys & Dolls',
    'Fashion, Jewellery & Wearables',
    'Home Décor & Lifestyle',
    'Wood, Metal, Leather & Natural Crafts',
    'Paper, Books & Stationery',
    'Handicrafts & Artisan Goods',
    'Resin & Mixed-Material Art',
    'Other Creative Works',
  ];

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _homeSearchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  final GlobalKey _overlayKey = GlobalKey();
  double _overlayBottom = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _searchFocusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (mounted) {
      setState(() {});
    }
  }

  void _onScroll() {
    if (mounted) {
      setState(() {});
    }
  }

  void _measureOverlay() {
    final box = _overlayKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return;
    final bottom = box.localToGlobal(Offset(0, box.size.height)).dy;
    if ((bottom - _overlayBottom).abs() > 0.5) {
      setState(() => _overlayBottom = bottom);
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _homeSearchController.dispose();
    _searchFocusNode.removeListener(_onFocusChange);
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _openSearch() {
    widget.onBrowseAll();
  }

  void _submitSearch() {
    final query = _homeSearchController.text.trim();
    if (query.isEmpty) {
      _openSearch();
    } else {
      widget.onSearchSubmitted?.call(query);
    }
  }

  void _openCategory(String category) {
    final onCategoryTap = widget.onCategoryTap;
    onCategoryTap == null ? _openSearch() : onCategoryTap(category);
  }

  @override
  Widget build(BuildContext context) {
    final firstName = widget.userName.trim().isEmpty
        ? 'there'
        : widget.userName.trim().split(' ').first;

    final scrollOffset = _scrollController.hasClients
        ? _scrollController.offset
        : 0.0;

    const storiesScrollThreshold = 290.0;
    const brandingCollapseDistance = 150.0;

    final collapseProgress =
        ((scrollOffset - storiesScrollThreshold) / brandingCollapseDistance)
            .clamp(0.0, 1.0);

    final brandingHeightFactor = 1.0 - collapseProgress;
    final brandingOpacity = 1.0 - collapseProgress;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _measureOverlay();
    });

    final fadeStrength = (scrollOffset / 40.0).clamp(0.0, 1.0);

    // The arch starts just under the status bar; the header follows it down
    // so the logo sits inside the crown.
    final headerInset = ArchBackdrop.headerInset(context);

    return Scaffold(
      backgroundColor: const Color(0xFFFAF6EE),
      body: Stack(
        // Fill the screen even when there is little to scroll.
        fit: StackFit.expand,
        children: [
          // 1. Background frame overlay
          const Positioned.fill(child: ArchBackdrop()),

          // 2. Scrollable Body
          ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (bounds) {
              final h = bounds.height;
              final searchBottom = _overlayBottom.clamp(0.0, h);
              final hiddenUntil = searchBottom - 22.0 * fadeStrength;
              final visibleFrom = searchBottom + 38.0 * fadeStrength;
              final s1 = (hiddenUntil / h).clamp(0.0, 1.0);
              final s2 = (visibleFrom / h).clamp(0.0, 1.0);
              return LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: const [
                  Colors.transparent,
                  Colors.transparent,
                  Colors.black,
                  Colors.black,
                ],
                stops: [0.0, s1, s2, 1.0],
              ).createShader(bounds);
            },
            child: SafeArea(
              bottom: false,
              child: SingleChildScrollView(
                controller: _scrollController,
                key: const PageStorageKey('buyer-home-scroll'),
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 28.0),
                // On wide screens the arch stops growing, so the content is
                // held to the same width and stays inside it.
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: ArchBackdrop.defaultMaxArchWidth - 56.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(height: 244.0 + headerInset),
                        const StoriesSection(),
                        const SizedBox(height: 18),
                        _buildCategoryDivider(),
                        const SizedBox(height: 14),
                        _buildCategoryProductSections(),
                        const SizedBox(height: 36),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // 3. Fixed/Sticky Top Overlay
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: 1.0,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: ArchBackdrop.defaultMaxArchWidth,
                  ),
                  child: Column(
                    // key removed from here
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // FIXED: logo + MADE BY HANDS text
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          28.0,
                          headerInset,
                          28.0,
                          0,
                        ),
                        child: _buildHeaderWithBrandingAndTopRightIcons(),
                      ),
                      const SizedBox(height: 2),

                      // COLLAPSING: Hello user, address, profile & notification icons
                      Transform.translate(
                        offset: const Offset(0, -30),
                        child: ClipRect(
                          child: Align(
                            alignment: Alignment.topCenter,
                            heightFactor: brandingHeightFactor,
                            child: Opacity(
                              opacity: brandingOpacity,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 28.0,
                                ),
                                child: _buildGreetingAndAddress(firstName),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Search Bar (lifts up as it gets pinned)
                      Transform.translate(
                        offset: Offset(0, -30.0 * collapseProgress),
                        child: Padding(
                          key: _overlayKey, // key now lives here
                          padding: const EdgeInsets.symmetric(horizontal: 28.0),
                          child: KeyedSubtree(
                            key: widget.searchKey,
                            child: _buildSearchBar(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderWithBrandingAndTopRightIcons() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/main_page_elements/mbh_logo.png',
            height: 65,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) =>
                const Icon(Icons.palette, size: 40, color: Color(0xFF8B261D)),
          ),
          Transform.translate(
            offset: const Offset(0, -25),
            child: Image.asset(
              'assets/main_page_elements/madebyhands_text.png',
              height: 75,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => Text(
                'MADE BY HANDS',
                style: GoogleFonts.montserrat(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                  color: const Color(0xFF8B261D),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGreetingAndAddress(String firstName) {
    final addressText = widget.selectedAddress == null
        ? 'Add a delivery address'
        : 'Deliver to: ${widget.selectedAddress!.formatted}';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Hello, $firstName',
                textAlign: TextAlign.left,
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF331818),
                ),
              ),
              const SizedBox(height: 1),
              InkWell(
                onTap: widget.onAddressTap,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 0,
                    vertical: 1,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.location_on,
                        size: 13,
                        color: Color(0xFF8B261D),
                      ),
                      const SizedBox(width: 2),
                      Flexible(
                        child: Text(
                          addressText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.questrial(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: const Color(0xFF5A4438),
                          ),
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.keyboard_arrow_down,
                        size: 14,
                        color: Color(0xFF8B261D),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: widget.onProfileTap,
              borderRadius: BorderRadius.circular(20),
              child: const Padding(
                padding: EdgeInsets.all(4.0),
                child: Icon(
                  Icons.account_circle_outlined,
                  color: Color(0xFF4A1F18),
                  size: 28,
                ),
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              key: widget.notificationsKey,
              tooltip: 'Open notifications',
              onPressed: widget.onNotificationsTap,
              visualDensity: VisualDensity.compact,
              icon: Badge(
                isLabelVisible: widget.unreadNotificationCount > 0,
                label: Text('${widget.unreadNotificationCount}'),
                child: const Icon(
                  Icons.notifications_none_rounded,
                  color: Color(0xFF4A1F18),
                  size: 26,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    final isFocused = _searchFocusNode.hasFocus;
    return Container(
      height: 40,
      decoration: ShapeDecoration(
        color: const Color(0xFFFFFAF0),
        shape: StadiumBorder(
          side: BorderSide(
            color: isFocused ? const Color(0xFF8B261D) : const Color(0xFFC49A6C),
            width: isFocused ? 2.0 : 1.5,
          ),
        ),
        shadows: [
          BoxShadow(
            color: const Color(0xFF6B1D1D).withValues(alpha: 0.10),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipPath(
        clipper: const ShapeBorderClipper(shape: StadiumBorder()),
        child: TextField(
          controller: _homeSearchController,
          focusNode: _searchFocusNode,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _submitSearch(),
          cursorColor: const Color(0xFF8B261D),
          style: GoogleFonts.montserrat(
            color: const Color(0xFF331818),
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: 'Search products or categories...',
            hintStyle: GoogleFonts.montserrat(
              color: const Color(0xFF8A7F73),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
            prefixIcon: IconButton(
              tooltip: 'Search products and categories',
              onPressed: _submitSearch,
              icon: const Icon(Icons.search, color: Color(0xFF8B261D), size: 18),
            ),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            errorBorder: InputBorder.none,
            focusedErrorBorder: InputBorder.none,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 11),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryDivider() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        'Categories',
        style: GoogleFonts.montserrat(
          fontSize: 17,
          fontWeight: FontWeight.w900,
          color: const Color(0xFF6B1D1D),
        ),
      ),
    );
  }

  Widget _buildCategoryProductSections() {
    return BlocBuilder<BuyerBloc, BuyerState>(
      buildWhen: (previous, current) =>
          previous.categories != current.categories ||
          previous.products != current.products ||
          previous.favoriteIds != current.favoriteIds ||
          previous.pendingFavoriteIds != current.pendingFavoriteIds,
      builder: (context, state) {
        final sections = <({String category, List<Product> products})>[];
        for (final category in _homeCategoryOrder) {
          final normalizedCategory = category.trim().toLowerCase();
          final products = state.products.where((product) {
            return product.allCategories.any(
              (productCategory) =>
                  productCategory.trim().toLowerCase() == normalizedCategory,
            );
          }).toList();
          if (products.isNotEmpty) {
            sections.add((category: category, products: products));
          }
        }

        if (sections.isEmpty) return const SizedBox.shrink();

        return Column(
          children: sections.map((section) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          section.category,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.montserrat(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF6B1D1D),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => _openCategory(section.category),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'See all',
                              style: GoogleFonts.montserrat(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF8B261D),
                              ),
                            ),
                            const SizedBox(width: 3),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 16,
                              color: Color(0xFF8B261D),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 225,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: section.products.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final product = section.products[index];
                        return SizedBox(
                          width: 145,
                          child: ProductCard(
                            product: product,
                            isSaved: state.favoriteIds.contains(product.id),
                            isUpdating: state.pendingFavoriteIds.contains(
                              product.id,
                            ),
                            onTap: () => widget.onProductTap(product),
                            onSave: () => context.read<BuyerBloc>().add(
                              BuyerToggleFavorite(
                                userId: widget.userId,
                                product: product,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
