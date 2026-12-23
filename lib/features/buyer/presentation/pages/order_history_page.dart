import 'package:flutter/material.dart';
import 'package:madebyhands/core/error/failures.dart';
import 'package:madebyhands/features/buyer/domain/entities/buyer_order.dart';
import 'package:madebyhands/features/buyer/domain/repositories/buyer_repository.dart';
import 'package:madebyhands/features/buyer/presentation/pages/order_detail_page.dart';
import 'package:madebyhands/features/buyer/presentation/theme/buyer_theme.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_background.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_back_button.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_empty_state.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_heading.dart';
import 'package:madebyhands/features/orders/domain/order_status.dart';
import 'package:madebyhands/features/guide/presentation/first_time_tip.dart';
import 'package:madebyhands/features/web/web_icons.dart';
import 'package:madebyhands/features/web/web_kit.dart';
import 'package:madebyhands/features/web/web_shell.dart';
part 'order_history_web.dart';

class OrderHistoryPage extends StatefulWidget {
  final String userId;
  final BuyerRepository repository;

  /// Puts an order's items back in the cart. Reorder buttons are shown only
  /// when this is provided.
  final void Function(BuyerOrder order)? onReorder;

  const OrderHistoryPage({
    super.key,
    required this.userId,
    required this.repository,
    this.onReorder,
  });

  @override
  State<OrderHistoryPage> createState() => _OrderHistoryPageState();
}

class _OrderHistoryPageState extends State<OrderHistoryPage> {
  late final Stream<List<BuyerOrder>> _orders = widget.repository.watchOrders(
    widget.userId,
  );
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Matches an order by its number, a product name or its status.
  bool _matches(BuyerOrder order) {
    final needle = _query.trim().toLowerCase();
    if (needle.isEmpty) return true;
    final number = needle.startsWith('#') ? needle.substring(1) : needle;
    return [
      order.id,
      OrderStatus.buyerLabel(order.status),
      ...order.items.map((item) => item.name),
    ].join('\n').toLowerCase().contains(number);
  }

  void _search(String text) => setState(() => _query = text);

  void _open(BuyerOrder order) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => OrderDetailPage(
        order: order,
        onReorder: widget.onReorder,
        orderUpdates: widget.repository
            .watchOrders(widget.userId)
            .map(
              (orders) => orders.firstWhere(
                (candidate) => candidate.id == order.id,
                orElse: () => order,
              ),
            ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (isWebPage(context)) {
      return StreamBuilder<List<BuyerOrder>>(
        stream: _orders,
        builder: (_, snapshot) => _WebOrders(
          page: this,
          orders: snapshot.data,
          error: snapshot.hasError
              ? friendlyErrorMessage(snapshot.error!)
              : null,
        ),
      );
    }
    return BuyerBackground(
      child: Scaffold(
        appBar: AppBar(
          leading: const BuyerBackButton(),
          title: const Text('My orders'),
        ),
        body: StreamBuilder<List<BuyerOrder>>(
          stream: _orders,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return BuyerEmptyState(
                icon: Icons.cloud_off_outlined,
                title: 'Could not load orders',
                message: friendlyErrorMessage(snapshot.error!),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final allOrders = snapshot.data!;
            if (allOrders.isEmpty) {
              return const BuyerEmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No orders yet',
                message: 'Your completed purchases will appear here.',
              );
            }
            final orders = allOrders.where(_matches).toList();
            return Column(
              children: [
                const FirstTimeTip(
                  id: 'tip_my_orders',
                  margin: EdgeInsets.fromLTRB(20, 4, 20, 8),
                  text:
                      'Tap an order to track it, see photos of your packed item or download the invoice. Tap "Reorder" to buy the same things again.',
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _query = value),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Search by order number or product',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                            ),
                    ),
                  ),
                ),
                Expanded(
                  child: orders.isEmpty
                      ? const BuyerEmptyState(
                          icon: Icons.search_off,
                          title: 'No matching orders',
                          message: 'Try a different order number or product.',
                        )
                      : _buildOrderList(context, orders),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildOrderList(BuildContext context, List<BuyerOrder> orders) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      itemCount: orders.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final order = orders[index];
        final showRefund =
            order.refundStatus != null ||
            OrderStatus.isRejectedOrCancelled(order.status);
        return Card(
          child: InkWell(
            onTap: () => _open(order),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: BuyerHeading(
                          'Order #${order.id.length > 8 ? order.id.substring(order.id.length - 8).toUpperCase() : order.id.toUpperCase()}',
                          size: 16,
                          color: BuyerColors.ink,
                          weight: FontWeight.w700,
                          maxLines: 1,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _StatusChip(status: order.status),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    order.updatedAt == null
                        ? 'Placed ${_date(order.createdAt)}'
                        : 'Placed ${_date(order.createdAt)}  ·  Updated ${_dateTime(order.updatedAt!)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: BuyerColors.muted,
                    ),
                  ),
                  if (showRefund) ...[
                    const SizedBox(height: 4),
                    Text(
                      BuyerRefund.of(order).label,
                      style: TextStyle(
                        color: BuyerRefund.of(order).isComplete
                            ? Colors.green.shade800
                            : Colors.orange.shade900,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const Divider(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${order.items.length} ${order.items.length == 1 ? 'item' : 'items'}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: BuyerColors.body,
                          ),
                        ),
                      ),
                      Text(
                        '₹${order.total}',
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: BuyerColors.maroon,
                        ),
                      ),
                      const Icon(Icons.chevron_right, size: 22),
                    ],
                  ),
                  if (widget.onReorder != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => widget.onReorder!(order),
                        icon: const Icon(Icons.replay, size: 18),
                        label: const Text('Reorder'),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  static String _date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  static String _dateTime(DateTime date) =>
      '${_date(date)} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}

class _StatusChip extends StatelessWidget {
  final String status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    // Buyers see Placed / Confirmed / Dispatched / Delivered (or Rejected /
    // Cancelled) — the full creator/admin fulfilment pipeline stays internal.
    final bucket = OrderStatus.buyerStatus(status);
    final color = switch (bucket) {
      OrderStatus.delivered => Colors.green.shade800,
      OrderStatus.rejected || OrderStatus.cancelled => Colors.red.shade800,
      _ => BuyerColors.maroon,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        OrderStatus.buyerLabel(status),
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
