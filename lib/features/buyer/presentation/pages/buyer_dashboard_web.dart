part of 'buyer_dashboard_page.dart';

/// The website's account page.
class _WebAccount extends StatelessWidget {
  final _BuyerDashboardPageState page;

  const _WebAccount({required this.page});

  @override
  Widget build(BuildContext context) {
    final nav = WebNav.of(context);
    final user = page._currentUser;
    final name = user.name.trim().isEmpty ? 'Account' : user.name.trim();
    return WebPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WebPageTitle(eyebrow: 'Your account', title: name),
          const SizedBox(height: 32),
          WebColumns(
            sideFirst: true,
            sideWidth: 340,
            gap: 24,
            sticky: false,
            side: WebCard(
              radius: 24,
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      WebAvatar(url: '', name: name, size: 48),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: webSans(
                                14,
                                color: BuyerColors.ink,
                                weight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              user.email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: webSans(12, color: BuyerColors.muted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  for (final (label, value) in [
                    (
                      'Phone',
                      user.phone.trim().isEmpty ? 'Not added' : user.phone,
                    ),
                    ('Role', 'Buyer'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            label,
                            style: webSans(12.5, color: BuyerColors.muted),
                          ),
                          Text(
                            value,
                            style: webSans(12.5, color: BuyerColors.ink),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),
                  WebButton(
                    'Sign out',
                    style: WebButtonStyle.outline,
                    expand: true,
                    onPressed: page._signOut,
                  ),
                ],
              ),
            ),
            main: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BlocSelector<BuyerBloc, BuyerState, int>(
                  selector: (state) => state.favoriteIds.length,
                  builder: (_, saved) => WebGrid(
                    columns: 2,
                    gap: 12,
                    children: [
                      for (final (label, detail, glyph, open) in [
                        (
                          'My orders',
                          'Track orders and refunds',
                          WebGlyph.bag,
                          nav.orders,
                        ),
                        (
                          'Wishlist',
                          '$saved saved',
                          WebGlyph.heart,
                          nav.wishlist,
                        ),
                        (
                          'Saved addresses',
                          'Delivery details',
                          WebGlyph.truck,
                          nav.addresses,
                        ),
                        (
                          'Help & support',
                          'Talk to us',
                          WebGlyph.spark,
                          nav.support,
                        ),
                        (
                          'Account settings',
                          'Name, phone, deactivate or delete',
                          WebGlyph.person,
                          page._openAccountSettings,
                        ),
                        (
                          'How to use the app',
                          'Picture guides for everything',
                          WebGlyph.star,
                          nav.guide,
                        ),
                      ])
                        WebCard(
                          onTap: open,
                          child: Row(
                            children: [
                              WebBadgeIcon(glyph),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      label,
                                      style: webSans(
                                        13.5,
                                        color: BuyerColors.ink,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      detail,
                                      style: webSans(
                                        12,
                                        color: BuyerColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                WebCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Selling on MadeByHands',
                              style: webSans(
                                13,
                                color: BuyerColors.ink,
                                weight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              page._hasCompletedCreatorProfile
                                  ? 'Your listings, orders and payouts are in '
                                        'your studio.'
                                  : 'Open a store under your own name. We '
                                        'check every maker before their work '
                                        'goes live.',
                              style: webSans(12.5, height: 1.625),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 20),
                      WebButton(
                        page._hasCompletedCreatorProfile
                            ? 'Open your studio'
                            : 'Become a creator',
                        icon: WebGlyph.arrow,
                        onPressed: page._switchToCreator,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
