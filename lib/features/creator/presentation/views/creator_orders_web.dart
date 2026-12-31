part of 'creator_orders_view.dart';

/// Opens one order: a page of its own on the website, a sheet in the app.
void openCreatorOrder(
  BuildContext context,
  CreatorOrder order,
  CreatorProfile profile,
) {
  if (!isWebPage(context)) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: const Color(0xFFFAF6EE),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (_) => SafeArea(
        top: false,
        child: _OrderDetailSheet(order: order, profile: profile),
      ),
    );
    return;
  }
  Navigator.of(context).push(
    WebRoute<void>(
      builder: (_) => _WebOrderPage(order: order, profile: profile),
    ),
  );
}

/// The Orders tab of the studio on the website.
class _WebOrders extends StatefulWidget {
  final _CreatorOrdersViewState page;

  /// Null while loading.
  final List<CreatorOrder>? orders;
  final String? error;

  const _WebOrders({required this.page, required this.orders, this.error});

  @override
  State<_WebOrders> createState() => _WebOrdersState();
}

class _WebOrdersState extends State<_WebOrders> {
  static const _tabs = [
    'All',
    'To fulfil',
    'Dispatched',
    'Delivered',
    'Cancelled',
  ];
  String _tab = 'All';

  static String _tabOf(CreatorOrder order) =>
      OrderStatus.isRejectedOrCancelled(order.status)
      ? 'Cancelled'
      : switch (OrderStatus.buyerStatus(order.status)) {
          OrderStatus.delivered => 'Delivered',
          OrderStatus.dispatched => 'Dispatched',
          _ => 'To fulfil',
        };

  @override
  Widget build(BuildContext context) {
    final page = widget.page;
    final all = widget.orders ?? const <CreatorOrder>[];
    final found = [
      for (final order in all)
        if (_CreatorOrdersViewState._matches(order, page._query)) order,
    ];
    final shown = [
      for (final order in found)
        if (_tab == 'All' || _tabOf(order) == _tab) order,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WebStudioTitle(
          eyebrow: 'Orders',
          title: 'Fulfilment',
          subtitle: '${counted(all.length, 'order')} on your pieces',
          action: SizedBox(
            width: 300,
            child: WebSearchField(
              controller: page._searchController,
              hint: 'Search by order number, buyer or piece',
              onChanged: page._search,
            ),
          ),
        ),
        const SizedBox(height: 24),
        if (all.isNotEmpty)
          const FirstTimeTip(
            id: 'tip_orders',
            text:
                'Answer new orders within 24 hours. Once you accept an order, '
                'you cannot reject it.',
          ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final tab in _tabs)
              WebChoice(
                tab == 'All'
                    ? tab
                    : '$tab (${found.where((o) => _tabOf(o) == tab).length})',
                solid: true,
                selected: _tab == tab,
                onTap: () => setState(() => _tab = tab),
              ),
          ],
        ),
        const SizedBox(height: 24),
        if (widget.error != null)
          WebEmpty(title: 'Could not load orders', body: widget.error)
        else if (widget.orders == null)
          const Center(child: CircularProgressIndicator())
        else if (shown.isEmpty)
          WebNote(
            page._query.trim().isEmpty
                ? 'Nothing here yet.'
                : 'No orders match your search.',
          ),
        for (final order in shown)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _row(context, order),
          ),
      ],
    );
  }

  Widget _row(BuildContext context, CreatorOrder order) => WebCard(
    padding: const EdgeInsets.all(16),
    onTap: () => openCreatorOrder(context, order, widget.page.widget.profile),
    child: Row(
      children: [
        WebThumb(order.items.firstOrNull?.image ?? '', width: 56, height: 64),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '#${order.shortId} · ${webDate(order.createdAt)}',
                style: webSans(12, color: BuyerColors.muted),
              ),
              const SizedBox(height: 2),
              Text(
                order.items.map((item) => item.name).join(', '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: webSans(
                  13.5,
                  color: BuyerColors.ink,
                  weight: FontWeight.w600,
                ),
              ),
              Text(
                '${order.buyerName} · '
                '${counted(order.items.fold(0, (sum, item) => sum + item.quantity), 'item')}',
                style: webSans(12),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              rupees(order.creatorNetAmount),
              style: webSans(
                13,
                color: BuyerColors.maroon,
                weight: FontWeight.w700,
              ),
            ),
            Text('your share', style: webSans(11, color: BuyerColors.muted)),
          ],
        ),
        const SizedBox(width: 16),
        WebPill.order(OrderStatus.shortLabel(order.status)),
      ],
    ),
  );
}

