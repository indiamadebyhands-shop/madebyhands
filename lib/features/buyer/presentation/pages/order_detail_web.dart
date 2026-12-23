part of 'order_detail_page.dart';

/// One order on the website.
class _WebOrder extends StatelessWidget {
  final BuyerOrder order;
  final String? updateError;
  final void Function(BuyerOrder order)? onReorder;

  const _WebOrder({required this.order, this.updateError, this.onReorder});

  @override
  Widget build(BuildContext context) {
    final nav = WebNav.of(context);
    final stopped = OrderStatus.isRejectedOrCancelled(order.status);
    final hasTracking = [
      order.consignmentNumber,
      order.carrierName,
      order.trackingUrl,
      order.lastLocation,
    ].any((value) => value != null && value.trim().isNotEmpty);
    return WebPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: WebLink(
              'All orders',
              back: true,
              size: 12,
              onTap: () => Navigator.of(context).maybePop(),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Order #${webOrderNumber(order.id)}',
                      style: webDisplay(30, height: 1.2),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Placed ${webDateTime(order.createdAt)}',
                      style: webSans(12.5, color: BuyerColors.muted),
                    ),
                  ],
                ),
              ),
              WebPill.order(OrderStatus.buyerLabel(order.status)),
            ],
          ),
          if (updateError != null) ...[
            const SizedBox(height: 12),
            Text(updateError!, style: webSans(13, color: Colors.redAccent)),
          ],
          const SizedBox(height: 28),
          if (stopped) _StoppedOrderCard(order: order) else _steps(),
          if (hasTracking) ...[
            const SizedBox(height: 16),
            _TrackingCard(order: order),
          ],
          const SizedBox(height: 24),
          WebColumns(
            gap: 24,
            sideWidth: 340,
            main: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final item in order.items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _item(context, item),
                  ),
                if (order.dispatchPhotos.isNotEmpty)
                  WebCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const WebEyebrow('How it was packed', tracking: 0.2),
                        const SizedBox(height: 8),
                        Text(
                          'Photos the maker took before handing your order to '
                          'the courier. Click one to look closer.',
                          style: webSans(12.5),
                        ),
                        const SizedBox(height: 12),
                        OrderPhotoGallery(photos: order.dispatchPhotos),
                      ],
                    ),
                  ),
              ],
            ),
            side: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WebCard(
                  radius: 22,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const WebEyebrow('Deliver to', tracking: 0.2),
                      const SizedBox(height: 8),
                      Text(
                        order.deliveryAddress,
                        style: webSans(13, height: 1.625),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        order.buyerName,
                        style: webSans(12, color: BuyerColors.muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                WebCard(
                  radius: 22,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const WebEyebrow('Payment', tracking: 0.2),
                      const SizedBox(height: 12),
                      if (order.subtotal > 0) ...[
                        WebAmountRow('Subtotal', rupees(order.subtotal)),
                        WebAmountRow('Platform fee', rupees(order.platformFee)),
                      ],
                      WebAmountRow('Paid', rupees(order.total), total: true),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (onReorder != null) ...[
                  WebButton(
                    'Reorder',
                    expand: true,
                    onPressed: () => onReorder!(order),
                  ),
                  const SizedBox(height: 8),
                ],
                WebButton(
                  'Download invoice',
                  style: WebButtonStyle.outline,
                  expand: true,
                  onPressed: () => _downloadInvoice(context, order),
                ),
                const SizedBox(height: 8),
                WebButton(
                  'Need help with this order?',
                  style: WebButtonStyle.ghost,
                  expand: true,
                  onPressed: nav.support,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _steps() {
    final timeline = _ShipmentTimeline(order: order);
    const flow = _ShipmentTimeline._buyerFlow;
    final current = flow.indexOf(OrderStatus.buyerStatus(order.status));
    return WebCard(
      radius: 22,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (index, step) in flow.indexed)
            Expanded(
              child: Column(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: index <= current
                          ? BuyerColors.maroon
                          : BuyerColors.sand,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${index + 1}',
                      style: webSans(
                        11,
                        height: 1,
                        weight: FontWeight.w700,
                        color: index <= current
                            ? Colors.white
                            : BuyerColors.muted,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    OrderStatus.label(step),
                    textAlign: TextAlign.center,
                    style: webSans(
                      11,
                      weight: FontWeight.w600,
                      color: index <= current
                          ? BuyerColors.maroonDeep
                          : BuyerColors.muted,
                    ),
                  ),
                  if (index <= current)
                    if (timeline._timeOf(step) case final time?)
                      Text(
                        webDateTime(time),
                        textAlign: TextAlign.center,
                        style: webSans(10.5, color: BuyerColors.muted),
                      ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _item(BuildContext context, BuyerOrderItem item) => WebCard(
    padding: const EdgeInsets.all(12),
    onTap: () => _showItemSheet(context, order, item),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WebThumb(item.image, width: 64, height: 80),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: webSans(
                  13.5,
                  color: BuyerColors.ink,
                  weight: FontWeight.w600,
                ),
              ),
              Text(
                'Qty ${item.quantity}',
                style: webSans(12, color: BuyerColors.muted),
              ),
              for (final entry in item.customizations.entries)
                if (entry.value.isNotEmpty)
                  Text(
                    '${entry.key}: ${entry.value.join(', ')}',
                    style: webSans(11.5),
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
  );
}
