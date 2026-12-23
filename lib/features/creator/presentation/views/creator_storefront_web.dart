part of 'creator_profile_view.dart';

/// The Storefront tab of the studio on the website: the public page, and
/// everything about the account.
class _WebStorefront extends StatelessWidget {
  final _CreatorProfileViewState page;

  const _WebStorefront({required this.page});

  @override
  Widget build(BuildContext context) {
    final profile = page.widget.profile;
    final canSwitch = page.widget.user.hasBuyerRole;
    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 768),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WebStudioTitle(
              eyebrow: 'Storefront',
              title: 'Your public page',
              subtitle: 'This is what buyers see.',
              action: WebButton(
                'View storefront',
                style: WebButtonStyle.outline,
                onPressed: page.widget.onViewStorefront,
              ),
            ),
            const SizedBox(height: 20),
            WebCard(
              radius: 22,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  WebGrid(
                    columns: 2,
                    children: [
                      _field('Studio name', profile.businessName),
                      _field('Your name', profile.name),
                      _field('Location', profile.location),
                      _field('Social links', profile.socialLinks.join('\n')),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _field('Short bio', profile.bio),
                  const SizedBox(height: 16),
                  _field('Your story', profile.story),
                  const SizedBox(height: 16),
                  _photos('Profile photo', [
                    if (profile.profileImage.isNotEmpty) profile.profileImage,
                  ]),
                  const SizedBox(height: 16),
                  _photos('Portfolio images', profile.portfolio),
                  if (profile.exhibitionPictures.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _photos('Exhibition showcase', profile.exhibitionPictures),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            Align(
              alignment: Alignment.centerLeft,
              child: WebButton(
                'Edit your page',
                size: WebButtonSize.medium,
                onPressed: page._editProfile,
              ),
            ),
            const SizedBox(height: 40),
            Text('Your account', style: webDisplay(20, height: 1.4)),
            const SizedBox(height: 12),
            for (final (title, detail, action, danger, open) in [
              if (!profile.isVerified && !profile.isUnderReview)
                (
                  'Get verified',
                  'Send your documents to start selling.',
                  'Start',
                  false,
                  page._openVerification,
                ),
              (
                'Payout details',
                'The bank account and UPI we pay your earnings into.',
                'Open',
                false,
                page._openPayoutDetails,
              ),
              (
                'Shop as a buyer',
                canSwitch
                    ? 'Go to your buyer account.'
                    : 'Make a buyer account with the same sign-in.',
                canSwitch ? 'Switch' : 'Make one',
                false,
                page._switchToBuyer,
              ),
              (
                'Deactivate account',
                'Hide your studio and pieces. Sign in again to switch them '
                    'back on.',
                'Deactivate',
                false,
                () => page._confirmDeactivation(profile),
              ),
              (
                'Delete account',
                'Permanently delete your creator account, pieces and studio '
                    'data.',
                'Delete',
                true,
                () => page._confirmAccountDeletion(profile),
              ),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: WebCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: webSans(
                                13.5,
                                color: BuyerColors.ink,
                                weight: FontWeight.w600,
                              ),
                            ),
                            Text(detail, style: webSans(12.5)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      WebButton(
                        action,
                        style: danger
                            ? WebButtonStyle.danger
                            : WebButtonStyle.outline,
                        onPressed: open,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _field(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      WebEyebrow(label, tracking: 0.16),
      const SizedBox(height: 4),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: BuyerColors.field,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: BuyerColors.line),
        ),
        child: Text(
          value.trim().isEmpty ? 'Not added yet' : value.trim(),
          style: webSans(
            13,
            height: 1.6,
            color: value.trim().isEmpty ? BuyerColors.muted : BuyerColors.ink,
          ),
        ),
      ),
    ],
  );

  Widget _photos(String label, List<String> photos) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: BuyerColors.paper,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: BuyerColors.line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WebEyebrow(label, tracking: 0.16),
        const SizedBox(height: 10),
        if (photos.isEmpty)
          Text('None added yet', style: webSans(13, color: BuyerColors.muted))
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final photo in photos)
                WebThumb(photo, width: 80, height: 80),
            ],
          ),
      ],
    ),
  );
}
