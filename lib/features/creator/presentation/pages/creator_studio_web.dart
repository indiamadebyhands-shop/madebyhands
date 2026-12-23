part of 'creator_dashboard_page.dart';

const _webTabs = [
  'Dashboard',
  'Listings',
  'Orders',
  'Earnings',
  'Notifications',
  'Storefront',
];

/// The creator studio on the website: the banner, the tabs under it and the
/// chosen tab.
class _WebStudio extends StatelessWidget {
  final _CreatorDashboardPageState page;

  const _WebStudio({required this.page});

  @override
  Widget build(BuildContext context) =>
      BlocSelector<CreatorBloc, CreatorState, CreatorProfile?>(
        selector: (state) => state.profile,
        builder: (context, profile) => profile == null
            ? const Center(child: CircularProgressIndicator())
            : ListenableBuilder(
                listenable: Listenable.merge([
                  page._webTab,
                  page._studioChanges,
                  page._products,
                  page._orders,
                ]),
                builder: (context, _) => WebPage(
                  // A new tab starts at the top.
                  key: ValueKey(page._webTab.value),
                  hero: Column(children: [_hero(context, profile), _tabs()]),
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [if (page._hasWarning) _warning(), _tab(profile)],
                  ),
                ),
              ),
      );

  Widget _tab(CreatorProfile profile) => switch (page._webTab.value) {
    0 => CreatorHomeView(profile: profile),
    1 => CreatorProductsView(
      profile: profile,
      canAddProducts: page._moderationLevel < 2,
    ),
    2 => CreatorOrdersView(profile: profile),
    3 => CreatorEarningsView(creatorId: profile.uid),
    4 => CreatorNotificationsPage(creatorUid: profile.uid),
    _ => CreatorProfileView(
      profile: profile,
      user: page.widget.user,
      onViewStorefront: page._openStorefront,
    ),
  };

  Widget _hero(BuildContext context, CreatorProfile profile) {
    final products = page._products.value;
    final photo =
        profile.portfolio.firstOrNull ??
        products
            ?.where((product) => product.images.isNotEmpty)
            .firstOrNull
            ?.images
            .first ??
        '';
    final status = profile.isVerified
        ? 'Verified'
        : profile.isUnderReview
        ? 'Verification under review'
        : 'Setup in progress';
    return WebHero(
      studio: true,
      photo: photo,
      child: WebWidth(
        padding: const EdgeInsets.only(top: 36, bottom: 56),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            WebAvatar(
              url: profile.profileImage,
              name: profile.displayName,
              size: 80,
              color: BuyerColors.card,
              border: Border.all(color: WebColors.paper(0.8), width: 4),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WebEyebrow(
                    'Creator studio',
                    size: 10,
                    tracking: 0.3,
                    color: WebColors.paper(0.7),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          profile.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: webDisplay(
                            30,
                            height: 1.2,
                            color: WebColors.heroText,
                          ),
                        ),
                      ),
                      if (profile.isVerified) ...[
                        const SizedBox(width: 8),
                        const WebVerifiedTick(size: 20),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      status,
                      if (profile.location.isNotEmpty) profile.location,
                      if (products != null) counted(products.length, 'piece'),
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: webSans(12.5, color: WebColors.paper(0.85)),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 20),
            WebButton(
              'View storefront',
              style: WebButtonStyle.light,
              onPressed: page._openStorefront,
            ),
            const SizedBox(width: 8),
            WebButton(
              'Copy studio link',
              style: WebButtonStyle.paper,
              onPressed: () => page._copyStudioLink(profile),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabs() {
    final open = (page._orders.value ?? const <CreatorOrder>[])
        .where((order) => OrderStatus.isActive(order.status))
        .length;
    return Container(
      decoration: const BoxDecoration(
        color: BuyerColors.paper,
        border: Border(bottom: BorderSide(color: BuyerColors.line)),
      ),
      child: WebWidth(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Wrap(
          spacing: 4,
          children: [
            for (final (index, label) in _webTabs.indexed)
              _StudioTab(
                key: page._webTabKeys[index],
                label: label,
                badge: index == 2 ? open : 0,
                selected: page._webTab.value == index,
                onTap: () => page._openTab(index),
              ),
          ],
        ),
      ),
    );
  }

  Widget _warning() => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: WebCard(
      color: BuyerColors.blush,
      child: Row(
        children: [
          Expanded(
            child: Text(
              page._moderationLevel == 1
                  ? 'Your account has a first warning.'
                  : 'Your account has a second warning. Your storefront is '
                        'hidden and you cannot add pieces.',
              style: webSans(
                13,
                color: BuyerColors.maroonDeep,
                weight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 16),
          WebButton(
            'Read the warning',
            style: WebButtonStyle.outline,
            onPressed: () => page._showModerationWarning(
              level: page._moderationLevel,
              reason: page._moderationReason,
            ),
          ),
        ],
      ),
    ),
  );
}

class _StudioTab extends StatelessWidget {
  final String label;
  final int badge;
  final bool selected;
  final VoidCallback onTap;

  const _StudioTab({
    super.key,
    required this.label,
    required this.badge,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => WebHover(
    onTap: onTap,
    builder: (_, hovering) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: ShapeDecoration(
        color: selected
            ? BuyerColors.maroon
            : hovering
            ? BuyerColors.sand
            : Colors.transparent,
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: webSans(
              12.5,
              color: selected ? Colors.white : BuyerColors.body,
              weight: FontWeight.w600,
            ),
          ),
          if (badge > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: ShapeDecoration(
                color: selected ? WebColors.paper(0.25) : BuyerColors.sand,
                shape: const StadiumBorder(),
              ),
              child: Text(
                '$badge',
                style: webSans(
                  10,
                  color: selected ? Colors.white : BuyerColors.maroonDeep,
                  weight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
