import 'package:flutter/material.dart';
import 'package:madebyhands/core/widgets/list_search_field.dart';
import 'package:madebyhands/core/error/failures.dart';
import 'package:madebyhands/core/theme/app_theme.dart';
import 'package:madebyhands/features/creator/domain/entities/creator_order.dart';
import 'package:madebyhands/features/creator/domain/repositories/creator_repository.dart';
import 'package:madebyhands/features/orders/domain/order_status.dart';
import 'package:madebyhands/init_dependencies.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:madebyhands/features/creator/domain/entities/creator_bank_account.dart';
import 'package:madebyhands/features/creator/presentation/bloc/creator_bloc.dart';
import 'package:madebyhands/features/creator/presentation/views/creator_orders_view.dart';
import 'package:madebyhands/features/buyer/presentation/theme/buyer_theme.dart';
import 'package:madebyhands/features/guide/domain/guide_actions.dart';
import 'package:madebyhands/features/web/web_kit.dart';
import 'package:madebyhands/features/web/web_shell.dart';
import 'package:madebyhands/features/web/web_studio.dart';

part 'creator_earnings_web.dart';

/// Creator payouts derived from the fee snapshot stored on each order.
class CreatorEarningsView extends StatefulWidget {
  final String creatorId;

  const CreatorEarningsView({super.key, required this.creatorId});

  @override
  State<CreatorEarningsView> createState() => _CreatorEarningsViewState();
}

class _CreatorEarningsViewState extends State<CreatorEarningsView> {
  late final Stream<List<CreatorOrder>> _orders = serviceLocator<CreatorRepository>()
      .watchCreatorOrders(widget.creatorId);
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<CreatorOrder>>(
      stream: _orders,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Could not load earnings: ${friendlyErrorMessage(snapshot.error!)}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.mutedText),
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF8B261D)),
          );
        }
        // Same rules as Admin Finance: real paid orders, not rejected or cancelled.
        final orders = snapshot.data!
            .where(
              (order) =>
                  order.countsTowardEarnings &&
                  !OrderStatus.isRejectedOrCancelled(order.status),
            )
            .toList();
        bool isPaidOut(CreatorOrder order) => order.isPaidOut;
        int sum(Iterable<CreatorOrder> list) =>
            list.fold<int>(0, (total, order) => total + order.creatorNetAmount);

        final paid = sum(orders.where(isPaidOut));
        final available = sum(
          orders.where((order) => !isPaidOut(order) && OrderStatus.isDelivered(order.status)),
        );
        final upcoming = sum(
          orders.where((order) => !isPaidOut(order) && !OrderStatus.isDelivered(order.status)),
        );

        final shown = orders
            .where(
              (order) => matchesSearch(_query, [
                orderNumber(order.id),
                OrderStatus.label(order.status),
                for (final item in order.items) item.name,
              ]),
            )
            .toList();

        if (isWebPage(context)) {
          return _WebEarnings(
            creatorId: widget.creatorId,
            orders: orders,
            shown: shown,
            available: available,
            upcoming: upcoming,
            search: _searchController,
            onSearch: (value) => setState(() => _query = value),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF8B261D),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF8B261D).withValues(alpha: 0.3),
                    blurRadius: 15,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ready for payout',
                    style: TextStyle(color: Colors.white70),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '₹$available',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(child: _Metric(label: 'Awaiting delivery', value: upcoming)),
                      Expanded(child: _Metric(label: 'Paid to you', value: paid)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Earnings are released by MadeByHands after delivery, to the bank details in your profile. '
              'Orders above ₹999 carry the platform commission.',
              style: TextStyle(fontSize: 12, color: AppColors.mutedText),
            ),
            const SizedBox(height: 24),
            const Text(
              'Order earnings',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF8B261D),
              ),
            ),
            const SizedBox(height: 12),
            if (orders.isNotEmpty)
              ListSearchField(
                hint: 'Search by order number or product',
                padding: const EdgeInsets.only(bottom: 12),
                onChanged: (value) => setState(() => _query = value),
              ),
            if (orders.isNotEmpty && shown.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  'No orders match your search.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.mutedText),
                ),
              ),
            if (orders.isEmpty)
              Card(
                elevation: 1,
                color: const Color(0xFFFAF6EE).withValues(alpha: 0.95),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: const Color(0xFF8B261D).withValues(alpha: 0.3),
                  ),
                ),
                child: const ListTile(
                  leading: Icon(Icons.history, color: Color(0xFF8B261D)),
                  title: Text(
                    'No earnings yet',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text('Paid orders will appear here.'),
                ),
              )
            else
              for (final order in shown)
                Card(
                  elevation: 1,
                  color: const Color(0xFFFAF6EE).withValues(alpha: 0.95),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: const Color(0xFF8B261D).withValues(alpha: 0.3),
                    ),
                  ),
                  child: ListTile(
                    title: Text(
                      'Order #${order.shortId}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF8B261D),
                      ),
                    ),
                    subtitle: Text(
                      '${OrderStatus.label(order.status)} · '
                      '${isPaidOut(order) ? 'Paid out' : 'Payout pending'}'
                      '${order.totalAmount > order.creatorNetAmount ? ' · Commission ₹${order.totalAmount - order.creatorNetAmount}' : ''}',
                    ),
                    trailing: Text(
                      '₹${order.creatorNetAmount}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Color(0xFF8B261D),
                      ),
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }
}

class _Metric extends StatelessWidget {
  final String label;
  final int value;

  const _Metric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      Text(
        '₹$value',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    ],
  );
}
