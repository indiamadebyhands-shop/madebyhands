import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:madebyhands/core/constants/product_categories.dart';
import 'package:madebyhands/features/buyer/domain/entities/product.dart';
import 'package:madebyhands/features/buyer/domain/entities/public_creator.dart';
import 'package:madebyhands/features/buyer/domain/product_filter.dart';
import 'package:madebyhands/features/buyer/presentation/bloc/buyer_bloc.dart';
import 'package:madebyhands/features/buyer/presentation/theme/buyer_theme.dart';
import 'package:madebyhands/features/stories/domain/story.dart';
import 'package:madebyhands/features/stories/domain/story_repository.dart';
import 'package:madebyhands/features/web/web_icons.dart';
import 'package:madebyhands/features/web/web_kit.dart';
import 'package:madebyhands/features/web/web_products.dart';
import 'package:madebyhands/features/web/web_public_pages.dart';
import 'package:madebyhands/features/web/web_shell.dart';
import 'package:madebyhands/init_dependencies.dart';
import 'package:url_launcher/url_launcher.dart';

/// "Paintings, Drawing, …" becomes "Paintings".
String _shortCategory(String name) => name.split(',').first.trim();

/// The buyer's home page.
class WebHomePage extends StatefulWidget {
  final String userId;
  final String userName;

  const WebHomePage({super.key, required this.userId, required this.userName});

  @override
  State<WebHomePage> createState() => _WebHomePageState();
}