/// One order on the website. It follows the order live, so it shows each
/// step as soon as it is saved.
class _WebOrderPage extends StatefulWidget {
  final CreatorOrder order;
  final CreatorProfile profile;

  const _WebOrderPage({required this.order, required this.profile});

  @override
  State<_WebOrderPage> createState() => _WebOrderPageState();
}

class _WebOrderPageState extends State<_WebOrderPage> {
  late final _orders = serviceLocator<CreatorRepository>().watchCreatorOrders(
    widget.profile.uid,
  );

  @override
  Widget build(BuildContext context) => StreamBuilder<List<CreatorOrder>>(
    stream: _orders,
    builder: (context, snapshot) {
      final order =
          snapshot.data
              ?.where((order) => order.id == widget.order.id)
              .firstOrNull ??
          widget.order;
      final next = OrderStatus.next(order.status);
      final isClosed =
          OrderStatus.isDelivered(order.status) ||
          OrderStatus.isRejectedOrCancelled(order.status);
      final reason = (order.rejectionReason ?? '').trim();
      return WebPage(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: WebLink(
                'Orders',
                back: true,
                size: 12,
                onTap: () => Navigator.of(context).maybePop(),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Order #${order.shortId}',
                        style: webDisplay(24, height: 1.33),
                      ),
                      Text(
                        webDateTime(order.createdAt),
                        style: webSans(12, color: BuyerColors.muted),
                      ),
                    ],
                  ),
                ),
                WebPill.order(OrderStatus.shortLabel(order.status)),
              ],
            ),
            const SizedBox(height: 24),
            WebColumns(
              sideWidth: 340,
              gap: 20,
              sticky: false,
              main: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _pieces(order),
                  if (reason.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    WebCard(
                      child: Text(
                        'Rejected: $reason',
                        style: webSans(13, color: BuyerColors.maroon),
                      ),
                    ),
                  ],
                  if (!isClosed && next != null) ...[
                    const SizedBox(height: 16),
                    _move(context, order, OrderStatus.storedValue(next)),
                  ],
                  // Only a new order can be rejected; accepting is final.
                  if (OrderStatus.isNew(order.status)) ...[
                    const SizedBox(height: 16),
                    _reject(context, order),
                  ],
                ],
              ),
              side: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _shipTo(order),
                  if (order.consignmentNumber != null ||
                      order.carrierName != null ||
                      order.dispatchPhotos.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _tracking(order),
                  ],
                  const SizedBox(height: 16),
                  _money(context, order),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _busy(Widget Function(BuildContext context, bool busy) builder) =>
      BlocSelector<CreatorBloc, CreatorState, bool>(
        selector: (state) =>
            state.isRunning(CreatorAction.rejectOrder) ||
            state.isRunning(CreatorAction.updateOrder),
        builder: builder,
      );

  Widget _pieces(CreatorOrder order) => WebCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Pieces', style: webDisplay(18, height: 1.55)),
        const SizedBox(height: 12),
        for (final item in order.items)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                WebThumb(item.image, width: 48, height: 56, radius: 8),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: webSans(
                          13,
                          color: BuyerColors.ink,
                          weight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Qty ${item.quantity}',
                        style: webSans(11.5, color: BuyerColors.muted),
                      ),
                      for (final entry in item.customizations.entries)
                        if (entry.value.isNotEmpty)
                          Text(
                            '${entry.key}: ${entry.value.join(', ')}',
                            style: webSans(11),
                          ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  rupees(item.total),
                  style: webSans(
                    13,
                    color: BuyerColors.maroon,
                    weight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );

  Widget _move(BuildContext context, CreatorOrder order, String next) {
    final accepting = OrderStatus.normalize(next) == OrderStatus.confirmed;
    return WebCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            accepting ? 'Accept this order' : 'Move this order',
            style: webDisplay(18, height: 1.55),
          ),
          const SizedBox(height: 4),
          Text(
            accepting
                ? 'Answer within 24 hours. Once you accept, you cannot '
                      'reject it.'
                : next == 'In-Transit'
                ? 'Keep the Tracking ID ready, and 1 to 4 photos of the '
                      'packed item. The buyer sees them on their order.'
                : 'The buyer follows the same steps in their orders.',
            style: webSans(12, color: BuyerColors.muted),
          ),
          const SizedBox(height: 16),
          _busy(
            (_, busy) => WebButton(
              accepting
                  ? 'Accept order'
                  : OrderStatus.isDelivered(next)
                  ? 'Mark as delivered'
                  : 'Mark as $next',
              busy: busy,
              onPressed: busy
                  ? null
                  : () => _OrderDetailSheet(
                      order: order,
                      profile: widget.profile,
                      closesAfterChange: false,
                    )._advanceStatus(context, next),
            ),
          ),
        ],
      ),
    );
  }

  Widget _reject(BuildContext context, CreatorOrder order) => WebCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Cancel this order', style: webDisplay(18, height: 1.55)),
        const SizedBox(height: 4),
        Text(
          'The buyer is refunded in full and the items go back into stock. '
          'We ask you for a reason, and the buyer sees it.',
          style: webSans(12, color: BuyerColors.muted),
        ),
        const SizedBox(height: 12),
        _busy(
          (_, busy) => WebButton(
            'Reject and refund',
            style: WebButtonStyle.outline,
            onPressed: busy ? null : () => _rejectOrder(context, order),
          ),
        ),
      ],
    ),
  );

  Widget _shipTo(CreatorOrder order) => WebCard(
    radius: 24,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const WebEyebrow('Ship to', tracking: 0.2),
        const SizedBox(height: 8),
        SelectableText(
          order.deliveryAddress,
          style: webSans(13, height: 1.625),
        ),
        const SizedBox(height: 8),
        SelectableText(
          [
            order.buyerName,
            if (order.buyerPhone.isNotEmpty) order.buyerPhone,
          ].join(' · '),
          style: webSans(12, color: BuyerColors.muted),
        ),
      ],
    ),
  );

  Widget _tracking(CreatorOrder order) => WebCard(
    radius: 24,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const WebEyebrow('Dispatch & tracking', tracking: 0.2),
        const SizedBox(height: 8),
        if (order.carrierName != null)
          Text('Carrier ${order.carrierName}', style: webSans(13)),
        if (order.consignmentNumber != null)
          SelectableText(
            'Tracking ID ${order.consignmentNumber}',
            style: webSans(13),
          ),
        if (order.dispatchPhotos.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            'Packed item photos',
            style: webSans(11, color: BuyerColors.muted),
          ),
          const SizedBox(height: 8),
          OrderPhotoGallery(photos: order.dispatchPhotos, size: 56),
        ],
      ],
    ),
  );

  Widget _money(BuildContext context, CreatorOrder order) {
    final paid = order.totalAmount + order.flatFee;
    return WebCard(
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const WebEyebrow('Money', tracking: 0.2),
          const SizedBox(height: 12),
          WebAmountRow('Buyer paid', rupees(paid)),
          WebAmountRow(
            'Platform fee',
            '−${rupees(paid - order.creatorNetAmount)}',
          ),
          WebAmountRow(
            'Your share',
            rupees(order.creatorNetAmount),
            total: true,
          ),
          Text(
            order.isPaidOut ? 'Paid out' : 'Payout pending',
            style: webSans(11, color: BuyerColors.muted),
          ),
          const SizedBox(height: 16),
          WebButton(
            'Buyer invoice',
            style: WebButtonStyle.outline,
            expand: true,
            onPressed: () => _downloadBuyerInvoice(context, order),
          ),
          const SizedBox(height: 8),
          WebButton(
            'Seller invoice',
            style: WebButtonStyle.ghost,
            expand: true,
            onPressed: () => _downloadSellerInvoice(context, order),
          ),
        ],
      ),
    );
  }
}
