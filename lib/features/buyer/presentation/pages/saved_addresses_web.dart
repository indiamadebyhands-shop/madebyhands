part of 'saved_addresses_page.dart';

/// Saved addresses on the website.
class _WebAddresses extends StatelessWidget {
  final _SavedAddressesPageState page;

  /// Null while loading.
  final List<SavedAddress>? addresses;
  final String? error;

  const _WebAddresses({
    required this.page,
    required this.addresses,
    this.error,
  });

  @override
  Widget build(BuildContext context) => WebPage(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const WebPageTitle(eyebrow: 'Your account', title: 'Saved addresses'),
        const SizedBox(height: 32),
        if (error != null)
          WebEmpty(title: 'Could not load addresses', body: error)
        else if (addresses == null)
          const Center(child: CircularProgressIndicator())
        else
          WebGrid(
            columns: 2,
            children: [
              for (final address in addresses!) _card(context, address),
              WebHover(
                onTap: () => page._edit(context),
                builder: (_, hovering) => WebDashedBox(
                  radius: 20,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 76),
                    child: Center(
                      child: Text(
                        '+ Add an address',
                        style:
                            webSans(
                              13,
                              color: BuyerColors.maroon,
                              weight: FontWeight.w600,
                            ).copyWith(
                              decoration: hovering
                                  ? TextDecoration.underline
                                  : null,
                            ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
      ],
    ),
  );

  Widget _card(BuildContext context, SavedAddress address) => WebCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WebEyebrow(
          address.isDefault ? '${address.label} · default' : address.label,
          size: 12,
          tracking: 0.16,
        ),
        const SizedBox(height: 4),
        Text(
          address.recipientName,
          style: webSans(13.5, color: BuyerColors.ink, weight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(address.formatted, style: webSans(12.5, height: 1.625)),
        Text(address.phone, style: webSans(12, color: BuyerColors.muted)),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          children: [
            WebLink(
              'Edit',
              size: 12,
              underline: true,
              onTap: () => page._edit(context, address),
            ),
            if (!address.isDefault)
              WebLink(
                'Make default',
                size: 12,
                underline: true,
                onTap: () => page._saveAddress(
                  context,
                  address.copyWith(isDefault: true),
                ),
              ),
            WebLink(
              'Remove',
              size: 12,
              underline: true,
              color: BuyerColors.muted,
              hoverColor: BuyerColors.maroon,
              onTap: () => page._confirmDelete(context, address),
            ),
          ],
        ),
      ],
    ),
  );
}
