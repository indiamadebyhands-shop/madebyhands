part of 'creator_earnings_view.dart';

/// The Earnings tab of the studio on the website.
class _WebEarnings extends StatefulWidget {
  final String creatorId;

  /// Every paid order that was not rejected or cancelled.
  final List<CreatorOrder> orders;
  final List<CreatorOrder> shown;
  final int available;
  final int upcoming;
  final TextEditingController search;
  final ValueChanged<String> onSearch;

  const _WebEarnings({
    required this.creatorId,
    required this.orders,
    required this.shown,
    required this.available,
    required this.upcoming,
    required this.search,
    required this.onSearch,
  });

  @override
  State<_WebEarnings> createState() => _WebEarningsState();
}

class _WebEarningsState extends State<_WebEarnings> {
  bool _loading = true;
  CreatorBankAccount? _account;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await serviceLocator<CreatorRepository>()
        .getCreatorBankAccount(widget.creatorId);
    if (!mounted) return;
    setState(() {
      _loading = false;
      result.fold((failure) => _error = failure.message, (account) {
        _error = null;
        _account = account;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final delivered = widget.orders.where(
      (order) => OrderStatus.isDelivered(order.status),
    );
    final open = widget.orders.length - delivered.length;
    return BlocListener<CreatorBloc, CreatorState>(
      listenWhen: (previous, current) =>
          previous.actionId != current.actionId &&
          current.action == CreatorAction.saveBankAccount &&
          current.actionStatus == CreatorActionStatus.success,
      listener: (_, _) => _load(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const WebStudioTitle(
            eyebrow: 'Earnings',
            title: 'Money',
            subtitle:
                'Paid out once an order is delivered. Payouts are released '
                'by MadeByHands. Orders above ₹999 carry the platform '
                'commission.',
          ),
          const SizedBox(height: 24),
          WebGrid(
            columns: 3,
            gap: 12,
            children: [
              for (final (label, value, note) in [
                (
                  'Earned (delivered)',
                  delivered.fold(0, (sum, o) => sum + o.creatorNetAmount),
                  counted(delivered.length, 'order'),
                ),
                ('In progress', widget.upcoming, counted(open, 'open order')),
                (
                  'Awaiting payout',
                  widget.available,
                  'delivered, not yet released',
                ),
              ])
                WebCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WebEyebrow(label, size: 10, tracking: 0.18),
                      const SizedBox(height: 8),
                      Text(rupees(value), style: webDisplay(24, height: 1.33)),
                      const SizedBox(height: 4),
                      Text(note, style: webSans(11, color: BuyerColors.muted)),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(child: Text('Order earnings', style: webDisplay(20))),
              if (widget.orders.isNotEmpty)
                SizedBox(
                  width: 280,
                  child: WebSearchField(
                    controller: widget.search,
                    hint: 'Search by order number or piece',
                    onChanged: widget.onSearch,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (widget.orders.isEmpty)
            const WebNote('Nothing sold yet. Paid orders appear here.')
          else if (widget.shown.isEmpty)
            const WebNote('No orders match your search.')
          else
            _table(context),
          const SizedBox(height: 24),
          _payout(context),
        ],
      ),
    );
  }

  Widget _table(BuildContext context) {
    Widget cell(Widget child, {bool end = false}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Align(
        alignment: end ? Alignment.centerRight : Alignment.centerLeft,
        child: child,
      ),
    );
    return WebCard(
      padding: EdgeInsets.zero,
      child: Table(
        columnWidths: const {
          0: FlexColumnWidth(3),
          1: FlexColumnWidth(1.4),
          2: FlexColumnWidth(1.6),
          3: FlexColumnWidth(1.6),
          4: FlexColumnWidth(1.2),
        },
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          TableRow(
            decoration: const BoxDecoration(color: BuyerColors.paper),
            children: [
              for (final (index, title) in const [
                'Order',
                'Ordered',
                'Status',
                'Payout',
                'Your share',
              ].indexed)
                cell(
                  WebEyebrow(title, size: 10, tracking: 0.16),
                  end: index == 4,
                ),
            ],
          ),
          for (final order in widget.shown)
            TableRow(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: BuyerColors.line)),
              ),
              children: [
                cell(
                  Row(
                    children: [
                      WebThumb(
                        order.items.firstOrNull?.image ?? '',
                        width: 44,
                        height: 44,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            WebLink(
                              '#${order.shortId}',
                              onTap: () => _open(context, order),
                            ),
                            Text(
                              order.items.firstOrNull?.name ?? order.buyerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: webSans(11, color: BuyerColors.muted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                cell(Text(webDate(order.createdAt), style: webSans(13))),
                cell(
                  Text(
                    OrderStatus.shortLabel(order.status),
                    style: webSans(13),
                  ),
                ),
                cell(
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: WebPill(
                      order.isPaidOut ? 'Paid out' : 'Pending',
                      size: 10.5,
                    ),
                  ),
                ),
                cell(
                  Text(
                    rupees(order.creatorNetAmount),
                    style: webSans(
                      13,
                      color: BuyerColors.ink,
                      weight: FontWeight.w600,
                    ),
                  ),
                  end: true,
                ),
              ],
            ),
        ],
      ),
    );
  }

  void _open(BuildContext context, CreatorOrder order) {
    final profile = context.read<CreatorBloc>().state.profile;
    if (profile != null) openCreatorOrder(context, order, profile);
  }

  Widget _payout(BuildContext context) {
    final account = _account;
    final number = account?.accountNumber ?? '';
    final last = number.length > 4
        ? number.substring(number.length - 4)
        : number;
    String or(String? value) =>
        value == null || value.trim().isEmpty ? '—' : value;
    return WebCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Payout account',
                  style: webDisplay(18, height: 1.55),
                ),
              ),
              if (!_loading)
                WebButton(
                  account == null ? 'Add payout account' : 'Change',
                  style: WebButtonStyle.outline,
                  onPressed: () =>
                      guideRequests.value = GuideDestination.payoutDetails,
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (_loading)
            Text('Checking…', style: webSans(13, color: BuyerColors.muted))
          else if (_error != null)
            Text(_error!, style: webSans(13))
          else if (account == null)
            Text(
              'No payout account saved. Add one so we can pay you.',
              style: webSans(13),
            )
          else
            WebGrid(
              columns: 2,
              gap: 8,
              children: [
                for (final (label, value) in [
                  ('Account holder', or(account.accountHolderName)),
                  ('Bank', or(account.bankName)),
                  ('Account', last.isEmpty ? '—' : '••••$last'),
                  (
                    'IFSC / UPI',
                    or(
                      account.ifscCode.trim().isEmpty
                          ? account.upiId
                          : account.ifscCode,
                    ),
                  ),
                ])
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: webSans(13, color: BuyerColors.muted)),
                      Text(value, style: webSans(13, color: BuyerColors.ink)),
                    ],
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