class _WebHomePageState extends State<WebHomePage> {
  final _search = TextEditingController();
  late final Stream<List<Story>> _stories = serviceLocator<StoryRepository>()
      .watchPublished();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<BuyerBloc, BuyerState>(
    buildWhen: (previous, current) =>
        previous.products != current.products ||
        previous.creators != current.creators ||
        previous.categories != current.categories,
    builder: (context, state) {
      final nav = WebNav.of(context);
      final live = [
        for (final product in state.products)
          if (product.inStock) product,
      ];
      final popular = const ProductFilter(
        sort: ProductSort.popular,
      ).apply(live);
      final categories = [
        for (final name in state.categories)
          if (live
                  .where(
                    (product) =>
                        productMatchesCategory(product.allCategories, name),
                  )
                  .length
              case final count when count > 0)
            (name: name, count: count),
      ].take(10).toList();
      return WebPage(
        padding: const EdgeInsets.only(top: 56),
        hero: _hero(nav, popular.firstOrNull, [
          for (final category in categories.take(4)) category.name,
        ]),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (categories.isNotEmpty) ...[
              WebSectionHead(
                eyebrow: 'Explore handmade',
                title: 'Categories',
                action: WebLink('Show all products', onTap: () => nav.shop()),
              ),
              WebGrid(
                columns: 5,
                children: [
                  for (final category in categories)
                    _CategoryCard(
                      name: _shortCategory(category.name),
                      count: category.count,
                      onTap: () => nav.shop(category: category.name),
                    ),
                ],
              ),
              const SizedBox(height: 64),
            ],
            StreamBuilder<List<Story>>(
              // Keeps listening when the categories appear above it.
              key: const ValueKey('stories'),
              stream: _stories,
              builder: (context, snapshot) {
                final stories = snapshot.data ?? const <Story>[];
                if (stories.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 64),
                  child: Column(
                    children: [
                      WebSectionHead(
                        eyebrow: 'Interesting facts & stories',
                        title: 'The hands behind the work',
                        action: WebLink('Read more', onTap: nav.stories),
                      ),
                      WebGrid(
                        columns: 3,
                        gap: 20,
                        children: [
                          for (final story in stories.take(3))
                            _StoryCard(story: story, all: stories),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
            WebSectionHead(
              eyebrow: 'Handpicked for you',
              title: 'Pieces worth keeping',
              action: WebButton(
                'Show all products',
                style: WebButtonStyle.outline,
                icon: WebGlyph.arrow,
                onPressed: () => nav.shop(),
              ),
            ),
            if (popular.isEmpty)
              const WebNote('No pieces are live right now. Check back soon.')
            else
              WebProductGrid(
                products: popular.take(8).toList(),
                userId: widget.userId,
                onTap: nav.product,
              ),
            if (state.creators.isNotEmpty) ...[
              const SizedBox(height: 64),
              WebSectionHead(
                eyebrow: 'Explore storefronts by creators',
                title: 'Discover verified artisans',
                action: WebLink('See all creators', onTap: nav.creators),
              ),
              WebGrid(
                columns: 3,
                children: [
                  for (final creator in state.creators.take(3))
                    _CreatorRow(
                      creator: creator,
                      pieces: live
                          .where((p) => p.creatorUid == creator.uid)
                          .length,
                      onTap: () => nav.creator(creator),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 64),
            const _Promises(),
          ],
        ),
      );
    },
  );

  Widget _hero(WebNav nav, Product? loved, List<String> shortcuts) {
    final name = widget.userName.trim();
    final first = name.isEmpty ? 'there' : name.split(RegExp(r'\s+')).first;
    void search() => nav.shop(query: _search.text.trim());
    return WebHero(
      glow: true,
      child: WebWidth(
        padding: const EdgeInsets.only(top: 64, bottom: 72),
        child: Row(
          children: [
            Expanded(
              flex: 105,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WebEyebrow(
                    'Made by hands',
                    tracking: 0.34,
                    color: WebColors.paper(0.8),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Hello $first,\nfind something made\njust for you.',
                    style: webDisplay(
                      MediaQuery.sizeOf(context).width >= 1200 ? 58 : 48,
                      height: 1.08,
                      color: WebColors.heroText,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 448),
                    child: Text(
                      'Paintings, pottery, textiles and small-batch craft '
                      'from independent artisans across India. Buy directly '
                      'from the person who made it.',
                      style: webSans(
                        15,
                        height: 1.625,
                        color: WebColors.paper(0.9),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Container(
                    constraints: const BoxConstraints(maxWidth: 512),
                    padding: const EdgeInsets.fromLTRB(20, 6, 6, 6),
                    decoration: const ShapeDecoration(
                      color: BuyerColors.field,
                      shape: StadiumBorder(),
                      shadows: [
                        BoxShadow(
                          color: Color(0xCC5C1A1A),
                          blurRadius: 30,
                          spreadRadius: -20,
                          offset: Offset(0, 14),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const WebIcon(
                          WebGlyph.search,
                          size: 16,
                          color: BuyerColors.gold,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _search,
                            onSubmitted: (_) => search(),
                            textInputAction: TextInputAction.search,
                            style: webSans(14, color: BuyerColors.ink),
                            decoration: InputDecoration(
                              isDense: true,
                              filled: false,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 8,
                              ),
                              hintText: 'Search paintings, pottery, textiles…',
                              hintStyle: webSans(14, color: BuyerColors.muted),
                            ),
                          ),
                        ),
                        WebButton('Search', onPressed: search),
                      ],
                    ),
                  ),
                  if (shortcuts.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final category in shortcuts)
                          WebHover(
                            onTap: () => nav.shop(category: category),
                            builder: (_, hovering) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 6,
                              ),
                              decoration: ShapeDecoration(
                                color: WebColors.paper(hovering ? 0.2 : 0.1),
                                shape: StadiumBorder(
                                  side: BorderSide(color: WebColors.paper(0.4)),
                                ),
                              ),
                              child: Text(
                                _shortCategory(category),
                                style: webSans(
                                  12,
                                  color: BuyerColors.paper,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 56),
            Expanded(
              flex: 95,
              child: LayoutBuilder(
                builder: (context, box) {
                  final width = (box.maxWidth - 20).clamp(240.0, 440.0);
                  return Center(
                    child: SizedBox(
                      width: width + 20,
                      child: Stack(
                        children: [
                          WebArch(
                            width: width,
                            child: loved == null
                                ? const Center(
                                    child: WebIcon(
                                      WebGlyph.spark,
                                      size: 40,
                                      color: BuyerColors.gold,
                                    ),
                                  )
                                : WebHover(
                                    onTap: () => nav.product(loved),
                                    label: loved.name,
                                    builder: (_, _) => WebProductPhoto(loved),
                                  ),
                          ),
                          if (loved != null)
                            Positioned(
                              left: 52,
                              right: 32,
                              bottom: 8,
                              child: _LovedCard(
                                product: loved,
                                onTap: () => nav.product(loved),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LovedCard extends StatelessWidget {
  final Product product;
  final VoidCallback onTap;

  const _LovedCard({required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) => WebCard(
    radius: 16,
    padding: const EdgeInsets.all(16),
    color: BuyerColors.card.withValues(alpha: 0.95),
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const WebEyebrow('Most loved right now', size: 10, tracking: 0.22),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: webDisplay(18),
                  ),
                  Text(
                    'by ${product.artisan}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: webSans(12, color: BuyerColors.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              rupees(product.price),
              style: webSans(
                14,
                color: BuyerColors.maroon,
                weight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _CategoryCard extends StatelessWidget {
  final String name;
  final int count;
  final VoidCallback onTap;

  const _CategoryCard({
    required this.name,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => WebCard(
    padding: const EdgeInsets.all(16),
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        WebEyebrow(counted(count, 'piece'), size: 9, tracking: 0.2),
        const SizedBox(height: 12),
        Text(name, style: webDisplay(17, height: 1.375)),
        const SizedBox(height: 12),
        const _ArrowText('Browse', size: 11),
      ],
    ),
  );
}

class _CreatorRow extends StatelessWidget {
  final PublicCreator creator;
  final int pieces;
  final VoidCallback onTap;

  const _CreatorRow({
    required this.creator,
    required this.pieces,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => WebCard(
    radius: 22,
    padding: const EdgeInsets.all(16),
    onTap: onTap,
    child: Row(
      children: [
        WebAvatar(
          url: creator.profileImage,
          name: creator.displayName,
          size: 64,
          border: Border.all(color: BuyerColors.goldSoft),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                creator.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: webDisplay(17, height: 1.4),
              ),
              Text(
                '${_place(creator)} · ${counted(pieces, 'piece')}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: webSans(12, color: BuyerColors.muted),
              ),
              const SizedBox(height: 4),
              const _ArrowText('Visit storefront', size: 11),
            ],
          ),
        ),
      ],
    ),
  );
}

String _place(PublicCreator creator) =>
    creator.location.trim().isEmpty ? 'India' : creator.location.trim();

class _ArrowText extends StatelessWidget {
  final String text;
  final double size;

  const _ArrowText(this.text, {this.size = 12});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Flexible(
        child: Text(
          text,
          style: webSans(
            size,
            color: BuyerColors.maroon,
            weight: FontWeight.w600,
          ),
        ),
      ),
      const SizedBox(width: 4),
      WebIcon(WebGlyph.arrow, size: size + 2, color: BuyerColors.maroon),
    ],
  );
}

class _Promises extends StatelessWidget {
  const _Promises();

  @override
  Widget build(BuildContext context) => WebCard(
    radius: 26,
    padding: const EdgeInsets.all(32),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (glyph, title, body) in const [
          (
            WebGlyph.shield,
            'Verified artisans',
            'Every storefront is reviewed before it goes live.',
          ),
          (
            WebGlyph.truck,
            'Shipped by the maker',
            'Tracking details come straight from the studio.',
          ),
          (
            WebGlyph.spark,
            'Secure payments',
            'Razorpay handles the money. Cards and UPI, no stored details.',
          ),
        ])
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WebBadgeIcon(glyph, size: 36),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: webSans(
                            13,
                            color: BuyerColors.ink,
                            weight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(body, style: webSans(12.5, height: 1.625)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

/// Every piece, with search, sorting and a panel of filters.
class WebShopPage extends StatefulWidget {
  final String userId;
  final String? category;
  final String? query;

  const WebShopPage({
    super.key,
    required this.userId,
    this.category,
    this.query,
  });

  @override
  State<WebShopPage> createState() => _WebShopPageState();
}

class _WebShopPageState extends State<WebShopPage> {
  late final _search = TextEditingController(text: widget.query);
  late String _query = widget.query ?? '';
  late ProductFilter _filter = ProductFilter(categories: {?widget.category});

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(Product product) {
    final needle = _query.trim().toLowerCase();
    return needle.isEmpty ||
        [
          product.name,
          product.artisan,
          product.categoryLabel,
          product.description,
        ].join(' ').toLowerCase().contains(needle);
  }

  void _toggleCategory(String name) => setState(() {
    final next = {..._filter.categories};
    if (!next.remove(name)) next.add(name);
    _filter = _filter.copyWith(categories: next);
  });

  void _clear() => setState(() {
    _search.clear();
    _query = '';
    _filter = ProductFilter(sort: _filter.sort);
  });

  @override
  Widget build(BuildContext context) => BlocBuilder<BuyerBloc, BuyerState>(
    buildWhen: (previous, current) =>
        previous.products != current.products ||
        previous.categories != current.categories,
    builder: (context, state) {
      final nav = WebNav.of(context);
      final products = _filter.apply(state.products.where(_matches));
      return WebPage(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WebPageTitle(
              eyebrow: 'Shop',
              title: _query.trim().isEmpty
                  ? 'All handmade pieces'
                  : 'Results for “${_query.trim()}”',
              subtitle:
                  '${counted(products.length, 'piece')} from independent '
                  'artisans',
            ),
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: WebSearchField(
                    controller: _search,
                    hint: 'Search products, categories or creators',
                    vertical: 13,
                    onChanged: (text) => setState(() => _query = text),
                  ),
                ),
                const SizedBox(width: 12),
                WebSelect<ProductSort>(
                  value: _filter.sort,
                  options: ProductSort.values,
                  labelOf: (sort) => sort.label,
                  onChanged: (sort) =>
                      setState(() => _filter = _filter.copyWith(sort: sort)),
                ),
              ],
            ),
            if (_filter.categories.isNotEmpty) ...[
              const SizedBox(height: 20),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final name in _filter.categories)
                    WebHover(
                      onTap: () => _toggleCategory(name),
                      label: 'Remove $name',
                      builder: (_, _) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: const ShapeDecoration(
                          color: BuyerColors.blush,
                          shape: StadiumBorder(),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              name,
                              style: webSans(
                                12,
                                color: BuyerColors.maroonDeep,
                                weight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const WebIcon(
                              WebGlyph.close,
                              size: 12,
                              color: BuyerColors.maroonDeep,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 24),
            WebColumns(
              sideFirst: true,
              sideWidth: 240,
              sticky: MediaQuery.sizeOf(context).height >= 1000,
              side: _filters(state.categories),
              main: products.isEmpty
                  ? WebEmpty(
                      title: 'No pieces found',
                      body: 'Try another search or change your filters.',
                      action: WebButton(
                        'Show all products',
                        style: WebButtonStyle.outline,
                        onPressed: _clear,
                      ),
                    )
                  : WebProductGrid(
                      products: products,
                      columns: MediaQuery.sizeOf(context).width >= 1200 ? 4 : 3,
                      userId: widget.userId,
                      onTap: nav.product,
                    ),
            ),
          ],
        ),
      );
    },
  );

  Widget _filters(List<String> categories) {
    Widget group(String title, List<Widget> lines) => Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WebEyebrow(title, tracking: 0.2),
          const SizedBox(height: 12),
          for (final line in lines)
            Padding(padding: const EdgeInsets.only(bottom: 8), child: line),
        ],
      ),
    );
    final filtered =
        _filter.sheetCount > 0 || _filter.inStockOnly || _query.isNotEmpty;
    return WebCard(
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          group('Category', [
            for (final name in categories)
              WebCheck(
                name,
                value: _filter.categories.contains(name),
                onTap: () => _toggleCategory(name),
              ),
          ]),
          group('Price', [
            for (final range in PriceRange.values.skip(1))
              WebCheck(
                range.label,
                value: _filter.price == range,
                onTap: () => setState(
                  () => _filter = _filter.copyWith(
                    price: _filter.price == range ? PriceRange.any : range,
                  ),
                ),
              ),
          ]),
          group('Availability', [
            WebCheck(
              'In stock only',
              value: _filter.inStockOnly,
              onTap: () => setState(
                () => _filter = _filter.copyWith(
                  inStockOnly: !_filter.inStockOnly,
                ),
              ),
            ),
            WebCheck(
              'Can be customised',
              value: _filter.customizableOnly,
              onTap: () => setState(
                () => _filter = _filter.copyWith(
                  customizableOnly: !_filter.customizableOnly,
                ),
              ),
            ),
          ]),
          if (filtered)
            WebLink(
              'Clear all filters',
              size: 12,
              underline: true,
              onTap: _clear,
            ),
        ],
      ),
    );
  }
}

/// A drop-down in the shape of the site's pill fields.
class WebSelect<T> extends StatelessWidget {
  final T value;
  final List<T> options;
  final String Function(T option) labelOf;
  final ValueChanged<T> onChanged;

  const WebSelect({
    super.key,
    required this.value,
    required this.options,
    required this.labelOf,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
    height: 44,
    decoration: const ShapeDecoration(
      color: BuyerColors.field,
      shape: StadiumBorder(side: BorderSide(color: BuyerColors.gold)),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<T>(
        value: value,
        isDense: true,
        borderRadius: BorderRadius.circular(16),
        focusColor: Colors.transparent,
        style: webSans(
          13,
          color: BuyerColors.maroonDeep,
          weight: FontWeight.w600,
        ),
        icon: const Icon(
          Icons.keyboard_arrow_down,
          size: 18,
          color: BuyerColors.maroonDeep,
        ),
        items: [
          for (final option in options)
            DropdownMenuItem(value: option, child: Text(labelOf(option))),
        ],
        onChanged: (option) {
          if (option != null) onChanged(option);
        },
      ),
    ),
  );
}

/// Every verified storefront.
class WebCreatorsPage extends StatefulWidget {
  const WebCreatorsPage({super.key});

  @override
  State<WebCreatorsPage> createState() => _WebCreatorsPageState();
}

class _WebCreatorsPageState extends State<WebCreatorsPage> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<BuyerBloc, BuyerState>(
    buildWhen: (previous, current) =>
        previous.creators != current.creators ||
        previous.products != current.products,
    builder: (context, state) {
      final nav = WebNav.of(context);
      final needle = _query.trim().toLowerCase();
      final creators = [
        for (final creator in state.creators)
          if ('${creator.displayName} ${creator.name} ${creator.location}'
              .toLowerCase()
              .contains(needle))
            creator,
      ];
      return WebPage(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WebPageTitle(
              eyebrow: 'Storefronts',
              title: 'Discover verified artisans',
              subtitle:
                  'Every storefront belongs to the person making the work. '
                  'Browse their full collection and read the story behind it.',
              action: SizedBox(
                width: 280,
                child: WebSearchField(
                  controller: _search,
                  hint: 'Search creators or places',
                  onChanged: (text) => setState(() => _query = text),
                ),
              ),
            ),
            const SizedBox(height: 32),
            if (creators.isEmpty)
              needle.isEmpty
                  ? const WebEmpty(
                      title: 'No storefronts yet',
                      body: 'Creators will appear here as they are verified.',
                    )
                  : const WebEmpty(
                      title: 'No creators found',
                      body: 'Try another name or place.',
                    )
            else
              WebGrid(
                columns: 3,
                gap: 20,
                children: [
                  for (final creator in creators)
                    _creatorCard(creator, [
                      for (final product in state.products)
                        if (product.creatorUid == creator.uid &&
                            product.inStock)
                          product,
                    ], () => nav.creator(creator)),
                ],
              ),
          ],
        ),
      );
    },
  );

  Widget _creatorCard(
    PublicCreator creator,
    List<Product> products,
    VoidCallback onTap,
  ) {
    final cover = products
        .where((product) => product.images.isNotEmpty)
        .firstOrNull
        ?.images
        .first;
    final story = creator.story.trim().isNotEmpty
        ? creator.story.trim()
        : creator.bio.trim().isNotEmpty
        ? creator.bio.trim()
        : 'A MadeByHands artisan.';
    return WebCard(
      radius: 24,
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Stack(
        children: [
          SizedBox(
            height: 128,
            child: Opacity(
              opacity: cover == null ? 1 : 0.8,
              child: WebPhoto(cover ?? '', fallback: const SizedBox.shrink()),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 92, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WebAvatar(
                  url: creator.profileImage,
                  name: creator.displayName,
                  size: 64,
                  color: const Color(0xFFE7D2C4),
                  border: Border.all(color: BuyerColors.card, width: 4),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        creator.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: webDisplay(18, height: 1.5),
                      ),
                    ),
                    if (creator.isVerified) ...[
                      const SizedBox(width: 6),
                      const WebVerifiedTick(),
                    ],
                  ],
                ),
                Text(
                  '${_place(creator)} · ${counted(products.length, 'piece')}',
                  style: webSans(12, color: BuyerColors.muted),
                ),
                const SizedBox(height: 8),
                Text(
                  story,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: webSans(12.5, height: 1.625),
                ),
                const SizedBox(height: 12),
                const _ArrowText('Visit storefront'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One creator's public store.
class WebStorefrontPage extends StatelessWidget {
  final PublicCreator creator;
  final List<Product> products;

  /// Null hides the hearts, when a creator looks at their own store.
  final String? userId;
  final ValueChanged<Product> onProductTap;

  /// Share, report and block.
  final Widget? actions;

  const WebStorefrontPage({
    super.key,
    required this.creator,
    required this.products,
    required this.userId,
    required this.onProductTap,
    this.actions,
  });

  static Uri? _link(String raw) =>
      Uri.tryParse(raw.startsWith('http') ? raw : 'https://$raw');

  Widget _gallery(String title, List<String> photos) => Padding(
    padding: const EdgeInsets.only(bottom: 40),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WebEyebrow(title, tracking: 0.22),
        const SizedBox(height: 12),
        SizedBox(
          height: 160,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: photos.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, index) =>
                WebThumb(photos[index], width: 224, height: 160, radius: 16),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final about = creator.story.trim().isNotEmpty
        ? creator.story.trim()
        : creator.bio.trim();
    return WebPage(
      hero: WebHero(
        child: WebWidth(
          padding: const EdgeInsets.symmetric(vertical: 48),
          child: Row(
            children: [
              WebAvatar(
                url: creator.profileImage,
                name: creator.displayName,
                size: 96,
                color: BuyerColors.card,
                border: Border.all(color: WebColors.paper(0.7), width: 4),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WebEyebrow(
                      'Storefront',
                      tracking: 0.3,
                      color: WebColors.paper(0.8),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            creator.displayName,
                            style: webDisplay(
                              36,
                              height: 1.11,
                              color: WebColors.heroText,
                            ),
                          ),
                        ),
                        if (creator.isVerified) ...[
                          const SizedBox(width: 8),
                          const WebVerifiedTick(size: 20),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_place(creator)} · '
                      '${counted(products.length, 'piece')}',
                      style: webSans(13, color: WebColors.paper(0.9)),
                    ),
                  ],
                ),
              ),
              ?actions,
            ],
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (about.isNotEmpty || creator.socialLinks.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 40),
              child: WebCard(
                radius: 24,
                padding: const EdgeInsets.all(24),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (about.isNotEmpty)
                      Expanded(
                        flex: 14,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const WebEyebrow('The story', tracking: 0.22),
                            const SizedBox(height: 12),
                            Text(about, style: webSans(14, height: 1.625)),
                          ],
                        ),
                      ),
                    if (creator.socialLinks.isNotEmpty) ...[
                      const SizedBox(width: 24),
                      Expanded(
                        flex: 6,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const WebEyebrow(
                              'Find them',
                              size: 10,
                              tracking: 0.2,
                            ),
                            const SizedBox(height: 8),
                            for (final link in creator.socialLinks)
                              if (_link(link) case final uri?)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: WebLink(
                                    link.replaceFirst(RegExp('^https?://'), ''),
                                    size: 12.5,
                                    weight: FontWeight.w400,
                                    underline: true,
                                    onTap: () => launchUrl(
                                      uri,
                                      mode: LaunchMode.externalApplication,
                                    ),
                                  ),
                                ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          if (creator.portfolio.isNotEmpty)
            _gallery('Portfolio', creator.portfolio),
          if (creator.exhibitionPictures.isNotEmpty)
            _gallery('Exhibition showcase', creator.exhibitionPictures),
          if (products.isEmpty)
            const WebEmpty(
              title: 'No pieces live right now',
              body: 'This maker has nothing published at the moment.',
            )
          else
            WebProductGrid(
              products: products,
              userId: userId,
              onTap: onProductTap,
            ),
        ],
      ),
    );
  }
}

class _StoryCard extends StatelessWidget {
  final Story story;
  final List<Story> all;

  const _StoryCard({required this.story, required this.all});

  @override
  Widget build(BuildContext context) => WebCard(
    radius: 22,
    padding: EdgeInsets.zero,
    onTap: () => _openStory(context, story, all),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: 16 / 10,
          child: Stack(
            children: [
              Positioned.fill(child: WebPhoto(story.imageUrl)),
              Positioned(
                left: 12,
                top: 12,
                child: WebPill(
                  story.kind.label,
                  size: 10,
                  background: BuyerColors.card.withValues(alpha: 0.9),
                  color: BuyerColors.maroon,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(story.title, style: webDisplay(18, height: 1.375)),
              const SizedBox(height: 8),
              Text(
                story.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: webSans(13, height: 1.625),
              ),
              const SizedBox(height: 16),
              const _ArrowText('Read more'),
            ],
          ),
        ),
      ],
    ),
  );
}

void _openStory(BuildContext context, Story story, List<Story> all) =>
    Navigator.of(context).push(
      WebRoute<void>(
        name: 'stories',
        builder: (_) => WebStoryPage(story: story, all: all),
      ),
    );

/// Every published story and fact.
class WebStoriesPage extends StatefulWidget {
  const WebStoriesPage({super.key});

  @override
  State<WebStoriesPage> createState() => _WebStoriesPageState();
}

class _WebStoriesPageState extends State<WebStoriesPage> {
  late final Stream<List<Story>> _stories = serviceLocator<StoryRepository>()
      .watchPublished();

  @override
  Widget build(BuildContext context) => WebPage(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const WebPageTitle(
          eyebrow: 'Interesting facts & stories',
          title: 'The hands behind the work',
          subtitle:
              'Notes from the studios and workshops behind the pieces on '
              'MadeByHands.',
        ),
        const SizedBox(height: 32),
        StreamBuilder<List<Story>>(
          stream: _stories,
          builder: (context, snapshot) {
            if (!snapshot.hasData && !snapshot.hasError) {
              return const Center(child: CircularProgressIndicator());
            }
            final stories = snapshot.data ?? const <Story>[];
            if (stories.isEmpty) {
              return const WebEmpty(
                title: 'No stories yet',
                body: 'New pieces and notes are added all the time.',
              );
            }
            return WebGrid(
              columns: 2,
              gap: 24,
              children: [
                for (final story in stories)
                  WebCard(
                    radius: 24,
                    padding: EdgeInsets.zero,
                    onTap: () => _openStory(context, story, stories),
                    child: SizedBox(
                      height: 210,
                      child: Row(
                        children: [
                          SizedBox(width: 180, child: WebPhoto(story.imageUrl)),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  WebEyebrow(
                                    story.kind.label,
                                    size: 10,
                                    tracking: 0.2,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    story.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: webDisplay(18, height: 1.375),
                                  ),
                                  const SizedBox(height: 8),
                                  Expanded(
                                    child: Text(
                                      story.description,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: webSans(13, height: 1.6),
                                    ),
                                  ),
                                  const _ArrowText('Read more'),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    ),
  );
}

class WebStoryPage extends StatelessWidget {
  final Story story;
  final List<Story> all;

  const WebStoryPage({super.key, required this.story, required this.all});

  @override
  Widget build(BuildContext context) {
    final next = all.where((other) => other.id != story.id).take(2).toList();
    return WebPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WebLink(
            'All stories',
            back: true,
            size: 12,
            onTap: WebNav.of(context).stories,
          ),
          const SizedBox(height: 24),
          WebEyebrow(story.kind.label),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 768),
            child: Text(story.title, style: webDisplay(42)),
          ),
          if (story.imageUrl.isNotEmpty) ...[
            const SizedBox(height: 28),
            WebThumb(
              story.imageUrl,
              width: double.infinity,
              height: 420,
              radius: 26,
            ),
          ],
          const SizedBox(height: 28),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 672),
            child: SelectableText(
              story.description,
              style: webSans(15, height: 1.75),
            ),
          ),
          if (next.isNotEmpty) ...[
            const SizedBox(height: 56),
            const Divider(height: 1),
            const SizedBox(height: 32),
            const WebEyebrow('Read next', tracking: 0.22),
            const SizedBox(height: 16),
            WebGrid(
              columns: 2,
              children: [
                for (final other in next)
                  WebCard(
                    radius: 16,
                    onTap: () => _openStory(context, other, all),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(other.title, style: webDisplay(18, height: 1.5)),
                        const SizedBox(height: 4),
                        Text(
                          other.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: webSans(12.5),
                        ),
                        const SizedBox(height: 12),
                        const _ArrowText('Read'),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
