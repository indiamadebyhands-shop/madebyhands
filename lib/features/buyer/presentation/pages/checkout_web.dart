part of 'checkout_page.dart';

/// The website's checkout. The payment steps are the same ones the app uses,
/// in [_CheckoutPageState].
class _WebCheckout extends StatelessWidget {
  final _CheckoutPageState page;
  final List<SavedAddress> addresses;
  final SavedAddress? selected;

  const _WebCheckout({
    required this.page,
    required this.addresses,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    final order = page.widget.page;
    final locked = page._busy || page._capturedPayment != null;
    final count = order.products.fold(
      0,
      (sum, product) => sum + (order.quantities[product.id] ?? 0),
    );
    final makers = page._creatorCount;
    return WebPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WebPageTitle(
            title: 'Checkout',
            subtitle:
                '${counted(count, 'piece')} · paid securely with Razorpay',
          ),
          const SizedBox(height: 32),
          WebColumns(
            sideWidth: 380,
            main: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WebCard(
                  radius: 22,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Delivery address',
                        style: webDisplay(20, height: 1.4),
                      ),
                      const SizedBox(height: 16),
                      for (final address in addresses)
                        _address(address, locked),
                      if (addresses.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            'Add a delivery address before paying.',
                            style: webSans(13),
                          ),
                        ),
                      WebLink(
                        'Add a new address',
                        size: 12.5,
                        underline: true,
                        onTap: locked ? null : page._addNewAddress,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                WebCard(
                  radius: 22,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Items', style: webDisplay(20, height: 1.4)),
                      const SizedBox(height: 16),
                      for (final product in order.products) _item(product),
                    ],
                  ),
                ),
              ],
            ),
            side: WebCard(
              radius: 22,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Payment summary', style: webDisplay(20, height: 1.4)),
                  const SizedBox(height: 16),
                  WebAmountRow('Subtotal', rupees(page._subtotal)),
                  WebAmountRow(
                    makers > 1
                        ? 'Platform fee ($makers makers)'
                        : 'Platform fee',
                    rupees(page._platformFee),
                  ),
                  WebAmountRow(
                    'Total payable',
                    rupees(page._total),
                    total: true,
                  ),
                  const SizedBox(height: 10),
                  if (page._capturedPayment != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: BuyerColors.blush,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'We received your payment, but the order is not '
                        'confirmed yet. Do not pay again.',
                        style: webSans(12.5, color: BuyerColors.maroonDeep),
                      ),
                    ),
                    const SizedBox(height: 16),
                    WebButton(
                      'Retry order confirmation',
                      size: WebButtonSize.medium,
                      expand: true,
                      busy: page._busy,
                      onPressed: page._busy ? null : page._confirmOrder,
                    ),
                  ] else
                    WebButton(
                      page._busy
                          ? 'Opening payment…'
                          : 'Pay ${rupees(page._total)}',
                      size: WebButtonSize.medium,
                      expand: true,
                      busy: page._busy,
                      onPressed:
                          selected == null ||
                              page._busy ||
                              order.products.isEmpty
                          ? null
                          : () => page._pay(selected!),
                    ),
                  const SizedBox(height: 16),
                  for (final (glyph, text) in const [
                    (
                      WebGlyph.shield,
                      'The server checks your cart\'s prices before payment. '
                          'If an order cannot be confirmed, the refund goes '
                          'back to the same method.',
                    ),
                    (WebGlyph.check, 'Stock is checked again when you pay.'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          WebIcon(glyph, size: 16, color: BuyerColors.maroon),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              text,
                              style: webSans(
                                11,
                                height: 1.6,
                                color: BuyerColors.muted,
                              ),
                            ),
                          ),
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

  Widget _address(SavedAddress address, bool locked) {
    final isSelected = address.id == selected?.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: WebCard(
        radius: 16,
        padding: const EdgeInsets.all(16),
        color: isSelected ? const Color(0xFFFBEEE2) : BuyerColors.field,
        borderColor: isSelected ? BuyerColors.maroon : BuyerColors.line,
        onTap: locked ? null : () => page._selectAddress(address.id),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              size: 18,
              color: BuyerColors.maroon,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${address.label} · ${address.recipientName}',
                    style: webSans(
                      13,
                      color: BuyerColors.ink,
                      weight: FontWeight.w600,
                    ),
                  ),
                  Text(address.formatted, style: webSans(13, height: 1.6)),
                  Text(
                    address.phone,
                    style: webSans(13, color: BuyerColors.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _item(Product product) {
    final quantity = page.widget.page.quantities[product.id] ?? 0;
    final selection = page._selectionFor(product);
    return Padding(
      key: ValueKey('checkout-product-${product.id}'),
      padding: const EdgeInsets.only(bottom: 12),
      child: WebHover(
        onTap: () => page._showProductInformation(product, selection),
        label: product.name,
        builder: (_, _) => Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 56,
                height: 64,
                child: WebProductPhoto(product),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: webSans(
                      13,
                      color: BuyerColors.ink,
                      weight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '${product.artisan} · qty $quantity',
                    style: webSans(11.5, color: BuyerColors.muted),
                  ),
                  for (final entry in selection.values.entries)
                    Text(
                      '${entry.key}: ${entry.value.join(', ')}',
                      style: webSans(11.5),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              rupees(selection.unitPriceFor(product) * quantity),
              style: webSans(
                13,
                color: BuyerColors.maroon,
                weight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
