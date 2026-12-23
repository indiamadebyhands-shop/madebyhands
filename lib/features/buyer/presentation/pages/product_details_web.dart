part of 'product_details_page.dart';

/// The website's product page. Prices, options, sharing and reviews all come
/// from [_ProductDetailsPageState]; this only lays them out.
class _WebProduct extends StatefulWidget {
  final _ProductDetailsPageState page;
  final ProductCustomizationSelection selection;

  const _WebProduct({required this.page, required this.selection});

  @override
  State<_WebProduct> createState() => _WebProductState();
}

class _WebProductState extends State<_WebProduct> {
  int _photo = 0;
  late int _quantity = math.max(1, widget.page.widget.cartQuantity);

  @override
  Widget build(BuildContext context) => StreamBuilder<List<ProductReview>>(
    stream: widget.page._reviews,
    builder: (context, snapshot) {
      final product = widget.page.widget.product;
      final nav = WebNav.of(context);
      final reviews = snapshot.data ?? const <ProductReview>[];
      final related = [
        for (final other in context.read<BuyerBloc>().state.products)
          if (other.id != product.id && other.inStock) other,
      ];
      final sameMaker = [
        for (final other in related)
          if (product.creatorUid.isNotEmpty &&
              other.creatorUid == product.creatorUid)
            other,
      ];
      final alike = sameMaker.isNotEmpty
          ? sameMaker
          : [
              for (final other in related)
                if (other.allCategories.any(product.allCategories.contains))
                  other,
            ];
      return WebPage(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _crumbs(nav, product),
            const SizedBox(height: 24),
            WebColumns(
              gap: 56,
              main: _photos(product),
              side: _buyBox(nav, product, reviews),
            ),
            const SizedBox(height: 64),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 105, child: _about(product)),
                const SizedBox(width: 56),
                Expanded(flex: 95, child: _reviews(product, snapshot)),
              ],
            ),
            if (alike.isNotEmpty) ...[
              const SizedBox(height: 64),
              WebSectionHead(
                eyebrow: 'You may also like',
                title: sameMaker.isNotEmpty
                    ? 'More from this maker'
                    : 'Similar pieces',
              ),
              WebProductGrid(
                products: alike.take(4).toList(),
                userId: widget.page.widget.buyerId,
                onTap: nav.product,
              ),
            ],
          ],
        ),
      );
    },
  );

  Widget _crumbs(WebNav nav, Product product) {
    final category = product.allCategories.firstOrNull;
    return Wrap(
      spacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final (label, open) in <(String, VoidCallback)>[
          ('Home', nav.home),
          ('Shop', () => nav.shop()),
          if (category != null) (category, () => nav.shop(category: category)),
        ]) ...[
          WebLink(
            label,
            size: 12,
            weight: FontWeight.w400,
            color: BuyerColors.muted,
            hoverColor: BuyerColors.maroon,
            onTap: open,
          ),
          Text('/', style: webSans(12, color: BuyerColors.muted)),
        ],
        Text(product.name, style: webSans(12)),
      ],
    );
  }

  Widget _photos(Product product) {
    final count = product.images.length;
    final index = _photo < count ? _photo : 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 4 / 5,
          child: WebCard(
            radius: 26,
            padding: EdgeInsets.zero,
            child: InteractiveViewer(
              maxScale: 4,
              // The mouse wheel keeps scrolling the page.
              scaleEnabled: false,
              panEnabled: false,
              child: WebProductPhoto(product, index: index),
            ),
          ),
        ),
        if (count > 1) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < count; i++)
                WebHover(
                  onTap: () => setState(() => _photo = i),
                  label: 'Photo ${i + 1}',
                  builder: (_, _) => Container(
                    width: 64,
                    height: 64,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    foregroundDecoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: i == index
                            ? BuyerColors.maroon
                            : BuyerColors.line,
                      ),
                    ),
                    child: WebPhoto(product.images[i]),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buyBox(WebNav nav, Product product, List<ProductReview> reviews) {
    final page = widget.page.widget;
    final selection = widget.selection;
    final inCart = page.cartQuantity > 0;
    final average = reviews.isEmpty
        ? product.rating
        : reviews.fold(0, (sum, review) => sum + review.rating) /
              reviews.length;
    final stockLine = !product.inStock
        ? 'Out of stock'
        : product.stock <= 3
        ? 'Only ${product.stock} left'
        : 'In stock';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WebEyebrow(product.categoryLabel, tracking: 0.22),
        const SizedBox(height: 8),
        Text(product.name, style: webDisplay(34)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (reviews.isNotEmpty) WebStars(average),
            Text(
              reviews.isEmpty
                  ? 'No reviews yet'
                  : '${average.toStringAsFixed(1)} · '
                        '${counted(reviews.length, 'review')}',
              style: webSans(12, color: BuyerColors.muted),
            ),
            WebHover(
              onTap: page.onCreatorTap,
              builder: (_, hovering) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  WebAvatar(
                    url: product.artisanPhoto,
                    name: product.artisan,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    product.artisan,
                    style:
                        webSans(
                          12,
                          color: BuyerColors.maroon,
                          weight: FontWeight.w600,
                        ).copyWith(
                          decoration: hovering && page.onCreatorTap != null
                              ? TextDecoration.underline
                              : null,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            Text(
              rupees(selection.unitPriceFor(product)),
              style: webDisplay(30, height: 1.2, color: BuyerColors.maroon),
            ),
            if (selection.additionalPrice > 0)
              Text(
                'includes ${rupees(selection.additionalPrice)} customisation',
                style: webSans(12),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          [
            stockLine,
            if (product.shippingInfo.isNotEmpty)
              'Estimated shipping: ${product.shippingInfo}',
          ].join(' · '),
          style: webSans(12.5),
        ),
        if (product.isCustomizable)
          for (final option in product.customizations)
            if (option.options.isNotEmpty) _option(option),
        const SizedBox(height: 28),
        Row(
          children: [
            WebStepper(
              value: _quantity,
              onLess: _quantity > 1 ? () => _setQuantity(_quantity - 1) : null,
              onMore: product.inStock && _quantity < product.stock
                  ? () => _setQuantity(_quantity + 1)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: WebButton(
                inCart ? 'View cart' : 'Add to cart',
                size: WebButtonSize.medium,
                expand: true,
                busy: page.isCartUpdating,
                onPressed: page.isCartUpdating || (!inCart && !product.inStock)
                    ? null
                    : inCart
                    ? page.onOpenCart
                    : () => page.onCartQuantityChanged(_quantity),
              ),
            ),
            const SizedBox(width: 12),
            _RoundButton(
              tooltip: page.isSaved
                  ? 'Remove from wishlist'
                  : 'Save to wishlist',
              glyph: WebGlyph.heart,
              filled: page.isSaved,
              onTap: page.onSave,
            ),
            const SizedBox(width: 12),
            Builder(
              builder: (context) => _RoundButton(
                tooltip: 'Share this piece',
                glyph: WebGlyph.share,
                onTap: () => widget.page._shareProduct(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        WebButton(
          'Buy now',
          size: WebButtonSize.medium,
          style: WebButtonStyle.pink,
          expand: true,
          onPressed: product.inStock
              ? () => page.onBuyNow(selection, _quantity)
              : null,
        ),
        const SizedBox(height: 24),
        WebCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              for (final (glyph, text) in [
                (
                  WebGlyph.truck,
                  product.shippingInfo.isEmpty
                      ? 'Ships from the maker\'s studio. Tracking is shared '
                            'once dispatched.'
                      : 'Ships from the maker\'s studio. Estimated shipping: '
                            '${product.shippingInfo}. Tracking is shared '
                            'once dispatched.',
                ),
                (
                  WebGlyph.shield,
                  'Paid securely through Razorpay. Refunds go back to the '
                      'same method.',
                ),
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WebIcon(glyph, size: 16, color: BuyerColors.maroon),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(text, style: webSans(12.5, height: 1.5)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (product.creatorUid != page.buyerId) ...[
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: WebLink(
              'Report this product',
              size: 12,
              color: BuyerColors.muted,
              hoverColor: BuyerColors.maroon,
              onTap: widget.page._report,
            ),
          ),
        ],
      ],
    );
  }

  /// Once a piece is in the cart, the stepper changes the cart directly.
  void _setQuantity(int value) {
    setState(() => _quantity = value);
    final page = widget.page.widget;
    if (page.cartQuantity > 0) page.onCartQuantityChanged(value);
  }

  Widget _option(BuyerProductCustomization option) {
    final chosen = widget.page._customizationValues[option.name] ?? const [];
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: WebEyebrow(
                  option.name,
                  size: 12,
                  tracking: 0.16,
                  color: BuyerColors.maroonDeep,
                ),
              ),
              if (option.additionalPrice > 0)
                Text(
                  '+${rupees(option.additionalPrice)}',
                  style: webSans(
                    12,
                    color: BuyerColors.maroon,
                    weight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          if (option.description.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              option.description,
              style: webSans(12, color: BuyerColors.muted),
            ),
          ],
          const SizedBox(height: 8),
          if (option.images.isNotEmpty) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final image in option.images)
                  WebThumb(image, width: 72, height: 72),
              ],
            ),
            const SizedBox(height: 10),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final value in option.options)
                WebChoice(
                  value,
                  selected: chosen.contains(value),
                  onTap: () => widget.page._updateCustomization(option.name, [
                    if (option.isMultipleSelection)
                      for (final other in chosen)
                        if (other != value) other,
                    if (!chosen.contains(value)) value,
                  ]),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _about(Product product) {
    final facts = [
      if (product.materials.isNotEmpty) ('Materials', product.materials),
      if (product.dimensions.isNotEmpty) ('Dimensions', product.dimensions),
      if (product.isFramed != null)
        ('Framed', product.isFramed! ? 'Yes' : 'No'),
      if (product.isPrinted != null)
        ('Printed', product.isPrinted! ? 'Yes' : 'No'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const WebSectionHead(
          eyebrow: 'About this piece',
          title: 'Made by hand',
        ),
        SelectableText(
          product.description.isEmpty
              ? 'The maker has not added a description yet.'
              : product.description,
          style: webSans(14, height: 1.625),
        ),
        if (facts.isNotEmpty) ...[
          const SizedBox(height: 24),
          WebGrid(
            columns: 2,
            children: [
              for (final (label, value) in facts)
                WebCard(
                  radius: 16,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WebEyebrow(label, size: 10, tracking: 0.2),
                      const SizedBox(height: 4),
                      Text(value, style: webSans(13, color: BuyerColors.ink)),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _reviews(
    Product product,
    AsyncSnapshot<List<ProductReview>> snapshot,
  ) {
    final page = widget.page.widget;
    final reviews = snapshot.data ?? const <ProductReview>[];
    final visible = [
      for (final review in reviews)
        if (!page.blockedIds.contains(review.buyerId)) review,
    ];
    final own = reviews
        .where((review) => review.buyerId == page.buyerId)
        .firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WebSectionHead(
          eyebrow: 'Reviews',
          title: reviews.isEmpty
              ? 'Be the first to review'
              : counted(reviews.length, 'review'),
        ),
        WebCard(
          padding: const EdgeInsets.all(16),
          child: FutureBuilder<ProductReviewEligibility>(
            future: widget.page._reviewEligibility,
            builder: (context, result) {
              final canReview = result.data?.canReview ?? false;
              return Row(
                children: [
                  Expanded(
                    child: Text(
                      result.connectionState == ConnectionState.waiting
                          ? 'Checking your orders…'
                          : canReview
                          ? 'You bought this piece, so your review shows as '
                                'verified. Reviews are public.'
                          : result.data?.message ??
                                'Could not check your orders right now.',
                      style: webSans(12.5),
                    ),
                  ),
                  if (canReview) ...[
                    const SizedBox(width: 12),
                    WebButton(
                      own == null ? 'Write a review' : 'Edit your review',
                      onPressed: () => _ProductReviewsSection(
                        product: product,
                        reviewStream: widget.page._reviews,
                        buyerId: page.buyerId,
                        buyerName: page.buyerName,
                        repository: page.buyerRepository,
                        eligibility: widget.page._reviewEligibility,
                        blockedIds: page.blockedIds,
                      )._openReviewEditor(context, existing: own),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 20),
        if (visible.isEmpty)
          Text(
            snapshot.hasError
                ? 'Reviews are unavailable right now.'
                : reviews.isEmpty
                ? 'No reviews yet.'
                : 'Reviews by people you blocked are hidden.',
            style: webSans(13, color: BuyerColors.muted),
          ),
        for (final review in visible)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: WebCard(
              radius: 16,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          review.buyerName,
                          style: webSans(
                            13,
                            color: BuyerColors.ink,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                      WebStars(review.rating.toDouble()),
                      if (review.buyerId != page.buyerId)
                        _reviewMenu(product, review),
                    ],
                  ),
                  if (review.comment.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(review.comment, style: webSans(13, height: 1.625)),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    [
                      DateFormat('d MMM yyyy').format(review.updatedAt),
                      if (review.verifiedPurchase) 'Verified purchase',
                    ].join(' · '),
                    style: webSans(11, color: BuyerColors.muted),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  final String tooltip;
  final WebGlyph glyph;
  final bool filled;
  final VoidCallback onTap;

  const _RoundButton({
    required this.tooltip,
    required this.glyph,
    this.filled = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: WebHover(
      onTap: onTap,
      builder: (_, hovering) => Container(
        width: 52,
        height: 41,
        alignment: Alignment.center,
        decoration: ShapeDecoration(
          color: hovering ? BuyerColors.sand : BuyerColors.card,
          shape: const StadiumBorder(side: BorderSide(color: BuyerColors.gold)),
        ),
        child: WebIcon(
          glyph,
          filled: filled,
          color: filled ? BuyerColors.maroon : BuyerColors.maroonDeep,
        ),
      ),
    ),
  );
}
