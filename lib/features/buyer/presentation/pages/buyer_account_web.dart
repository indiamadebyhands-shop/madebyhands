part of 'buyer_account_page.dart';

/// Account settings on the website.
class _WebAccountSettings extends StatelessWidget {
  final _BuyerAccountPageState page;

  const _WebAccountSettings({required this.page});

  @override
  Widget build(BuildContext context) => WebPage(
    maxWidth: 768,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const WebPageTitle(eyebrow: 'Your account', title: 'Account settings'),
        const SizedBox(height: 32),
        WebCard(
          radius: 22,
          padding: const EdgeInsets.all(24),
          child: AbsorbPointer(
            absorbing: page._busy,
            child: Form(
              key: page._formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Your details', style: webDisplay(20, height: 1.4)),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: page._nameField()),
                      const SizedBox(width: 12),
                      Expanded(child: page._phoneField()),
                    ],
                  ),
                  const SizedBox(height: 14),
                  page._emailField(),
                  const SizedBox(height: 20),
                  WebButton(
                    'Save profile',
                    busy: page._busy,
                    onPressed: page._busy ? null : page._save,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        for (final (title, detail, action, danger, open) in [
          (
            'Blocked people',
            'See who you blocked, or unblock them.',
            'Open',
            false,
            page._openBlocked,
          ),
          (
            'Deactivate account',
            'Take a break. Sign in again to switch it back on.',
            'Deactivate',
            false,
            page._confirmDeactivation,
          ),
          (
            'Delete account',
            'Permanently delete your account and profile data.',
            'Delete',
            true,
            page._confirmAccountDeletion,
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
  );
}
