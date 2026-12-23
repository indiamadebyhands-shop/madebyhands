part of 'order_history_page.dart';

/// The website's "My orders".
class _WebOrders extends StatelessWidget {
  final _OrderHistoryPageState page;

  /// Null while loading.
  final List<BuyerOrder>? orders;
  final String? error;

  const _WebOrders({required this.page, required this.orders, this.error});

  @override
  Widget build(BuildContext context) {
    final all = orders ?? const <BuyerOrder>[];
    final shown = all.where(page._matches).toList();
    return WebPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WebPageTitle(
            eyebrow: 'Your account',
            title: 'My orders',
            action: all.isEmpty
                ? null
                : SizedBox(
                    width: 300,
                    child: WebSearchField(
                      controller: page._searchController,
                      hint: 'Search by order number or product',
                      onChanged: page._search,
                    ),
                  ),
          ),
          const SizedBox(height: 32),
          if (error != null)
            WebEmpty(title: 'Could not load orders', body: error)
          else if (orders == null)
            const Center(child: CircularProgressIndicator())
          else if (all.isEmpty)
            WebEmpty(
              icon: WebGlyph.bag,
              title: 'No orders yet',
              body:
                  'When you buy something, the order and its tracking live '
                  'here.',
              action: WebButton(
                'Browse pieces',
                onPressed: () => WebNav.of(context).shop(),
              ),
            )
          else if (shown.isEmpty)
            const WebEmpty(
              title: 'No matching orders',
              body: 'Try a different order number or product.',
            ),
          for (final order in shown)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _card(order),
            ),
        ],
      ),
    );
  }

  Widget _card(BuyerOrder order) {
    final refund =
        order.refundStatus != null ||
            OrderStatus.isRejectedOrCancelled(order.status)
        ? BuyerRefund.of(order).label
        : null;
    return WebCard(
      radius: 22,
      padding: const EdgeInsets.all(16),
      onTap: () => page._open(order),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Order #${webOrderNumber(order.id)} · '
                      '${webDate(order.createdAt)}',
                      style: webSans(12, color: BuyerColors.muted),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${counted(order.items.length, 'item')} · '
                      '${rupees(order.total)}',
                      style: webSans(
                        13,
                        color: BuyerColors.ink,
                        weight: FontWeight.w600,
                      ),
                    ),
                    if (refund != null)
                      Text(
                        refund,
                        style: webSans(12, color: BuyerColors.maroon),
                      ),
                  ],
                ),
              ),
              if (page.widget.onReorder != null) ...[
                WebButton(
                  'Reorder',
                  style: WebButtonStyle.ghost,
                  onPressed: () => page.widget.onReorder!(order),
                ),
                const SizedBox(width: 8),
              ],
              WebPill.order(OrderStatus.buyerLabel(order.status)),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              for (final item in order.items)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    WebThumb(item.image, width: 48, height: 56, radius: 8),
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 160),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: webSans(
                              11.5,
                              color: BuyerColors.ink,
                              weight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            'Qty ${item.quantity}',
                            style: webSans(11.5, color: BuyerColors.muted),
                          ),
                        ],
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
}
