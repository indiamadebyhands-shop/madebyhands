part of 'support_center_page.dart';

const _buyerQuestions = [
  (
    'Where is my order?',
    'Open My orders and pick the order. Once the maker dispatches it, the '
        'courier and tracking number appear there.',
  ),
  (
    'Who ships my order?',
    'The maker packs and ships their own work, so a cart with pieces from two '
        'makers arrives as two parcels with separate tracking.',
  ),
  (
    'Can I return something?',
    'Returns and refunds are set out in the terms, and damaged or wrong items '
        'should be reported within 24 hours of delivery. Write to us and we '
        'will take it up with the maker.',
  ),
  (
    'How do I start selling?',
    'Open the menu under your name and choose the creator account. You tell '
        'us about your work, we check it, and then your pieces go live.',
  ),
];

const _creatorQuestions = [
  (
    'A new order came in. What now?',
    'Open it under Orders and accept or reject it within 24 hours. After you '
        'accept, move it forward as you pack and ship.',
  ),
  (
    'Why is my piece not in the shop?',
    'Every new piece is checked before it goes live. Its status is shown '
        'under Listings, with the reason if it was not approved.',
  ),
  (
    'When am I paid?',
    'Money from your orders goes to the payout account you add under '
        'Earnings. It can be held while a return or dispute is open.',
  ),
];

/// Help & support on the website.
class _WebSupport extends StatelessWidget {
  final _SupportCenterPageState page;

  const _WebSupport({required this.page});

  @override
  Widget build(BuildContext context) {
    final nav = WebNav.of(context);
    final isCreator = page.widget.user.isCreator;
    return WebPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WebPageTitle(
            eyebrow: 'Help',
            title: 'We are a message away',
            subtitle: isCreator
                ? 'Write to us about an order, a listing, a payout, or '
                      'anything that went wrong. A person reads every message.'
                : 'Write to us about an order, a return, or anything that '
                      'went wrong. A person reads every message.',
          ),
          const SizedBox(height: 32),
          WebColumns(
            sideFirst: true,
            sideWidth: 360,
            gap: 24,
            sticky: false,
            side: WebCard(
              radius: 24,
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const WebEyebrow('Email', tracking: 0.2),
                  const SizedBox(height: 8),
                  Tooltip(
                    message: 'Write us an email',
                    child: WebHover(
                      onTap: () => writeToSupport(context),
                      builder: (_, _) => FittedBox(
                        alignment: Alignment.centerLeft,
                        fit: BoxFit.scaleDown,
                        child: Text(
                          supportEmail,
                          style: webDisplay(20, height: 1.4).copyWith(
                            decoration: TextDecoration.underline,
                            decorationColor: BuyerColors.gold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Include your order number so we can find it quickly.',
                    style: webSans(12.5, height: 1.625),
                  ),
                  const SizedBox(height: 20),
                  WebButton(
                    'Raise a ticket',
                    expand: true,
                    busy: page._startingTicket,
                    onPressed: page._startingTicket ? null : page._newTicket,
                  ),
                  const SizedBox(height: 8),
                  WebButton(
                    isCreator ? 'Open your orders' : 'Open my orders',
                    style: WebButtonStyle.outline,
                    icon: WebGlyph.arrow,
                    expand: true,
                    onPressed: nav.orders,
                  ),
                  if (!isCreator) ...[
                    const SizedBox(height: 8),
                    WebButton(
                      'Fix a delivery address',
                      style: WebButtonStyle.outline,
                      expand: true,
                      onPressed: nav.addresses,
                    ),
                  ],
                ],
              ),
            ),
            main: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                StreamBuilder<List<SupportTicket>>(
                  stream: page._tickets,
                  builder: (_, snapshot) => _tickets(snapshot),
                ),
                for (final (question, answer)
                    in isCreator ? _creatorQuestions : _buyerQuestions)
                  _WebQuestion(question, answer),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tickets(AsyncSnapshot<List<SupportTicket>> snapshot) {
    if (snapshot.hasError) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 24),
        child: Text(
          'Could not load tickets: ${friendlyErrorMessage(snapshot.error!)}',
          style: webSans(13),
        ),
      );
    }
    final tickets = snapshot.data ?? const <SupportTicket>[];
    if (tickets.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const WebEyebrow('Your tickets', tracking: 0.2),
          const SizedBox(height: 12),
          for (final ticket in tickets)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: WebCard(
                radius: 18,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                onTap: () => page._openConversation(ticket),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ticket.subject,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: webSans(
                              13.5,
                              color: BuyerColors.ink,
                              weight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            ticket.lastMessage,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: webSans(12.5),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    WebPill(ticket.isOpen ? 'Open' : 'Resolved'),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A question that opens to show its answer.
class _WebQuestion extends StatefulWidget {
  final String question;
  final String answer;

  const _WebQuestion(this.question, this.answer);

  @override
  State<_WebQuestion> createState() => _WebQuestionState();
}

class _WebQuestionState extends State<_WebQuestion> {
  bool _open = false;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: WebCard(
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      onTap: () => setState(() => _open = !_open),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.question,
                  style: webSans(
                    13.5,
                    color: BuyerColors.ink,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              AnimatedRotation(
                turns: _open ? 0.25 : 0,
                duration: const Duration(milliseconds: 150),
                child: const WebIcon(
                  WebGlyph.arrow,
                  size: 16,
                  color: BuyerColors.gold,
                ),
              ),
            ],
          ),
          if (_open) ...[
            const SizedBox(height: 8),
            Text(widget.answer, style: webSans(13, height: 1.625)),
          ],
        ],
      ),
    ),
  );
}
