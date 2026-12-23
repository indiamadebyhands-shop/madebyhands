part of 'creator_home_view.dart';

/// The Dashboard tab of the studio on the website.
class _WebHome extends StatefulWidget {
  final CreatorProfile profile;
  final Stream<List<CreatorOrder>> orders;

  const _WebHome({required this.profile, required this.orders});

  @override
  State<_WebHome> createState() => _WebHomeState();
}

class _WebHomeState extends State<_WebHome> {
  final _repository = serviceLocator<CreatorRepository>();
  late final _products = _repository.watchCreatorProducts(widget.profile.uid);
  late final _updates = _repository.watchNotifications(widget.profile.uid);

  void _go(GuideDestination destination) => guideRequests.value = destination;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<CreatorOrder>>(
    stream: widget.orders,
    builder: (context, snapshot) {
      final orders = snapshot.data ?? const <CreatorOrder>[];
      final waiting = [
        for (final order in orders)
          if (OrderStatus.isNew(order.status) ||
              OrderStatus.buyerStatus(order.status) == OrderStatus.confirmed)
            order,
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CreatorChecklist(
            profile: widget.profile,
            doneChild: widget.profile.isVerified
                ? const SizedBox.shrink()
                : _verification(context),
          ),
          const SizedBox(height: 36),
          Text('Your performance', style: webDisplay(20, height: 1.4)),
          const SizedBox(height: 12),
          if (snapshot.hasError)
            Text('Could not load your sales right now.', style: webSans(13))
          else
            _stats(orders),
          if (waiting.isNotEmpty) ...[
            const SizedBox(height: 36),
            _waiting(context, waiting),
          ],
          const SizedBox(height: 36),
          _listings(),
          const SizedBox(height: 36),
          _heading(
            'Recent orders',
            'See all',
            () => _go(GuideDestination.creatorOrders),
          ),
          const SizedBox(height: 12),
          if (orders.isEmpty)
            const WebNote(
              'No orders yet. When someone buys one of your pieces it appears '
              'here.',
            )
          else
            WebGrid(
              columns: 2,
              gap: 12,
              children: [
                for (final order in orders.take(4)) _order(context, order),
              ],
            ),
          _news(),
          const SizedBox(height: 36),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              WebButton(
                'Add a piece',
                size: WebButtonSize.medium,
                onPressed: () => _go(GuideDestination.addProduct),
              ),
              WebButton(
                'Fulfil orders',
                size: WebButtonSize.medium,
                style: WebButtonStyle.outline,
                onPressed: () => _go(GuideDestination.creatorOrders),
              ),
            ],
          ),
        ],
      );
    },
  );

  Widget _heading(String title, String link, VoidCallback onTap) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(title, style: webDisplay(20, height: 1.4)),
      WebLink(link, size: 12, icon: WebGlyph.arrow, onTap: onTap),
    ],
  );

  Widget _verification(BuildContext context) {
    final profile = widget.profile;
    final (title, text) = profile.isUnderReview
        ? (
            'Verification under review',
            'We are checking your documents. Listings go live once your '
                'storefront is verified.',
          )
        : profile.isVerificationRejected
        ? (
            'Verification not approved',
            profile.verificationNote.isEmpty
                ? 'Update your documents and send them again.'
                : profile.verificationNote,
          )
        : (
            'Get verified to start selling',
            'Send your documents. Listings stay in review until your '
                'storefront is verified.',
          );
    return WebCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: webSans(
                    13,
                    color: BuyerColors.ink,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(text, style: webSans(12.5)),
              ],
            ),
          ),
          const SizedBox(width: 16),
          WebButton(
            profile.isUnderReview ? 'See documents' : 'Get verified',
            style: WebButtonStyle.outline,
            onPressed: () => _go(GuideDestination.verification),
          ),
        ],
      ),
    );
  }

  Widget _stats(List<CreatorOrder> orders) {
    final active = orders.where(
      (order) => !OrderStatus.isRejectedOrCancelled(order.status),
    );
    final settled = active.where(
      (order) => order.countsTowardEarnings && order.isPaidOut,
    );
    return WebGrid(
      columns: 4,
      gap: 12,
      children: [
        for (final (label, value, glyph) in [
          ('Total orders', '${active.length}', WebGlyph.bag),
          (
            'New orders',
            '${active.where((o) => OrderStatus.isNew(o.status)).length}',
            WebGlyph.spark,
          ),
          (
            'In progress',
            '${active.where((o) => OrderStatus.isInProgress(o.status)).length}',
            WebGlyph.truck,
          ),
          (
            'Earned (settled)',
            rupees(settled.fold(0, (sum, o) => sum + o.creatorNetAmount)),
            WebGlyph.arrow,
          ),
        ])
          WebCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: WebEyebrow(label, size: 10, tracking: 0.18),
                    ),
                    WebBadgeIcon(glyph, size: 32),
                  ],
                ),
                const SizedBox(height: 12),
                Text(value, style: webDisplay(24, height: 1.33)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _waiting(BuildContext context, List<CreatorOrder> waiting) => WebCard(
    radius: 22,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _heading(
          'Waiting on you',
          'All orders',
          () => _go(GuideDestination.creatorOrders),
        ),
        const SizedBox(height: 16),
        for (final order in waiting.take(3))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: WebHover(
              onTap: () => openCreatorOrder(context, order, widget.profile),
              builder: (_, hovering) => Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: hovering ? BuyerColors.sand : BuyerColors.paper,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    WebThumb(
                      order.items.firstOrNull?.image ?? '',
                      width: 36,
                      height: 44,
                      radius: 8,
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: _names(order)),
                    const SizedBox(width: 12),
                    WebPill.order(OrderStatus.shortLabel(order.status)),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _names(CreatorOrder order) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        order.items.firstOrNull?.name ?? 'Order #${order.shortId}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: webSans(13, color: BuyerColors.ink, weight: FontWeight.w600),
      ),
      Text(
        '${order.buyerName} · ${webDate(order.createdAt)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: webSans(11.5, color: BuyerColors.muted),
      ),
    ],
  );

  Widget _listings() => StreamBuilder<List<CreatorProduct>>(
    // The keys keep both sections listening when one appears above them.
    key: const ValueKey('listings'),
    stream: _products,
    builder: (context, snapshot) {
      final products = snapshot.data ?? const <CreatorProduct>[];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _heading(
            'Your listings',
            'See all ${products.length}',
            () => _go(GuideDestination.products),
          ),
          const SizedBox(height: 12),
          if (products.isEmpty)
            const WebNote('No pieces yet. Add your first one.')
          else
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final product in products.take(6))
                  WebHover(
                    onTap: () => _go(GuideDestination.products),
                    label: product.name,
                    builder: (_, _) => SizedBox(
                      width: 150,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Stack(
                            children: [
                              WebThumb(
                                product.images.firstOrNull ?? '',
                                width: 150,
                                height: 187.5,
                                radius: 16,
                              ),
                              Positioned(
                                left: 8,
                                top: 8,
                                child: WebListingBadge(product, size: 9),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            product.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: webSans(
                              12.5,
                              color: BuyerColors.ink,
                              weight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            rupees(product.price),
                            style: webSans(11.5, color: BuyerColors.maroon),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
        ],
      );
    },
  );

  Widget _order(BuildContext context, CreatorOrder order) => WebCard(
    padding: const EdgeInsets.all(12),
    onTap: () => openCreatorOrder(context, order, widget.profile),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WebThumb(order.items.firstOrNull?.image ?? '', width: 64, height: 80),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _names(order),
              const SizedBox(height: 8),
              Text(
                rupees(order.creatorNetAmount),
                style: webSans(
                  13,
                  color: BuyerColors.maroon,
                  weight: FontWeight.w700,
                ),
              ),
              Text(
                'your share',
                style: webSans(10.5, color: BuyerColors.muted),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        WebPill.order(OrderStatus.shortLabel(order.status)),
      ],
    ),
  );

  Widget _news() => StreamBuilder<List<CreatorNotification>>(
    key: const ValueKey('news'),
    stream: _updates,
    builder: (context, snapshot) {
      final news = snapshot.data ?? const <CreatorNotification>[];
      if (news.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 36),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _heading('Updates', 'All', WebNav.of(context).notifications),
            const SizedBox(height: 12),
            for (final item in news.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: WebCard(
                  radius: 12,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: webSans(
                          13,
                          color: BuyerColors.ink,
                          weight: FontWeight.w600,
                        ),
                      ),
                      if (item.message.isNotEmpty)
                        Text(item.message, style: webSans(12)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}
