part of 'creator_products_view.dart';

/// The Listings tab of the studio on the website.
class _WebListings extends StatefulWidget {
  final _CreatorProductsViewState page;

  /// Null while loading.
  final List<CreatorProduct>? products;
  final String? error;

  const _WebListings({required this.page, required this.products, this.error});

  @override
  State<_WebListings> createState() => _WebListingsState();
}

class _WebListingsState extends State<_WebListings> {
  static const _all = 'All';
  String _status = _all;

  @override
  Widget build(BuildContext context) {
    final page = widget.page;
    final all = widget.products ?? const <CreatorProduct>[];
    final found = page._filtered(page._sorted(all));
    int count(String status) => status == _all
        ? found.length
        : found.where((p) => WebListingBadge.labelOf(p) == status).length;
    final shown = [
      for (final product in found)
        if (_status == _all || WebListingBadge.labelOf(product) == _status)
          product,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WebStudioTitle(
          eyebrow: 'Listings',
          title: 'Your pieces',
          subtitle:
              '${all.length} total · '
              '${all.where((product) => product.isActive).length} live',
          action: WebButton(
            'Add a piece',
            size: WebButtonSize.medium,
            onPressed: page._addProduct,
          ),
        ),
        const SizedBox(height: 24),
        if (!page.widget.profile.isVerified)
          Container(
            margin: const EdgeInsets.only(bottom: 24),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: BuyerColors.sand,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Your storefront is not verified yet. You can add pieces once '
              'it is.',
              style: webSans(12.5),
            ),
          ),
        if (widget.error != null)
          WebEmpty(title: 'Could not load your pieces', body: widget.error)
        else if (widget.products == null)
          const Center(child: CircularProgressIndicator())
        else if (all.isEmpty)
          const WebNote('No pieces yet. Add your first one.')
        else ...[
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final status in const [
                      _all,
                      'Live',
                      'Hidden',
                      'In review',
                      'Rejected',
                    ])
                      WebChoice(
                        '$status (${count(status)})',
                        solid: true,
                        selected: _status == status,
                        onTap: () => setState(() => _status = status),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              SizedBox(
                width: 220,
                child: WebSearchField(
                  controller: page._searchController,
                  hint: 'Search your pieces',
                  onChanged: page._search,
                ),
              ),
              const SizedBox(width: 8),
              WebSelect<(ProductSortCriteria, bool)>(
                value: (page._criteria, page._ascending),
                options: const [
                  (ProductSortCriteria.date, false),
                  (ProductSortCriteria.date, true),
                  (ProductSortCriteria.name, true),
                  (ProductSortCriteria.name, false),
                  (ProductSortCriteria.price, true),
                  (ProductSortCriteria.price, false),
                ],
                labelOf: (option) => switch (option) {
                  (ProductSortCriteria.date, false) => 'Newest first',
                  (ProductSortCriteria.date, true) => 'Oldest first',
                  (ProductSortCriteria.name, true) => 'Name: A to Z',
                  (ProductSortCriteria.name, false) => 'Name: Z to A',
                  (ProductSortCriteria.price, true) => 'Price: low to high',
                  (ProductSortCriteria.price, false) => 'Price: high to low',
                },
                onChanged: (option) => page._sortBy(option.$1, option.$2),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (shown.isEmpty)
            const WebNote('No pieces match.')
          else
            WebGrid(
              columns: 3,
              children: [for (final product in shown) _card(context, product)],
            ),
        ],
      ],
    );
  }

  Widget _card(BuildContext context, CreatorProduct product) {
    final tile = _ProductTile(
      profile: widget.page.widget.profile,
      product: product,
    );
    final canPublish =
        product.isApproved &&
        (product.isActive || widget.page.widget.profile.isVerified);
    return WebCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WebHover(
            onTap: () => tile._edit(context),
            label: 'Edit ${product.name}',
            builder: (_, _) => Stack(
              children: [
                SizedBox(
                  height: 240,
                  width: double.infinity,
                  child: WebPhoto(product.images.firstOrNull ?? ''),
                ),
                Positioned(left: 10, top: 10, child: WebListingBadge(product)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 8, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        product.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: webSans(
                          13.5,
                          color: BuyerColors.ink,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Text(
                        rupees(product.price),
                        style: webSans(
                          13,
                          color: BuyerColors.maroon,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  product.category,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: webSans(11.5, color: BuyerColors.muted),
                ),
                const SizedBox(height: 4),
                Text('Stock ${product.stock}', style: webSans(11.5)),
                if (product.isRejected && product.rejectionReason.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      product.rejectionReason,
                      style: webSans(11, color: BuyerColors.maroon),
                    ),
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (canPublish)
                      WebChoice(
                        product.isActive ? 'Live' : 'Publish',
                        selected: product.isActive,
                        solid: true,
                        onTap: () => context.read<CreatorBloc>().add(
                          CreatorSetProductPublished(
                            productId: product.id,
                            published: !product.isActive,
                          ),
                        ),
                      ),
                    const Spacer(),
                    WebLink(
                      'Edit',
                      size: 11.5,
                      underline: true,
                      onTap: () => tile._edit(context),
                    ),
                    tile._actions(context),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
